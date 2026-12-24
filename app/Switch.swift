import AppKit
import SwiftUI

struct Status: Equatable {
    var workOff = false
    var hosts = 0
    var notBlocked = 0
    var apps: [String] = []
    var openApps: [String] = []
}

/// Runs the `work` command. The app has no blocking logic of its own.
@MainActor
final class Switch: ObservableObject {
    static let tool = "/usr/local/bin/work"
    static let config = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/work-block/hosts.txt")

    @Published var status: Status?
    @Published var busy = false
    @Published var problem: String?

    func refresh() async {
        guard !busy else { return }
        await load()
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
    }

    private static func run(_ path: String, _ arguments: [String]) async -> (code: Int32, output: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let pipe = Pipe()
                process.executableURL = URL(fileURLWithPath: path)
                process.arguments = arguments
                process.standardOutput = pipe
                process.standardError = pipe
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
