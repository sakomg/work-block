import Foundation
import Network

/// One line of the IP card.
struct Detail: Equatable, Identifiable {
    var id: String { name }
    let name: String
    let value: String
}

/// The address and country that websites see. Asks Cloudflare, because a Mac cannot know this by itself.
@MainActor
final class Address: ObservableObject {
    enum State: Equatable {
        case checking, unavailable
        case known(ip: String, country: String)
    }

    @Published var state = State.checking
    @Published private(set) var provider = Address.empty("Checking")
    @Published private var tunnel: String?
    private var loaded: String?
    private static let source = URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!
    private let monitor = NWPathMonitor()
    private var task: Task<Void, Never>?

    /// Checks now and after every network or VPN change.
    func start() {
        guard monitor.pathUpdateHandler == nil else { return }
        monitor.pathUpdateHandler = { [weak self] path in
            // The first interface carries the default route. VPN apps create utun, ipsec or ppp interfaces.
            let name = path.availableInterfaces.first?.name ?? ""
            let tunnel = ["utun", "ipsec", "ppp"].contains(where: name.hasPrefix) ? name : nil
            Task { @MainActor in
                self?.tunnel = tunnel
                self?.refresh()
            }
        }
        monitor.start(queue: .main)
    }

    func refresh() {
        task?.cancel()
        task = Task {
            // A network change comes as several events. Wait for the last one.
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            let result = await Self.look()
            guard !Task.isCancelled else { return }
            state = result
            await loadProvider()
        }
    }

    /// The card always has the same lines, so nothing moves when the answers arrive.
    var details: [Detail] { provider + local() }

    static func empty(_ value: String) -> [Detail] {
        ["Provider", "Address owner", "Network type", "Location", "Time zone"].map { Detail(name: $0, value: value) }
    }

    /// Asks ipwho.is once for each new address.
    private func loadProvider() async {
        guard case .known(let ip, _) = state, let url = URL(string: "https://ipwho.is/\(ip)") else {
            loaded = nil
            provider = Self.empty("Unavailable")
            return
        }
        guard ip != loaded else { return }
        provider = Self.empty("Checking")
        let answer = await Self.fetch(url).flatMap(Self.provider)
        // The address may have changed while the answer was on its way.
        guard !Task.isCancelled, case .known(ip, _) = state else { return }
        loaded = answer == nil ? nil : ip
        provider = answer ?? Self.empty("Unavailable")
    }

    static func provider(_ data: Data) -> [Detail]? {
        struct Answer: Decodable {
            struct Connection: Decodable { var asn: Int?; var org: String?; var isp: String?; var type: String? }
            struct Zone: Decodable { var id: String? }
            var success: Bool
            var city: String?
            var country: String?
            var connection: Connection?
            var timezone: Zone?
        }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data), answer.success else { return nil }
        let link = answer.connection
        let types = ["hosting": "Data center", "isp": "Internet provider", "business": "Company", "education": "Education", "government": "Government"]
        let type = link?.type.map { types[$0.lowercased()] ?? $0.capitalized }
        let provider = [filled(link?.isp) ?? filled(link?.org), link?.asn.map { "AS\($0)" }].compactMap { $0 }.joined(separator: ", ")
        let zone = answer.timezone?.id.flatMap(TimeZone.init(identifier:))
        let sameTime = zone?.secondsFromGMT() == TimeZone.current.secondsFromGMT()
        let location = [answer.city, answer.country].compactMap(filled).joined(separator: ", ")
        let values = [provider, link?.org, type, location, zone.map { sameTime ? "Same as this Mac" : "\($0.identifier), not as this Mac" }]
        return zip(empty(""), values).map { Detail(name: $0.name, value: filled($1) ?? "Unknown") }
    }

    private static func filled(_ text: String?) -> String? { text?.isEmpty == false ? text : nil }

    /// What this Mac knows without asking anyone.
    private func local() -> [Detail] {
        [Detail(name: "VPN on this Mac", value: tunnel.map { "On, \($0)" } ?? "Off"),
         Detail(name: "System proxy", value: Self.proxy(CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] ?? [:]))]
    }

    static func proxy(_ settings: [String: Any]) -> String {
        let kinds = [("HTTPEnable", "HTTP"), ("HTTPSEnable", "HTTPS"), ("SOCKSEnable", "SOCKS"), ("ProxyAutoConfigEnable", "automatic")]
        let on = kinds.filter { settings[$0.0] as? Int == 1 }.map(\.1)
        return on.isEmpty ? "Off" : "On, \(on.joined(separator: ", "))"
    }

    private static func look() async -> State {
        guard let data = await fetch(source) else { return .unavailable }
        return parse(String(decoding: data, as: UTF8.self))
    }

    private static func fetch(_ url: URL) async -> Data? {
        // A new session each time, so that a connection from before a VPN change is not reused.
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 8
        let session = URLSession(configuration: settings)
        defer { session.finishTasksAndInvalidate() }
        return try? await session.data(from: url).0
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

    var place: String {
        switch state {
        case .checking: return "Checking"
        case .unavailable: return "Unavailable"
        case .known(_, let country):
            let flag = Self.flag(country)
            return flag.isEmpty ? "Unknown country" : "\(flag)  \(Locale(identifier: "en").localizedString(forRegionCode: country) ?? country)"
        }
    }

    var ip: String {
        if case .known(let ip, _) = state { return ip }
        return ""
    }
}
