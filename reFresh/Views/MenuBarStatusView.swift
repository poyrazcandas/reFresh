import AppKit
import SwiftUI

/// Enough to check off the next rites without opening the window.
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
                Spacer()
                Text("Fog \(stats.brainFog)").foregroundStyle(.secondary).monospacedDigit()
            }
            if !log.rest {
                Divider()
                let next = nextRites(log), pursuits = nextPursuits(log)
                if next.isEmpty && pursuits.isEmpty {
                    Text(log.activePlan == nil ? "Every \(store.autoPhase.title.lowercased()) rite is kept." : "Nothing left in the plan for now.").foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(pursuits) { task in
                            Toggle(task.title, isOn: Binding(
                                get: { false },
                                set: { _ in store.togglePursuitStep(task.step, dateKey: store.todayKey) }
                            ))
                            .toggleStyle(.checkbox)
                        }
                        ForEach(next) { rite in
                            Toggle(rite.title, isOn: Binding(
                                get: { false },
                                set: { _ in store.toggleHabit(rite.id, dateKey: store.todayKey) }
                            ))
                            .toggleStyle(.checkbox)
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

    private func nextPursuits(_ log: DailyLog) -> [PursuitTask] {
        let hour = Calendar.current.component(.hour, from: store.now), aside = log.activePlan?.setAsideIds ?? []
        return store.pursuitTasks(in: log.activePlan).filter { !$0.step.isDone(in: log) && !aside.contains($0.id) && PursuitGuide.fits($0, hour: hour) }
    }

    private func nextRites(_ log: DailyLog) -> [Rite] {
        if log.activePlan != nil {
            return Array(DayGuide.queue(log: log, phase: store.autoPhase, hour: Calendar.current.component(.hour, from: store.now), essentials: store.essentials).prefix(6))
        }
        let slot: RiteSlot
        switch store.autoPhase {
        case .morning: slot = .morning
        case .day: slot = .day
        case .night: slot = .night
        }
        return Array(RiteCatalog.rites(slot: slot).filter { !log.completedHabitIds.contains($0.id) }.prefix(6))
    }
}
