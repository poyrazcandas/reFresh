import SwiftUI

/// The daily basics as tiles: always in the same place, one click each.
struct BasicsGrid: View {
    @EnvironmentObject private var store: TrackerStore
    var rites: [Rite]
    var completed: Set<String>
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
            ForEach(rites) { tile($0) }
        }
    }

    private func tile(_ rite: Rite) -> some View {
        let done = completed.contains(rite.id)
        return Button { onToggle(rite) } label: {
            VStack(spacing: 4) {
                Image(systemName: done ? "checkmark" : rite.icon)
                    .font(.system(size: 14, weight: done ? .bold : .medium))
                    .foregroundStyle(done ? AppTheme.background : AppTheme.cyan)
                    .frame(height: 18)
                Text(rite.shortTitle)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(done ? AppTheme.background : AppTheme.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(height: 26)
            }
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(done ? AppTheme.cyan.opacity(0.85) : AppTheme.cyan.opacity(hovered == rite.id ? 0.20 : 0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: done)
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
        .contextMenu {
            Button("Remove from my routines") { store.setEssential(rite.id, false) }
        }
        .help(rite.title)
        .accessibilityLabel(rite.title)
        .accessibilityValue(done ? "Checked" : "Not checked")
        .accessibilityAddTraits(.isToggle)
    }
}

/// Picks which rites count as daily basics.
struct BasicsMenu: View {
    @EnvironmentObject private var store: TrackerStore

    var body: some View {
        Menu("Change") {
            ForEach(DailyProgress.blocks, id: \.self) { slot in
                Section(slot.title) {
                    ForEach(RiteCatalog.grouped(RiteCatalog.rites(slot: slot)), id: \.category) { group in
                        Menu(group.category.title) {
                            ForEach(group.rites) { rite in
                                Toggle(rite.title, isOn: Binding(
                                    get: { store.essentials.contains(rite.id) },
                                    set: { store.setEssential(rite.id, $0) }
                                ))
                            }
                        }
                    }
                }
            }
            Divider()
            Button("Reset to the default set") { store.setRoutines(nil) }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(AppTheme.cyan)
        .accessibilityLabel("Change your routines")
    }
}

/// Title, progress and one optional control. The same for every level of the plan.
struct TierHeader<Trailing: View>: View {
    var title: String
    var count: String?
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.display(13))
            if let count { Text(count).font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText) }
            Spacer(minLength: 4)
            trailing()
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 22)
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
