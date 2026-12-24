import SwiftUI

struct MainView: View {
    var status: Status?
    var busy = false
    var problem: String?
    var toggle: () -> Void = {}
    var editList: () -> Void = {}

    private var off: Bool { status?.workOff ?? false }
    private var text: Color { off ? Palette.cream : Palette.ink }

    var body: some View {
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
            Spacer()
            panel
        }
        .foregroundStyle(text)
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 24)
        .frame(width: 400, height: 568)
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
        VStack(alignment: .leading, spacing: 14) {
            if let problem {
                Text(problem).font(.system(size: 12)).lineLimit(5).textSelection(.enabled)
            }
            if let status {
                row("Hosts", hosts(status), alert: status.workOff && status.notBlocked > 0)
                if !status.apps.isEmpty {
                    row("Apps", apps(status), alert: status.workOff && !status.openApps.isEmpty)
                }
                row("Work profiles", off ? "Set to block" : "Set to open")
            }
            Button(action: toggle) {
                Text(busy ? "Switching..." : off ? "Turn work on" : "Turn work off")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 46)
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

    private func row(_ name: String, _ value: String, alert: Bool = false) -> some View {
        HStack {
            Text(name).opacity(0.75)
            Spacer()
            Text(value).fontWeight(.medium).foregroundStyle(alert ? Palette.coral : text)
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
    private let horizon: CGFloat = 345

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Palette.day, Palette.haze], startPoint: .top, endPoint: .bottom)
            LinearGradient(stops: [.init(color: Palette.night, location: 0), .init(color: Palette.dusk, location: 0.38),
                                   .init(color: Palette.coral, location: 0.6)], startPoint: .top, endPoint: .bottom)
                .opacity(off ? 1 : 0)
            Circle().fill(Palette.sun)
                .frame(width: 130, height: 130)
                .offset(x: off ? 0 : 110, y: off ? horizon - 72 : 196)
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
                    .offset(x: off ? 0 : 110)
                    .opacity(off ? 0.9 : 0.55)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
