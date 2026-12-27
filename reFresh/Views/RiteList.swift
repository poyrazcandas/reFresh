import SwiftUI

struct RiteGroup: View {
    var title: String
    var slot: RiteSlot
    var completed: Set<String>
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void

    var body: some View {
        let rites = RiteCatalog.rites(slot: slot)
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.display(13))
                Spacer()
                status(rites)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 5)
            ForEach(rites) { rite in
                RiteRow(rite: rite, checked: completed.contains(rite.id), hovered: $hovered) { onToggle(rite) }
            }
        }
    }

    @ViewBuilder
    private func status(_ rites: [Rite]) -> some View {
        if slot == .weather {
            let marks = rites.filter { completed.contains($0.id) }.count
            Text(marks == 0 ? "Clear" : "\(marks) marked")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(marks == 0 ? AppTheme.mutedText : AppTheme.magenta)
        } else {
            let progress = DailyProgress.progress(slot, completedIds: completed)
            HStack(spacing: 4) {
                if progress.isComplete { Image(systemName: "checkmark.circle.fill").font(.system(size: 11)) }
                Text("\(progress.completed) of \(progress.target)").monospacedDigit()
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(progress.isComplete ? AppTheme.cyan : AppTheme.mutedText)
            .help("\(progress.target) of these make a full \(title.lowercased()). Extra ones still raise your stats.")
        }
    }
}

private struct RiteRow: View {
    var rite: Rite
    var checked: Bool
    @Binding var hovered: String?
    var action: () -> Void

    private var accent: Color { rite.negative ? AppTheme.magenta : AppTheme.cyan }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(checked ? accent : AppTheme.raised)
                    Image(systemName: checked && !rite.negative ? "checkmark" : rite.icon)
                        .font(.system(size: 10.5, weight: checked ? .bold : .medium))
                        .foregroundStyle(checked ? AppTheme.background : AppTheme.mutedText)
                }
                .frame(width: 22, height: 22)
                Text(rite.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(checked ? AppTheme.mutedText : AppTheme.text)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let top = rite.effects.strongest {
                    Text("\(top.value.signed) \(top.stat.shortName)")
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(hovered == rite.id ? AppTheme.text : AppTheme.mutedText)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .contentShape(Rectangle())
            .background(hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: checked)
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
        .accessibilityLabel(rite.title)
        .accessibilityValue(checked ? "Checked" : "Not checked")
        .accessibilityHint(rite.effects.nonZero.map { "\($0.stat.name) \($0.value)" }.joined(separator: ", "))
        .accessibilityAddTraits(.isToggle)
    }
}

/// Two weeks at a glance; click a day to open it.
struct RecentDaysStrip: View {
    @EnvironmentObject private var store: TrackerStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last 14 days").font(.display(13))
            HStack(alignment: .bottom, spacing: 4) {
                ForEach((0..<14).reversed(), id: \.self) { offset in
                    day(DateKeys.addDays(store.todayKey, -offset))
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func day(_ key: String) -> some View {
        let log = store.displayLog(for: key)
        let stats = PlayerStats.compute(log: log)
        let selected = key == store.selectedDateKey
        let title = DateKeys.formatDisplayDate(key, today: store.todayKey)
        return Button { store.changeDate(to: key) } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 3).fill(AppTheme.raised)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(log.rest ? AppTheme.violet : AppTheme.cyan)
                        .frame(height: 36 * CGFloat(stats.readiness) / 100)
                }
                .frame(height: 36)
                Text(String(Int(key.suffix(2)) ?? 0))
                    .font(.system(size: 10, weight: selected ? .bold : .regular).monospacedDigit())
                    .foregroundStyle(selected ? AppTheme.text : AppTheme.mutedText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(log.rest ? "\(title): rest day" : "\(title): \(stats.readiness)% ready")
        .accessibilityLabel(title)
        .accessibilityValue(log.rest ? "Rest day" : "\(stats.readiness) percent ready")
    }
}
