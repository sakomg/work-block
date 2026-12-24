import SwiftUI

@main
struct WorkBlockApp: App {
    @StateObject private var work = Switch()

    var body: some SwiftUI.Scene {
        Window("Work Block", id: "main") {
            MainView(status: work.status, busy: work.busy, problem: work.problem,
                     toggle: { Task { await work.toggle() } },
                     editList: { NSWorkspace.shared.open(Switch.config) })
                .task { await work.refresh() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await work.refresh() }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
