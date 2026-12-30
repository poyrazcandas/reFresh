import SwiftUI

struct RiteGroup: View {
    var title: String
    var slot: RiteSlot
    var completed: Set<String>
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    @EnvironmentObject private var store: TrackerStore
    /// Categories the user has opened, as "slot.category" separated by commas. All start folded.
    @AppStorage("openCategories") private var opened = ""

    var body: some View {
        let rites = RiteCatalog.rites(slot: slot)
        VStack(alignment: .leading, spacing: 1) {
            if slot == .weather {
                // Folded, a group still shows what is marked or planned.
                foldButton(.weather) {
                    Text(title).font(.display(13))
                    chevron(.weather)
                    Spacer()
                    status(rites)
                }
                rows(rites, .weather)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.display(13))
                    Spacer()
                    status(rites)
                }
                .padding(.horizontal, 8)
                ForEach(RiteCatalog.grouped(rites), id: \.category) { group in
                    foldButton(group.category) {
                        Text(group.category.title)
                        chevron(group.category)
                        Spacer()
                        let kept = group.rites.filter { completed.contains($0.id) }.count
                        Text(kept == 0 ? "\(group.rites.count)" : "\(kept) of \(group.rites.count)").monospacedDigit()
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.mutedText)
                    rows(group.rites, group.category)
                }
            }
        }
    }

    private func rows(_ rites: [Rite], _ category: RiteCategory) -> some View {
        let planned = Set(store.displayLog(for: store.selectedDateKey).activePlan?.riteIds ?? [])
        let visible = isFolded(category)
            ? rites.filter { !store.essentials.contains($0.id) && (completed.contains($0.id) || planned.contains($0.id)) }
            : rites
        return ForEach(visible) { rite in
            RiteRow(rite: rite, checked: completed.contains(rite.id), hovered: $hovered) { onToggle(rite) }
        }
    }

    private func key(_ category: RiteCategory) -> String { "\(slot.rawValue).\(category.rawValue)" }
    private func isFolded(_ category: RiteCategory) -> Bool { !opened.split(separator: ",").contains { $0 == key(category) } }

    private func chevron(_ category: RiteCategory) -> some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(AppTheme.mutedText)
            .rotationEffect(.degrees(isFolded(category) ? 0 : 90))
    }

    private func foldButton<Label: View>(_ category: RiteCategory, @ViewBuilder label: () -> Label) -> some View {
        Button {
            var keys = opened.split(separator: ",").map(String.init)
            if isFolded(category) { keys.append(key(category)) } else { keys.removeAll { $0 == key(category) } }
            opened = keys.joined(separator: ",")
        } label: {
            HStack(spacing: 6, content: label)
                .padding(.horizontal, 8)
                .frame(height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(category.title)
        .accessibilityValue(isFolded(category) ? "Folded" : "Open")
    }

    @ViewBuilder
    private func status(_ rites: [Rite]) -> some View {
        if slot == .weather {
            let marks = rites.filter { completed.contains($0.id) }.count
            Text(marks == 0 ? "Clear" : "\(marks) marked")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(marks == 0 ? AppTheme.mutedText : AppTheme.magenta)
        } else if let plan = store.displayLog(for: store.selectedDateKey).activePlan {
            let planned = plan.rites.filter { $0.slot == slot }
            let done = planned.filter { completed.contains($0.id) }.count
            Text(planned.isEmpty ? "None planned" : "\(done) of \(planned.count) planned")
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(!planned.isEmpty && done == planned.count ? AppTheme.cyan : AppTheme.mutedText)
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
    @EnvironmentObject private var store: TrackerStore
    @State private var showsDetail = false

    private var accent: Color { rite.negative ? AppTheme.magenta : AppTheme.cyan }
    private var inPlan: Bool { store.displayLog(for: store.selectedDateKey).activePlan?.riteIds.contains(rite.id) == true }

    // Two buttons side by side, so asking about a rite can never tick it.
    var body: some View {
        HStack(spacing: 0) {
            toggle
            info
        }
        .background(hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
    }

    private var toggle: some View {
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
                    .minimumScaleFactor(0.85)
                    .layoutPriority(1)
                Spacer(minLength: 4).layoutPriority(-1)
                if inPlan {
                    Circle().fill(AppTheme.cyan).frame(width: 5, height: 5).help("In the plan for this day")
                }
                if let top = rite.effects.strongest {
                    // A long name comes first; the stat's own name gives way.
                    ViewThatFits(in: .horizontal) {
                        Text("\(top.value.signed) \(top.stat.shortName)").fixedSize()
                        Text(top.value.signed).fixedSize()
                    }
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(hovered == rite.id ? AppTheme.text : AppTheme.mutedText)
                }
            }
            .padding(.leading, 8)
            .frame(height: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: checked)
        .accessibilityLabel(rite.title)
        .accessibilityValue(checked ? "Checked" : "Not checked")
        .accessibilityHint(rite.effects.nonZero.map { "\($0.stat.name) \($0.value)" }.joined(separator: ", "))
        .accessibilityAddTraits(.isToggle)
    }

    private var info: some View {
        Button { showsDetail = true } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 11))
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: 26, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(hovered == rite.id || showsDetail ? 1 : 0.35)
        .help("Why and how")
        .accessibilityLabel("About \(rite.title)")
        .popover(isPresented: $showsDetail, arrowEdge: .trailing) {
            RiteDetailPopover(rite: rite, dateKey: store.selectedDateKey) { _ in showsDetail = false; action() }
        }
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
