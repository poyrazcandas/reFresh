import SwiftUI

/// One line under the figure: what has landed, and what is one step away.
struct ComboRow: View {
    var completed: Set<String>
    /// Plays an effect again.
    var onReplay: (Combo) -> Void
    @State private var showsAll = false

    var body: some View {
        let active = Combo.active(completed)
        let near = Combo.close(completed).first
        Button { showsAll = true } label: {
            HStack(spacing: 6) {
                ForEach(active) { combo in
                    Image(systemName: combo.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.background)
                        .frame(width: 24, height: 24)
                        .background(AppTheme.cyan, in: Circle())
                        .transition(.scale.combined(with: .opacity))
                }
                Text(label(active, near))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.mutedText)
                    .lineLimit(1)
                Image(systemName: "chevron.right").font(.system(size: 8, weight: .bold)).foregroundStyle(AppTheme.mutedText)
            }
            .padding(.leading, active.isEmpty ? 10 : 3)
            .padding(.trailing, 10)
            .frame(height: 30)
            .background(AppTheme.surface, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: active)
        .accessibilityLabel("Combos")
        .accessibilityValue("\(active.map(\.title).joined(separator: ", ")). \(label(active, near))")
        .popover(isPresented: $showsAll, arrowEdge: .top) {
            ComboList(completed: completed) { combo in
                showsAll = false
                onReplay(combo)
            }
        }
    }

    private func label(_ active: [Combo], _ near: Combo?) -> String {
        if let near, let part = near.missing(completed).first { return "\(near.title): \(part.title.lowercased()) to go" }
        if active.count == 1 { return active[0].title }
        return active.isEmpty ? "Combos" : "\(active.count) combos"
    }
}

private struct ComboList: View {
    var completed: Set<String>
    var onReplay: (Combo) -> Void

    var body: some View {
        let active = Combo.active(completed)
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Combos").font(.display(16))
                Text(active.count >= Combo.radiantCount ? "Three in one day. You are radiant." : "Keep all three parts in one day. Purely a bonus.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
            }
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(Combo.all) { row($0, landed: active.contains($0)) }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(16)
        .frame(width: 400, height: 520)
        .background(AppTheme.card)
        .foregroundStyle(AppTheme.text)
        .preferredColorScheme(.dark)
    }

    private func row(_ combo: Combo, landed: Bool) -> some View {
        let missing = Set(combo.missing(completed))
        return HStack(spacing: 11) {
            Image(systemName: combo.icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(landed ? AppTheme.background : AppTheme.mutedText)
                .frame(width: 30, height: 30)
                .background(landed ? AppTheme.cyan : AppTheme.raised, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(combo.title).font(.system(size: 13, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach(combo.parts, id: \.self) { part in
                        let done = !missing.contains(part)
                        HStack(spacing: 3) {
                            Image(systemName: done ? "checkmark" : "circle").font(.system(size: 8, weight: .bold))
                            Text(part.title)
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(done ? AppTheme.cyan : AppTheme.mutedText)
                        .fixedSize()
                        .help(part.riteIds.compactMap { RiteCatalog.rite(id: $0)?.title }.sorted().joined(separator: "\n"))
                    }
                }
            }
            Spacer(minLength: 0)
            if landed {
                Button { onReplay(combo) } label: {
                    Image(systemName: "play.fill").font(.system(size: 10)).foregroundStyle(AppTheme.cyan).frame(width: 26, height: 26).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Play the effect again")
                .accessibilityLabel("Play \(combo.title) again")
            }
        }
        .frame(height: 47)
    }
}
