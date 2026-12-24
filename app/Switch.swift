import AppKit
import SwiftUI

struct Status: Equatable {
    var workOff = false
    var hosts = 0
    var notBlocked = 0
    var apps: [String] = []
    var openApps: [String] = []
}

/// One line of `work check`: activity that is still left on this Mac.
struct Indicator: Equatable, Identifiable {
    enum State { case clear, blocked, found, unknown }
    static let blockedMark = " (pages blocked)"
    var id: String { name }
    let name: String
    let value: String
    var state: State {
        if value == "none" { return .clear }
        if value.hasPrefix("not checked") { return .unknown }
        return value.components(separatedBy: "; ").allSatisfy { $0.hasSuffix(Self.blockedMark) } ? .blocked : .found
    }
    var needsAccess: Bool { value.hasSuffix("Full Disk Access") || value.hasSuffix("more not checked") }
    var needsAddresses: Bool { value.hasSuffix("not saved yet") }
    /// Program names in the value, without the profile names after the colon.
    var programs: [String] {
        guard state == .found else { return [] }
        let value = value.replacingOccurrences(of: " (address can be shared)", with: "")
        return value.components(separatedBy: value.contains("; ") || name == "Open work profiles" ? "; " : ", ")
            .filter { !$0.hasSuffix(Self.blockedMark) }
            .map { $0.components(separatedBy: ": ")[0].replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: " (WebKit)", with: "") }
    }
}

/// What the button next to an indicator does.
enum Fix: Equatable {
    case quit(String), allowAccess, findAddresses, openAccounts, openLoginItems

    var title: String {
        switch self {
        case .quit(let app): return "Quit \(app)"
        case .allowAccess: return "Allow access"
        case .findAddresses: return "Check now"
        case .openAccounts: return "Open accounts"
        case .openLoginItems: return "Open settings"
        }
    }

    var help: String {
        switch self {
        case .quit(let app): return "Closes all \(app) windows, personal ones too."
        case .allowAccess: return "Opens Full Disk Access in System Settings and shows Work Block in Finder. Turn Work Block on there, or drag it into the list, then reopen it."
        case .findAddresses: return "Asks your DNS server for the addresses of the hosts on your list. It does not connect to the hosts."
        case .openAccounts: return "Opens Internet Accounts in System Settings."
        case .openLoginItems: return "Opens Login Items in System Settings, where background items can be turned off."
        }
    }
}

/// Runs the `work` command. The app has no blocking logic of its own.
@MainActor
final class Switch: ObservableObject {
    static let tool = "/usr/local/bin/work"
    static let config = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/work-block/hosts.txt")

    @Published var status: Status?
    @Published var indicators: [Indicator]?  // nil until the first check, empty if it failed
    @Published var busy = false
    @Published var fixing: Fix?
    @Published var problem: String?

    func refresh() async {
        guard !busy else { return }
        await load()
    }

    /// Reads local state only, so it can run every few seconds.
    func check() async {
        guard !busy else { return }
        let result = await Self.run(Self.tool, ["check"], errors: false)
        guard result.code == 0 else { indicators = []; return }
        indicators = result.output.split(separator: "\n").compactMap { line in
            guard let colon = line.range(of: ": ") else { return nil }
            return Indicator(name: String(line[..<colon.lowerBound]), value: String(line[colon.upperBound...]))
        }
    }

    static func runningApp(_ name: String) -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first {
            guard $0.activationPolicy == .regular, let title = $0.localizedName?.lowercased() else { return false }
            return title == name.lowercased() || title.hasSuffix(" " + name.lowercased())
        }
    }

    static func fix(for item: Indicator) -> Fix? {
        if item.needsAddresses { return .findAddresses }
        if let app = item.programs.first(where: { runningApp($0) != nil }) { return .quit(app) }
        if item.needsAccess { return .allowAccess }
        guard item.state == .found else { return nil }
        return item.name == "Work syncs" ? .openAccounts : item.name == "Background tasks" ? .openLoginItems : nil
    }

    func apply(_ fix: Fix) async {
        guard fixing == nil, !busy else { return }
        fixing = fix
        switch fix {
        case .quit(let name):
            let app = Self.runningApp(name)
            app?.terminate()
            for _ in 0..<20 where app?.isTerminated == false { try? await Task.sleep(nanoseconds: 250_000_000) }
        case .findAddresses:
            let result = await Self.run(Self.tool, ["addresses"])
            problem = result.code == 0 ? nil : result.output
        case .allowAccess:
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
            Self.openSettings("com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")
        case .openAccounts: Self.openSettings("com.apple.Internet-Accounts-Settings.extension")
        case .openLoginItems: Self.openSettings("com.apple.LoginItems-Settings.extension")
        }
        fixing = nil
        await check()
    }

    private static func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:\(pane)") { NSWorkspace.shared.open(url) }
    }

    private func load() async {
        let result = await Self.run(Self.tool, ["status"])
        var next = Status()
        if result.output.contains("Block is ON.") {
            next.workOff = true
            let numbers = result.output.components(separatedBy: "\n")
                .first { $0.hasPrefix("Hosts checked:") }?
                .components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) } ?? []
            guard numbers.count == 2 else { status = nil; problem = result.output; return }
            next.hosts = numbers[0]
            next.notBlocked = numbers[1]
        } else if result.output.contains("Block is OFF.") {
            let list = await Self.run(Self.tool, ["list"])
            if list.code != 0 { problem = list.output }
            next.hosts = list.code == 0 ? list.output.split(separator: "\n").count : 0
        } else {
            status = nil
            problem = result.output
            return
        }
        let text = (try? String(contentsOf: Self.config, encoding: .utf8)) ?? ""
        next.apps = text.split(whereSeparator: \.isNewline)
            .map { $0.split(separator: "#", omittingEmptySubsequences: false)[0].trimmingCharacters(in: .whitespaces) }
            .filter { $0.hasPrefix("app ") }
            .map { $0.dropFirst(4).trimmingCharacters(in: .whitespaces) }
        let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.executableURL?.lastPathComponent })
        next.openApps = next.apps.filter(running.contains)
        status = next
    }

    func toggle() async {
        guard let status, !busy else { return }
        busy = true
        problem = nil
        let command = "SUDO_USER=\(NSUserName()) \(Self.tool) \(status.workOff ? "on" : "off") 2>&1"
        let result = await Self.run("/usr/bin/osascript", ["-e", """
            do shell script "\(command)" with prompt "Work Block needs your password to turn work \(status.workOff ? "on" : "off")." with administrator privileges
            """])
        if result.code != 0 && !result.output.contains("(-128)") { problem = result.output }
        await load()
        busy = false
        await check()
    }

    private static func run(_ path: String, _ arguments: [String], errors: Bool = true) async -> (code: Int32, output: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let pipe = Pipe()
                process.executableURL = URL(fileURLWithPath: path)
                process.arguments = arguments
                process.standardOutput = pipe
                process.standardError = errors ? pipe : FileHandle.nullDevice
                do { try process.run() } catch {
                    continuation.resume(returning: (-1, error.localizedDescription))
                    return
                }
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                let output = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
                continuation.resume(returning: (process.terminationStatus, output))
            }
        }
    }
}
