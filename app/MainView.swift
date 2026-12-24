import SwiftUI

struct MainView: View {
    var status: Status?
    var indicators: [Indicator]?
    var place = "Checking"
    var ip = ""
    var details: [Detail] = []
    var busy = false
    var problem: String?
    var fixing: Fix?
    var fix: (Indicator) -> Fix? = { _ in nil }
    var apply: (Fix) -> Void = { _ in }
    var toggle: () -> Void = {}
    var editList: () -> Void = {}

    private var off: Bool { status?.workOff ?? false }
    private var text: Color { off ? Palette.cream : Palette.ink }

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Logo(size: 34)
                    Text("Work Block").font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .padding(.top, 26)
                Text(subtitle)
                    .font(.system(size: 14))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                Spacer(minLength: 0)
                addressCard
            }
            .frame(width: 300, alignment: .leading)
            .padding(.top, 8)
            panel.frame(maxHeight: .infinity)
        }
        .foregroundStyle(text)
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .frame(width: 820, height: 492)
        .background(alignment: .top) { Scene(off: off).ignoresSafeArea() }
        .animation(.easeInOut(duration: 0.9), value: off)
    }

    private var title: String {
        guard status != nil else { return problem == nil ? "Checking" : "Not ready" }
        return off ? "Work is off" : "Work is on"
    }

    private var subtitle: String {
        guard status != nil else { return problem == nil ? "Reading the current state." : "The work command did not answer as expected." }
        if off, let status, status.notBlocked > 0 { return "Some hosts are not blocked yet. See the list below." }
        return off ? "Enjoy your time away. You are still signed in." : "Work services can connect from this Mac."
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 11) {
            if let problem {
                Text(problem).font(.system(size: 12)).lineLimit(2).textSelection(.enabled)
            }
            if let status {
                row("Hosts", hosts(status), alert: status.workOff && status.notBlocked > 0)
                if !status.apps.isEmpty {
                    row("Apps", apps(status), alert: status.workOff && !status.openApps.isEmpty)
                }
                row("Browser extension", off ? "Set to block" : "Set to open")
                Divider().overlay(text.opacity(0.2))
                Text(leftoverTitle).font(.system(size: 13, weight: .semibold))
                if indicators?.isEmpty == true {
                    Text("Run install.sh again to update the work command.").font(.system(size: 12))
                }
                ForEach(indicators ?? []) { indicatorRow($0) }
            }
            Spacer(minLength: 0)
            Button(action: toggle) {
                Text(busy ? "Switching..." : off ? "Turn work on" : "Turn work off")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(off ? Palette.night : Palette.cream)
                    .background(off ? Palette.sun : Palette.ink, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
            .disabled(busy || status == nil)
            .opacity(busy || status == nil ? 0.6 : 1)
            .padding(.top, 4)
            HStack(alignment: .firstTextBaseline) {
                Text(off ? "Keep work browser windows closed." : "Save your work first.")
                Spacer()
                Button("Edit list", action: editList).buttonStyle(.plain).underline()
            }
            .font(.system(size: 12))
        }
        .padding(18)
        .background(off ? Palette.night : Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var addressCard: some View {
        VStack(spacing: 6) {
            HStack {
                Text(place).lineLimit(1).fixedSize()
                Spacer()
                Text(ip).lineLimit(1).truncationMode(.middle).textSelection(.enabled).help(ip)
            }
            .font(.system(size: 13, weight: .semibold))
            .padding(.bottom, 3)
            ForEach(details) { item in
                HStack {
                    Text(item.name).opacity(0.75).fixedSize()
                    Spacer()
                    Text(item.value).lineLimit(1).textSelection(.enabled).help(item.value)
                }
                .font(.system(size: 12))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(14)
        .background(off ? Palette.night : Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .help("The address that websites see now, with your VPN if it is on. Checked with Cloudflare and ipwho.is.")
    }

    private var leftoverTitle: String {
        guard let indicators else { return "Checking what is active" }
        if indicators.isEmpty { return "Activity was not checked" }
        guard off else { return "Active on this Mac" }
        let found = indicators.filter { $0.state == .found }.count
        if found > 0 { return "Still active on this Mac" }
        if indicators.contains(where: { $0.state == .unknown }) { return "Nothing found, some checks did not run" }
        return indicators.contains { $0.state == .blocked } ? "Work profiles are loaded, but blocked" : "Nothing left running"
    }

    private func indicatorRow(_ item: Indicator) -> some View {
        let color = item.state == .unknown ? text.opacity(0.5) : item.state == .clear || item.state == .blocked ? Palette.clear : off ? Palette.coral : Palette.sun
        let icon = item.state == .unknown ? "questionmark.circle" : item.state == .clear ? "checkmark.circle.fill" : item.state == .blocked ? "lock.circle.fill" : "exclamationmark.circle.fill"
        let action = fix(item)
        return HStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 15)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(.system(size: 13, weight: .medium))
                Text(item.value.prefix(1).uppercased() + item.value.dropFirst())
                    .font(.system(size: 12)).opacity(0.75).lineLimit(1).help(item.value)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            if let action {
                Button { apply(action) } label: {
                    Text(fixing == action ? "Working..." : action.title)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12).frame(height: 26)
                        .background(text.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
                .disabled(busy || fixing != nil)
                .help(action.help)
            }
        }
        .frame(height: 32)
    }

    private func row(_ name: String, _ value: String, alert: Bool = false) -> some View {
        HStack {
            Text(name).opacity(0.75)
            Spacer()
            Text(value).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.8).textSelection(.enabled).foregroundStyle(alert ? Palette.coral : text)
        }
        .font(.system(size: 13))
        .accessibilityElement(children: .combine)
    }

    private func hosts(_ s: Status) -> String {
        if !s.workOff { return "\(s.hosts) on your list" }
        return s.notBlocked == 0 ? "All \(s.hosts) blocked" : "\(s.notBlocked) of \(s.hosts) not blocked"
    }

    private func apps(_ s: Status) -> String {
        s.openApps.isEmpty ? "\(s.apps.joined(separator: ", ")) closed" : "\(s.openApps.joined(separator: ", ")) open"
    }
}

/// Day over the sea while work is on, sunset while it is off.
private struct Scene: View {
    var off: Bool
    private let horizon: CGFloat = 262

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Palette.day, Palette.haze], startPoint: .top, endPoint: .bottom)
            LinearGradient(stops: [.init(color: Palette.night, location: 0), .init(color: Palette.dusk, location: 0.3),
                                   .init(color: Palette.coral, location: 0.52)], startPoint: .top, endPoint: .bottom)
                .opacity(off ? 1 : 0)
            Circle().fill(Palette.sun)
                .frame(width: 130, height: 130)
                .offset(x: off ? -236 : -186, y: off ? horizon - 72 : 150)
            VStack(spacing: 0) {
                Color.clear.frame(height: horizon)
                ZStack(alignment: .top) {
                    Color(red: 0.36, green: 0.62, blue: 0.70)
                    Color(red: 0.16, green: 0.22, blue: 0.36).opacity(off ? 1 : 0)
                    VStack(spacing: 7) {
                        ForEach([92, 58, 30], id: \.self) { width in
                            Capsule().fill(Palette.sun).frame(width: CGFloat(width), height: 3)
                        }
                    }
                    .padding(.top, 8)
                    .offset(x: off ? -236 : -186)
                    .opacity(off ? 0.9 : 0.55)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
