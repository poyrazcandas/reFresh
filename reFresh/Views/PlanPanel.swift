import SwiftUI

/// Only what was planned for today. Pick a row to read about it, tick the box to keep it.
struct PlanPanel: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    var plan: DayPlan
    var current: String?
    @Binding var focused: String?
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    var onEdit: () -> Void

    var body: some View {
        let completed = Set(log.completedHabitIds)
        VStack(alignment: .leading, spacing: 12) {
            PhaseSwitcher()
            HStack(alignment: .firstTextBaseline) {
                Text("Today's plan").font(.display(14))
                Spacer()
                Button("Edit", action: onEdit)
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.cyan)
            }
            .padding(.horizontal, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(DailyProgress.blocks, id: \.self) { slot in
                        let rites = plan.rites.filter { $0.slot == slot }
                        if !rites.isEmpty { block(slot, rites, completed) }
                    }
                    let extras = RiteCatalog.rites.filter { !$0.negative && completed.contains($0.id) && !plan.riteIds.contains($0.id) }
                    if !extras.isEmpty {
                        VStack(alignment: .leading, spacing: 1) {
                            heading("Extra", nil)
                            ForEach(extras) { row($0, completed) }
                        }
                    }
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

    private func block(_ slot: RiteSlot, _ rites: [Rite], _ completed: Set<String>) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            heading(slot.title, "\(rites.filter { completed.contains($0.id) }.count) of \(rites.count)")
            ForEach(rites) { row($0, completed) }
        }
    }

    private func heading(_ title: String, _ count: String?) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let count { Text(count).monospacedDigit() }
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(AppTheme.mutedText)
        .padding(.horizontal, 8)
        .padding(.bottom, 3)
    }

    private func row(_ rite: Rite, _ completed: Set<String>) -> some View {
        let done = completed.contains(rite.id)
        let aside = !done && plan.setAsideIds.contains(rite.id)
        let shown = (focused ?? current) == rite.id
        return HStack(spacing: 0) {
            Button { onToggle(rite) } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(done ? AppTheme.cyan : AppTheme.raised)
                    if done { Image(systemName: "checkmark").font(.system(size: 10.5, weight: .bold)).foregroundStyle(AppTheme.background) }
                }
                .frame(width: 20, height: 20)
                .padding(.leading, 8)
                .padding(.trailing, 9)
                .frame(height: 32)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(rite.title)
            .accessibilityValue(done ? "Checked" : "Not checked")
            .accessibilityAddTraits(.isToggle)
            Button { focused = rite.id } label: {
                HStack {
                    Text(rite.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(done || aside ? AppTheme.mutedText : AppTheme.text)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(aside ? "Not today" : GuideFormat.minutes(plan.minutes(rite)))
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(AppTheme.mutedText)
                        .fixedSize()
                }
                .padding(.trailing, 8)
                .frame(height: 32)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About \(rite.title)")
        }
        .background(shown || hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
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
