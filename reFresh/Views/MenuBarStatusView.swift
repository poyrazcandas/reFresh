import AppKit
import SwiftUI

/// The current routine and this week's training, without opening the window.
struct MenuBarStatusView: View {
    @EnvironmentObject private var store: TrackerStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let log = store.displayLog(for: store.todayKey)
        let stats = PlayerStats.compute(log: log)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(stats.readiness)%").font(.display(24).monospacedDigit())
                Text(stats.readinessHint).foregroundStyle(.secondary)
            }
            if !log.rest {
                Divider()
                routine(log)
                if !store.weekly.isEmpty {
                    Divider()
                    checks(store.weekly.compactMap(\.rite), log)
                }
                let pursuits = store.pursuitTasks(in: log.activePlan)
                if !pursuits.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(pursuits) { task in
                            check(task.title, task.step.isDone(in: log)) { store.togglePursuitStep(task.step, dateKey: store.todayKey) }
                        }
                    }
                }
            }
            Divider()
            HStack {
                Button("Open reFresh") {
                    store.selectedTab = .daily
                    store.goToToday()
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 280)
        .disabled(!store.loaded)
    }

    @ViewBuilder
    private func routine(_ log: DailyLog) -> some View {
        let phase = store.autoPhase, steps = store.routines.steps(phase)
        let open = steps.filter { !log.completedHabitIds.contains($0.id) }
        HStack {
            Text(phase.title).font(.headline)
            Spacer()
            if open.isEmpty { Text("Done").foregroundStyle(.secondary) } else {
                Button("All done") { store.completeRoutine(phase, dateKey: store.todayKey) }.buttonStyle(.borderedProminent)
            }
        }
        if !open.isEmpty { checks(steps, log) }
    }

    private func checks(_ rites: [Rite], _ log: DailyLog) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rites) { rite in
                check(rite.title, log.completedHabitIds.contains(rite.id)) { store.toggleHabit(rite.id, dateKey: store.todayKey) }
            }
        }
    }

    private func check(_ title: String, _ done: Bool, _ toggle: @escaping () -> Void) -> some View {
        Toggle(title, isOn: Binding(get: { done }, set: { _ in toggle() })).toggleStyle(.checkbox)
    }
}
