import SwiftUI

/// A plan being made. Answers rebuild the suggestion; rites picked by hand stay put.
struct PlanDraft: Equatable {
    private(set) var plan: DayPlan
    private var added: Set<String> = []
    private var removed: Set<String> = []
    let isEdit: Bool

    init(log: DailyLog, context: PlanMaker.Context) {
        if let existing = log.activePlan {
            plan = existing
            isEdit = true
        } else {
            plan = DayPlan(sleep: .middle, energy: .middle, aim: .fog, riteIds: [])
            isEdit = false
            rebuild(context)
        }
    }

    mutating func answer(sleep: DayLevel? = nil, energy: DayLevel? = nil, aim: Stat? = nil, fullness: DayLevel? = nil, toggling category: RiteCategory? = nil, context: PlanMaker.Context) {
        if let sleep { plan.sleep = sleep }
        if let energy { plan.energy = energy }
        if let aim { plan.aim = aim }
        if let fullness { plan.fullness = fullness }
        if let category {
            if plan.include.contains(category) { plan.include.removeAll { $0 == category } } else { plan.include.append(category) }
        }
        rebuild(context)
    }

    mutating func add(_ id: String) {
        added.insert(id); removed.remove(id)
        plan.riteIds.append(id)
    }

    mutating func remove(_ id: String) {
        removed.insert(id); added.remove(id)
        plan.riteIds.removeAll { $0 == id }
        plan.setAsideIds.removeAll { $0 == id }
    }

    private mutating func rebuild(_ context: PlanMaker.Context) {
        let ids = Set(PlanMaker.suggest(plan, context: context))
            .union(added).subtracting(removed)
        plan.riteIds = RiteCatalog.rites.map(\.id).filter(ids.contains)
        plan.setAsideIds = plan.setAsideIds.filter(ids.contains)
    }
}

