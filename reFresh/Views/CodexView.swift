import SwiftUI

/// Every rite against every stat. Click a stat to rank the rites by it.
struct CodexView: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var ranking: Stat?
    @State private var hovered: String?
    @State private var opened: String?

    private let columnWidth: CGFloat = 78

    var body: some View {
        let kept = timesKept
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(ranking.map { "Ranked by effect on \($0.name)" } ?? "Click a rite to read about it, or a stat to rank by it")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.mutedText)
                Spacer()
                ForEach(Stat.allCases) { stat in
                    Button { ranking = ranking == stat ? nil : stat } label: {
                        Text(stat.shortName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ranking == stat ? AppTheme.background : AppTheme.text)
                            .frame(width: columnWidth - 6, height: 26)
                            .background(ranking == stat ? AppTheme.cyan : AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .frame(width: columnWidth)
                }
                Text("Days kept")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.mutedText)
                    .frame(width: columnWidth, alignment: .trailing)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
            Divider().overlay(AppTheme.hairline)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if let ranking {
                        ForEach(ranked(ranking)) { row($0, kept[$0.id] ?? 0) }
                    } else {
                        section("Morning", .morning, kept)
                        section("Day", .day, kept)
                        section("Night", .night, kept)
                        section("Weather", .weather, kept)
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: 1180)
        .glassPanel(padding: 12)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var timesKept: [String: Int] {
        store.logs.values.reduce(into: [:]) { counts, log in
            for id in Set(log.completedHabitIds) { counts[id, default: 0] += 1 }
        }
    }

    private func ranked(_ stat: Stat) -> [Rite] {
        RiteCatalog.rites
            .filter { $0.effects[stat] != 0 }
            .sorted { stat.inverted ? $0.effects[stat] < $1.effects[stat] : $0.effects[stat] > $1.effects[stat] }
    }

    @ViewBuilder
    private func section(_ title: String, _ slot: RiteSlot, _ kept: [String: Int]) -> some View {
        Text(title)
            .font(.display(14))
            .padding(.horizontal, 12)
            .padding(.top, 16)
            .padding(.bottom, 6)
        ForEach(RiteCatalog.rites(slot: slot)) { row($0, kept[$0.id] ?? 0) }
    }

    private func row(_ rite: Rite, _ kept: Int) -> some View {
        HStack(spacing: 0) {
            Image(systemName: rite.icon)
                .font(.system(size: 13))
                .foregroundStyle(rite.negative ? AppTheme.magenta : AppTheme.cyan)
                .frame(width: 30, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(rite.title).font(.system(size: 13, weight: .medium))
                Text(rite.detail).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
            }
            .popover(isPresented: Binding(get: { opened == rite.id }, set: { if !$0 { opened = nil } }), arrowEdge: .trailing) {
                RiteDetailPopover(rite: rite, dateKey: store.todayKey) { store.toggleHabit($0.id, dateKey: store.todayKey) }
            }
            Spacer(minLength: 8)
            ForEach(Stat.allCases) { stat in
                ZStack { effect(rite.effects[stat], stat) }.frame(width: columnWidth)
            }
            Text(kept == 0 ? "–" : "\(kept)")
                .font(.system(size: 13).monospacedDigit())
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: columnWidth, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(hovered == rite.id ? AppTheme.surface : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { hovered = $0 ? rite.id : (hovered == rite.id ? nil : hovered) }
        .contentShape(Rectangle())
        .onTapGesture { opened = rite.id }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { opened = rite.id }
        .accessibilityLabel(rite.title)
        .accessibilityValue(rite.effects.nonZero.map { "\($0.stat.name) \($0.value)" }.joined(separator: ", ") + ", kept \(kept) days")
    }

    @ViewBuilder
    private func effect(_ value: Int, _ stat: Stat) -> some View {
        if value != 0 {
            let tone = stat.isGood(value) ? AppTheme.cyan : AppTheme.magenta
            Text(value.signed)
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .frame(width: 44, height: 24)
                .background(tone.opacity(0.08 + 0.42 * Double(min(abs(value), 20)) / 20), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
    }
}
