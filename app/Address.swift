import Foundation
import Network

/// The address and country that websites see. Asks Cloudflare, because a Mac cannot know this by itself.
@MainActor
final class Address: ObservableObject {
    enum State: Equatable {
        case checking, unavailable
        case known(ip: String, country: String)
    }

    @Published var state = State.checking
    private static let source = URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!
    private let monitor = NWPathMonitor()
    private var task: Task<Void, Never>?

    /// Checks now and after every network or VPN change.
    func start() {
        guard monitor.pathUpdateHandler == nil else { return }
        monitor.pathUpdateHandler = { [weak self] _ in Task { @MainActor in self?.refresh() } }
        monitor.start(queue: .main)
    }

    func refresh() {
        task?.cancel()
        task = Task {
            // A network change comes as several events. Wait for the last one.
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            let result = await Self.look()
            if !Task.isCancelled { state = result }
        }
    }

    private static func look() async -> State {
        // A new session each time, so that a connection from before a VPN change is not reused.
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 8
        let session = URLSession(configuration: settings)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, _) = try? await session.data(from: source) else { return .unavailable }
        return parse(String(decoding: data, as: UTF8.self))
    }

    static func parse(_ text: String) -> State {
        var fields: [String: String] = [:]
        for line in text.split(separator: "\n") {
            let pair = line.split(separator: "=", maxSplits: 1)
            if pair.count == 2 { fields[String(pair[0])] = String(pair[1]) }
        }
        guard let ip = fields["ip"] else { return .unavailable }
        return .known(ip: ip, country: fields["loc"] ?? "")
    }

    static func flag(_ country: String) -> String {
        guard country.count == 2, country.allSatisfy({ ("A"..."Z").contains($0) }), country != "XX" else { return "" }
        return String(String.UnicodeScalarView(country.unicodeScalars.compactMap { UnicodeScalar(127397 + $0.value) }))
    }

    var text: String {
        switch state {
        case .checking: return "Checking"
        case .unavailable: return "Unavailable"
        case .known(let ip, let country):
            let name = Self.flag(country).isEmpty ? "" : Locale(identifier: "en").localizedString(forRegionCode: country) ?? country
            return [Self.flag(country), name, ip].filter { !$0.isEmpty }.joined(separator: "  ")
        }
    }
}
