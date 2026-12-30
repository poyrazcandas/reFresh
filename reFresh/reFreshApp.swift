import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    // The menu bar item keeps working after the window is closed.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

@main
struct reFreshApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = TrackerStore()

    var body: some Scene {
        Window("reFresh", id: "main") {
            AppShellView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .frame(minWidth: 1120, minHeight: 740)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1440, height: 920)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Go") {
                Button("Sanctum") { store.selectedTab = .daily }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Pursuits") { store.selectedTab = .pursuits }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Codex") { store.selectedTab = .habits }
                    .keyboardShortcut("3", modifiers: .command)
                Button("Insights") { store.selectedTab = .insights }
                    .keyboardShortcut("4", modifiers: .command)
                Divider()
                Button("Finish Current Routine") {
                    store.openDay(store.todayKey)
                    store.completeRoutine(store.activePhase, dateKey: store.todayKey)
                }
                .keyboardShortcut(.return, modifiers: .command)
                Button(store.showsAllRites ? "Simple Day" : "All Rites") {
                    store.selectedTab = .daily
                    store.showsAllRites.toggle()
                }
                .keyboardShortcut("l", modifiers: .command)
                Button("Plan More for Today") {
                    store.openDay(store.todayKey)
                    store.showsAllRites = false
                    store.planning = true
                }
                Button("Routines, Week and Sleep…") { store.showsSetup = true }
                Divider()
                Button("Morning rites") { store.phaseOverride = .morning }
                    .keyboardShortcut("m", modifiers: [.command, .shift])
                Button("Day rites") { store.phaseOverride = .day }
                    .keyboardShortcut("d", modifiers: [.command, .shift])
                Button("Night rites") { store.phaseOverride = .night }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
                Button("Follow the clock") { store.phaseOverride = nil }
                    .keyboardShortcut("a", modifiers: [.command, .shift])
                Divider()
                Button("Previous Day") { store.shiftDate(-1) }
                    .keyboardShortcut("[", modifiers: .command)
                Button("Next Day") { store.shiftDate(1) }
                    .keyboardShortcut("]", modifiers: .command)
                Button("Today") { store.goToToday() }
                    .keyboardShortcut("t", modifiers: .command)
            }
            CommandGroup(after: .saveItem) {
                Button("Export tracker.json…") { store.exportTracker() }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
        }

        MenuBarExtra("reFresh", systemImage: "waveform.path.ecg") {
            MenuBarStatusView()
                .environmentObject(store)
        }
        .menuBarExtraStyle(.window)
    }
}
