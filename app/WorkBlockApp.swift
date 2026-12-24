import SwiftUI

@main
struct WorkBlockApp: App {
    @StateObject private var work = Switch()
    @StateObject private var address = Address()

    var body: some SwiftUI.Scene {
        Window("Work Block", id: "main") {
            MainView(status: work.status, indicators: work.indicators, place: address.place, ip: address.ip,
                     details: address.details, busy: work.busy, problem: work.problem,
                     fixing: work.fixing, fix: { item in Switch.fix(for: item) },
                     apply: { fix in Task { await work.apply(fix) } },
                     toggle: { Task { await work.toggle() } },
                     editList: { NSWorkspace.shared.open(Switch.config) })
                .task {
                    address.start()
                    await work.refresh()
                    while !Task.isCancelled {
                        await work.check()
                        try? await Task.sleep(nanoseconds: 5_000_000_000)
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await work.refresh() }
                    address.refresh()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