struct PlannerQuestions: View {
    @EnvironmentObject private var store: TrackerStore
    @Binding var draft: PlanDraft
    var context: PlanMaker.Context

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(title).font(.display(18))
                    let note = store.previousDayPlan(for: store.selectedDateKey)
                    if !note.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("From the night before").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                            Text(note).font(.system(size: 14, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    question("How did you sleep?") {
                        levels(["Badly", "Okay", "Well"], draft.plan.sleep) { draft.answer(sleep: $0, context: context) }
                    }
                    question("How much energy do you have?") {
                        levels(["Low", "Steady", "High"], draft.plan.energy) { draft.answer(energy: $0, context: context) }
                    }
                    question("How full should it be?") {
                        levels(["Light", "Normal", "Full"], draft.plan.fullness) { draft.answer(fullness: $0, context: context) }
                    }
                    question("What is today for?") {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
                            ForEach(DayPlan.aims, id: \.stat) { aim in
                                choice(aim.title, selected: draft.plan.aim == aim.stat) { draft.answer(aim: aim.stat, context: context) }
                            }
                        }
                    }
                    question("Anything it should include?") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                            ForEach(RiteCategory.requestable, id: \.category) { item in
                                choice(item.title, selected: draft.plan.include.contains(item.category)) {
                                    draft.answer(toggling: item.category, context: context)
                                }
                            }
                        }
                    }
                }
                .padding(6)
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            RecentDaysStrip()
        }
        .glassPanel(padding: 10)
    }

    private var title: String {
        if draft.isEdit { return "Edit today's plan" }
        switch context.phase {
        case .morning: return "Plan your day"
        case .day: return "Plan the rest of today"
        case .night: return "Plan your evening"
        }
    }

    private func question<Content: View>(_ text: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.system(size: 13, weight: .medium))
            content()
        }
    }

    private func levels(_ titles: [String], _ value: DayLevel, pick: @escaping (DayLevel) -> Void) -> some View {
        HStack(spacing: 6) {
            ForEach(DayLevel.allCases) { level in
                choice(titles[level.rawValue], selected: value == level) { pick(level) }
            }
        }
    }

    private func choice(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? AppTheme.background : AppTheme.text)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(selected ? AppTheme.cyan : AppTheme.raised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PlannerPreview: View {
    @Binding var draft: PlanDraft
    var context: PlanMaker.Context
    var completed: Set<String>
    @Binding var hovered: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(draft.isEdit ? "In your plan" : "Suggested plan").font(.display(14)).padding(.horizontal, 8)
                // A block that is over only matters for what was already done in it.
                ForEach(DailyProgress.blocks.filter { slot in !isOver(slot) || draft.plan.rites.contains { $0.slot == slot } }, id: \.self) { block($0) }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: .infinity, alignment: .top)
        .glassPanel(padding: 10)
    }

    private func block(_ slot: RiteSlot) -> some View {
        let rites = draft.plan.rites.filter { $0.slot == slot }
        let rest = RiteCatalog.rites(slot: slot).filter { !draft.plan.riteIds.contains($0.id) }
        return VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(slot.title)
                Spacer()
                Menu("Add") {
                    ForEach(RiteCatalog.grouped(rest), id: \.category) { group in
                        Menu(group.category.title) {
                            ForEach(group.rites) { rite in Button(rite.title) { draft.add(rite.id) } }
                        }
                    }
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .foregroundStyle(AppTheme.cyan)
                .disabled(rest.isEmpty)
                .accessibilityLabel("Add a \(slot.title.lowercased()) rite")
            }
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 8)
            if rites.isEmpty {
                Text("Nothing planned").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).padding(.horizontal, 8).frame(height: 32)
            }
            ForEach(RiteCatalog.grouped(rites), id: \.category) { group in
                CategoryCaption(category: group.category)
                ForEach(group.rites) { row($0) }
            }
            if !isOver(slot) {
                let ideas = PlanMaker.ideas(slot, plan: draft.plan, context: context)
                if !ideas.isEmpty {
                    Text("More ideas")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .padding(.horizontal, 8)
                        .padding(.top, 9)
                        .padding(.bottom, 2)
                    ForEach(ideas) { idea($0) }
                }
            }
        }
    }

    private func isOver(_ slot: RiteSlot) -> Bool {
        switch slot {
        case .morning: return context.phase != .morning
        case .day: return context.phase == .night && !PlanMaker.isEvening(context.hour)
        case .night, .weather: return false
        }
    }

    private func idea(_ rite: Rite) -> some View {
        Button { hovered = nil; draft.add(rite.id) } label: {
            HStack(spacing: 9) {
                Image(systemName: "plus").font(.system(size: 10, weight: .bold)).foregroundStyle(AppTheme.cyan).frame(width: 20)
                Text(rite.title).font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.leading, 8)
            .frame(height: 30)
            .background(hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
        .accessibilityLabel("Add \(rite.title)")
    }

    private func row(_ rite: Rite) -> some View {
        HStack(spacing: 9) {
            Image(systemName: completed.contains(rite.id) ? "checkmark" : rite.icon)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.cyan)
                .frame(width: 20)
            Text(rite.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
            Spacer(minLength: 4)
            if completed.contains(rite.id) {
                Text("Done").font(.system(size: 11)).foregroundStyle(AppTheme.mutedText)
            }
            Button { hovered = nil; draft.remove(rite.id) } label: {
                Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(AppTheme.mutedText).frame(width: 22, height: 22).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Leave it out")
            .accessibilityLabel("Remove \(rite.title)")
        }
        .padding(.leading, 8)
        .padding(.trailing, 2)
        .frame(height: 32)
        .background(hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
    }
}

struct PlannerSummary: View {
    var draft: PlanDraft
    var completed: Set<String>
    var onStart: () -> Void
    var onCancel: () -> Void

    var body: some View {
        let rites = draft.plan.rites
        let open = rites.filter { !completed.contains($0.id) }
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(rites.count) rite\(rites.count == 1 ? "" : "s"), " + (open.isEmpty ? "all done" : (open.count == rites.count ? "ready to go" : "\(open.count) to go"))).font(.display(18))
                Text(note(rites.count))
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.mutedText)
                    .lineLimit(2, reservesSpace: true)
            }
            HStack(spacing: 8) {
                GuideButton(title: draft.isEdit ? "Save plan" : "Start this plan", symbol: draft.isEdit ? "checkmark" : "play.fill", role: .primary, action: onStart)
                    .disabled(rites.count < DayPlan.minimumRites)
                    .opacity(rites.count < DayPlan.minimumRites ? 0.4 : 1)
                Spacer()
                GuideButton(title: draft.isEdit ? "Cancel" : "Skip, show all rites", role: .quiet, action: onCancel)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .glassPanel(padding: 16)
    }

    private func note(_ count: Int) -> String {
        if count < DayPlan.minimumRites { return "Keep at least \(DayPlan.minimumRites) rites in the plan." }
        if draft.plan.gentle { return "A light day, with the easy version of each rite. Keep all \(count) and it is a full day." }
        return "Keep all \(count) and it is a full day. You can change the plan at any time."
    }
}
