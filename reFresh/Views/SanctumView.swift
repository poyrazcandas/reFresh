import SwiftUI

struct SanctumView: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var hovered: String?
    @State private var landed: Landed?
    @State private var surge: Surge?

    private struct Landed: Equatable {
        var id = UUID()
        var message: String
        var deltas: [Stat: Int]
    }

    private var log: DailyLog { store.displayLog(for: store.selectedDateKey) }

    var body: some View {
        let log = log
        let completed = Set(log.completedHabitIds)
        let stats = PlayerStats.compute(log: log)

        HStack(alignment: .top, spacing: 16) {
            leftColumn(completed)
                .frame(width: 300)
            VStack(spacing: 14) {
                FigureView(stats: stats, deltas: deltas(log), surge: surge, caption: caption(stats))
                CloseTheDayBar(log: log)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            rightColumn(completed)
                .frame(width: 300)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .task(id: landed?.id) {
            guard landed != nil else { return }
            try? await Task.sleep(for: .seconds(1.8))
            if !Task.isCancelled { landed = nil }
        }
        .task(id: surge) {
            guard surge != nil else { return }
            try? await Task.sleep(for: .seconds(Surge.duration + 0.1))
            if !Task.isCancelled { surge = nil }
        }
        .onChange(of: hovered) { _, id in
            if id != nil { landed = nil }
        }
        .onChange(of: log.rest) { _, _ in
            landed = nil
            surge = nil
        }
        .onChange(of: store.selectedDateKey) { _, _ in
            landed = nil
            surge = nil
        }
    }

    // MARK: Columns

    private func leftColumn(_ completed: Set<String>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    let plan = store.previousDayPlan(for: store.selectedDateKey)
                    if !plan.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("From the night before")
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.mutedText)
                            Text(plan).font(.system(size: 13, weight: .medium))
                        }
                        .padding(.horizontal, 8)
                    }
                    group("Day", .day, completed)
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            RecentDaysStrip()
        }
        .glassPanel(padding: 10)
    }

    private func rightColumn(_ completed: Set<String>) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            PhaseSwitcher()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch store.activePhase {
                    case .morning: group("Morning", .morning, completed)
                    case .night: group("Night", .night, completed)
                    case .day:
                        group("Morning", .morning, completed)
                        group("Night", .night, completed)
                    }
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            Divider().overlay(AppTheme.hairline)
            group("Weather", .weather, completed)
        }
        .glassPanel(padding: 10)
    }

    private func group(_ title: String, _ slot: RiteSlot, _ completed: Set<String>) -> some View {
        RiteGroup(title: title, slot: slot, completed: completed, hovered: $hovered, onToggle: toggle)
    }

    // MARK: Feedback

    private func deltas(_ log: DailyLog) -> [Stat: Int] {
        if let landed { return landed.deltas }
        guard let hovered else { return [:] }
        return PlayerStats.preview(toggling: hovered, in: log)
    }

    private func caption(_ stats: PlayerStatsSnapshot) -> String {
        if let landed { return landed.message }
        if let hovered, let rite = RiteCatalog.rite(id: hovered) { return rite.detail }
        if stats.rest { return stats.readinessHint }
        return "\(stats.readinessHint), \(stats.countedRites) of \(DailyProgress.fullDayTarget) rites"
    }

    private func toggle(_ rite: Rite) {
        let before = log
        let completing = !before.completedHabitIds.contains(rite.id)
        let change = PlayerStats.preview(toggling: rite.id, in: before)
        store.toggleHabit(rite.id)
        // Drop the hover preview, or it would flip to "what unchecking costs" under the cursor.
        hovered = nil
        let message = rite.negative
            ? (completing ? "\(rite.title). The fog thickens." : "\(rite.title) cleared")
            : (completing ? "\(rite.title), kept" : "\(rite.title), undone")
        landed = Landed(message: message, deltas: change)
        guard completing, !before.rest else { surge = nil; return }
        let completed = Set(before.completedHabitIds)
        let finishesDay = DailyProgress.readiness(completedIds: completed) < 100
            && DailyProgress.readiness(completedIds: completed.union([rite.id])) == 100
        if finishesDay {
            // The one rite that completes the day lights the whole body.
            landed?.message = "Full day. All \(DailyProgress.fullDayTarget) rites kept."
        }
        surge = Surge(
            start: Date(),
            stats: finishesDay ? Set(Stat.allCases) : Set(change.keys),
            negative: rite.negative
        )
    }
}

private struct PhaseSwitcher: View {
    @EnvironmentObject private var store: TrackerStore

    var body: some View {
        HStack(spacing: 2) {
            option("Auto", selected: store.phaseOverride == nil) { store.phaseOverride = nil }
                .help("Follow the clock. Right now that is \(store.autoPhase.title.lowercased()).")
            ForEach(DayPhase.allCases) { phase in
                option(phase.title, selected: store.phaseOverride == phase) { store.phaseOverride = phase }
            }
        }
        .padding(3)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func option(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(selected ? AppTheme.text : AppTheme.mutedText)
                .frame(maxWidth: .infinity, minHeight: 24)
                .background(selected ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct CloseTheDayBar: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(spacing: 8) {
                field("Best moment today", text: Binding(get: { log.highlight }, set: { store.setHighlight($0) }))
                Rectangle().fill(AppTheme.hairline).frame(height: 1)
                field("One line for tomorrow", text: Binding(get: { log.nextDayPlan }, set: { store.setNextDayPlan($0) }))
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Day rating").foregroundStyle(AppTheme.mutedText)
                    Spacer()
                    Text(log.rating.map { "\($0) / 10" } ?? "Not rated")
                        .foregroundStyle(log.rating == nil ? AppTheme.mutedText : AppTheme.text)
                        .monospacedDigit()
                }
                .font(.system(size: 12, weight: .medium))
                HStack(spacing: 3) {
                    ForEach(1...10, id: \.self) { value in
                        Button { store.setRating(log.rating == value ? nil : value) } label: {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(value <= (log.rating ?? 0) ? AppTheme.cyan : AppTheme.raised)
                                .frame(height: 20)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(log.rating == value ? "Clear rating" : "Rate \(value)")
                        .accessibilityLabel("Rate \(value) out of 10")
                    }
                }
            }
            .frame(width: 210)
        }
        .glassPanel()
    }

    private func field(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text, prompt: Text(prompt).foregroundStyle(AppTheme.mutedText))
            .textFieldStyle(.plain)
            .font(.system(size: 13))
    }
}
