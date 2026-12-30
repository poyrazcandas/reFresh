import SwiftUI

/// Today in three levels: the basics, a few priorities, and what fits if there is time.
struct PlanPanel: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    var plan: DayPlan
    var current: String?
    @Binding var focused: String?
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    var onTogglePursuit: (PursuitTask) -> Void
    var onEdit: () -> Void
    @AppStorage("showsExtras") private var showsExtras = false

    var body: some View {
        let completed = Set(log.completedHabitIds)
        let basics = store.basics
        let counted = basics.filter { plan.riteIds.contains($0.id) || completed.contains($0.id) }
        let pursuits = store.pursuitTasks(forDay: plan)
        let pursuitRites = Set(pursuits.compactMap(\.step.riteId))
        let priorities = plan.rites.filter { !store.essentials.contains($0.id) && !pursuitRites.contains($0.id) }
        VStack(alignment: .leading, spacing: 12) {
            PhaseSwitcher()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if !basics.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            TierHeader(title: "Daily basics", count: progress(counted, completed)) { BasicsMenu() }
                            BasicsGrid(rites: basics, completed: completed, selected: focused ?? current, counted: Set(plan.riteIds), hovered: $hovered, onToggle: onToggle) { focused = $0.id }
                        }
                    }
                    if !pursuits.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            TierHeader(title: "Your pursuits", count: "\(pursuits.filter { $0.step.isDone(in: log) }.count) of \(pursuits.count)") {}
                            ForEach(pursuits) { task in
                                row(task.step.riteId ?? task.id, task.title, note: task.pursuit.name, done: task.step.isDone(in: log), quiet: false) { onTogglePursuit(task) }
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        TierHeader(title: "Priorities", count: priorities.isEmpty ? nil : progress(priorities, completed)) {
                            Button("Edit plan", action: onEdit)
                                .buttonStyle(.plain)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.cyan)
                        }
                        if priorities.isEmpty {
                            Text(pursuits.isEmpty ? "Only the basics today." : "Nothing beyond your pursuits today.").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).padding(.horizontal, 8)
                        }
                        ForEach(priorities) { row($0, completed, quiet: false) }
                    }
                    extras(completed)
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            Divider().overlay(AppTheme.hairline)
            RiteGroup(title: "Weather", slot: .weather, completed: completed, hovered: $hovered, onToggle: onToggle)
            RecentDaysStrip()
        }
        .glassPanel(padding: 10)
    }

    private func progress(_ rites: [Rite], _ completed: Set<String>) -> String {
        "\(rites.filter { completed.contains($0.id) }.count) of \(rites.count)"
    }

    /// Optional, so it stays folded until asked for and shows no target.
    @ViewBuilder
    private func extras(_ completed: Set<String>) -> some View {
        let unplanned = RiteCatalog.rites.filter {
            !$0.negative && !store.essentials.contains($0.id) && completed.contains($0.id) && !plan.riteIds.contains($0.id) && !plan.bonusIds.contains($0.id)
        }
        let rites = plan.bonusRites + unplanned
        if !rites.isEmpty {
            let done = rites.filter { completed.contains($0.id) }.count
            VStack(alignment: .leading, spacing: 4) {
                Button { showsExtras.toggle() } label: {
                    TierHeader(title: "If you have time", count: done == 0 ? "\(rites.count)" : "\(done) done") {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(AppTheme.mutedText)
                            .rotationEffect(.degrees(showsExtras ? 90 : 0))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(showsExtras ? "Open" : "Folded")
                if showsExtras { ForEach(rites) { row($0, completed, quiet: true) } }
            }
        }
    }

    private func row(_ rite: Rite, _ completed: Set<String>, quiet: Bool) -> some View {
        row(rite.id, rite.title, note: rite.category.shortTitle, done: completed.contains(rite.id), quiet: quiet) { onToggle(rite) }
            .contextMenu {
                Button("Make it a daily basic") { store.setEssential(rite.id, true) }
            }
    }

    private func row(_ id: String, _ title: String, note: String, done: Bool, quiet: Bool, onTick: @escaping () -> Void) -> some View {
        let aside = !done && plan.setAsideIds.contains(id)
        let shown = (focused ?? current) == id
        return HStack(spacing: 0) {
            Button(action: onTick) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(done ? AppTheme.cyan : AppTheme.raised)
                    if done { Image(systemName: "checkmark").font(.system(size: 10.5, weight: .bold)).foregroundStyle(AppTheme.background) }
                }
                .frame(width: 20, height: 20)
                .padding(.leading, 8)
                .padding(.trailing, 9)
                .frame(height: quiet ? 30 : 36)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(done ? "Checked" : "Not checked")
            .accessibilityAddTraits(.isToggle)
            Button { focused = id } label: {
                HStack {
                    Text(title)
                        .font(.system(size: quiet ? 13 : 14, weight: quiet ? .regular : .semibold))
                        .foregroundStyle(done || aside || quiet ? AppTheme.mutedText : AppTheme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer(minLength: 4)
                    Text(aside ? "Not today" : note)
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.mutedText)
                        .lineLimit(1)
                        .frame(maxWidth: 104, alignment: .trailing)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.trailing, 8)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About \(title)")
        }
        .frame(height: quiet ? 30 : 36)
        .background(shown || hovered == id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { inside in
            if inside { hovered = id } else if hovered == id { hovered = nil }
        }
    }
}

extension RiteSlot {
    var title: String {
        switch self {
        case .morning: return "Morning"
        case .day: return "Day"
        case .night: return "Night"
        case .weather: return "Weather"
        }
    }
}
