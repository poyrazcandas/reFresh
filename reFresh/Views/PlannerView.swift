import SwiftUI

/// A plan being made. Answers rebuild the suggestion; what the user moved by hand stays put.
struct PlanDraft: Equatable {
    enum Level: Equatable { case priority, bonus, out }

    private(set) var plan: DayPlan
    private var moved: [String: Level] = [:]
    private var movedSteps: [String: Bool] = [:]
    let isEdit: Bool

    init(log: DailyLog, context: PlanMaker.Context) {
        if let existing = log.activePlan {
            plan = existing
            isEdit = true
        } else {
            plan = DayPlan(sleep: .middle, energy: .middle, aims: [.fog], riteIds: [])
            isEdit = false
            rebuild(context)
        }
    }

    mutating func answer(sleep: DayLevel? = nil, energy: DayLevel? = nil, togglingAim aim: Stat? = nil, fullness: DayLevel? = nil, toggling category: RiteCategory? = nil, context: PlanMaker.Context) {
        if let sleep { plan.sleep = sleep }
        if let energy { plan.energy = energy }
        if let aim {
            // Kept in the order shown, so the same answers always give the same plan.
            plan.aims = DayPlan.aimChoices.map(\.stat).filter { ($0 == aim) != plan.aims.contains($0) }
        }
        if let fullness { plan.fullness = fullness }
        if let category {
            if plan.include.contains(category) { plan.include.removeAll { $0 == category } } else { plan.include.append(category) }
        }
        rebuild(context)
    }

    mutating func move(_ id: String, to level: Level) {
        moved[id] = level
        place(id, level)
    }

    mutating func setPursuitStep(_ id: String, _ isIn: Bool) {
        movedSteps[id] = isIn
        placeStep(id, isIn)
    }

    private mutating func placeStep(_ id: String, _ isIn: Bool) {
        plan.goalStepIds.removeAll { $0 == id }
        if isIn { plan.goalStepIds.append(id) } else { plan.setAsideIds.removeAll { $0 == id } }
    }

    /// Something ticked while planning joins the day; unticked, it leaves again if its time has passed.
    mutating func setDone(_ rite: Rite, _ done: Bool, context: PlanMaker.Context) {
        if done || PlanMaker.isOpen(rite, context) { place(rite.id, .priority) } else { place(rite.id, .out) }
    }

    private mutating func place(_ id: String, _ level: Level) {
        plan.riteIds.removeAll { $0 == id }
        plan.bonusIds.removeAll { $0 == id }
        switch level {
        case .priority: plan.riteIds.append(id)
        case .bonus: plan.bonusIds.append(id)
        case .out: plan.setAsideIds.removeAll { $0 == id }
        }
    }

    private mutating func rebuild(_ context: PlanMaker.Context) {
        let suggestion = PlanMaker.suggest(plan, context: context)
        plan.riteIds = suggestion.rites
        plan.bonusIds = suggestion.bonus
        for (id, level) in moved { place(id, level) }
        plan.goalStepIds = suggestion.pursuitSteps
        for (id, isIn) in movedSteps { placeStep(id, isIn) }
        plan.setAsideIds = plan.setAsideIds.filter { plan.riteIds.contains($0) || plan.goalStepIds.contains($0) }
    }
}

struct PlannerQuestions: View {
    @EnvironmentObject private var store: TrackerStore
    @Binding var draft: PlanDraft
    var context: PlanMaker.Context
    @Binding var hovered: String?
    @AppStorage("showsPlanOptions") private var showsOptions = false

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
                    let past = store.basics.filter { $0.slot != .night || context.phase == .night }
                    if !past.isEmpty {
                        question("Which basics are already done?") {
                            BasicsGrid(rites: past, completed: context.completed, hovered: $hovered) { rite in
                                let done = !context.completed.contains(rite.id)
                                var next = draft
                                store.toggleHabit(rite.id)
                                next.setDone(rite, done, context: context)
                                draft = next
                            }
                        }
                    }
                    question("How did you sleep?") {
                        levels(["Badly", "Okay", "Well"], draft.plan.sleep) { draft.answer(sleep: $0, context: context) }
                    }
                    question("How much energy do you have?") {
                        levels(["Low", "Steady", "High"], draft.plan.energy) { draft.answer(energy: $0, context: context) }
                    }
                    question("What is today for? Pick any that fit.") {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
                            ForEach(DayPlan.aimChoices, id: \.stat) { aim in
                                choice(aim.title, selected: draft.plan.aims.contains(aim.stat)) { draft.answer(togglingAim: aim.stat, context: context) }
                            }
                        }
                    }
                    options
                }
                .padding(6)
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            RecentDaysStrip()
        }
        .glassPanel(padding: 10)
    }

    @ViewBuilder
    private var options: some View {
        Button { showsOptions.toggle() } label: {
            HStack(spacing: 6) {
                Text("More options")
                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).rotationEffect(.degrees(showsOptions ? 90 : 0))
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(AppTheme.mutedText)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(showsOptions ? "Open" : "Folded")
        if showsOptions {
            question("How full should it be?") {
                levels(["Light", "Normal", "Full"], draft.plan.fullness) { draft.answer(fullness: $0, context: context) }
            }
            question("Anything it should include?") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                    ForEach(RiteCategory.requestable) { category in
                        choice(category.shortTitle, selected: draft.plan.include.contains(category)) {
                            draft.answer(toggling: category, context: context)
                        }
                    }
                }
            }
        }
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
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(selected ? AppTheme.cyan : AppTheme.raised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PlannerPreview: View {
    @EnvironmentObject private var store: TrackerStore
    @Binding var draft: PlanDraft
    var context: PlanMaker.Context
    @Binding var hovered: String?

    var body: some View {
        let basics = draft.plan.rites.filter { context.essentials.contains($0.id) }
        let pursuits = store.pursuitTasks(forDay: draft.plan)
        let pursuitRites = Set(pursuits.compactMap(\.step.riteId))
        let priorities = draft.plan.rites.filter { !context.essentials.contains($0.id) && !pursuitRites.contains($0.id) }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 4) {
                    TierHeader(title: "Daily basics", count: "\(basics.count)") { BasicsMenu() }
                    Text(basics.isEmpty ? "None left for today." : basics.map(\.shortTitle).joined(separator: ", "))
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.mutedText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 8)
                }
                if !PursuitGuide.tasks(store.pursuits).isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        TierHeader(title: "Your pursuits", count: "\(pursuits.count)") { addPursuitMenu(pursuits) }
                        if pursuits.isEmpty {
                            Text("Nothing due today.").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).padding(.horizontal, 8)
                        }
                        ForEach(pursuits) { pursuitRow($0) }
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    TierHeader(title: "Priorities", count: "\(priorities.count)") { addMenu(.priority) }
                    ForEach(priorities) { row($0, .priority) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    TierHeader(title: "If you have time", count: "\(draft.plan.bonusRites.count)") { addMenu(.bonus) }
                    ForEach(draft.plan.bonusRites) { row($0, .bonus) }
                }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: .infinity, alignment: .top)
        .glassPanel(padding: 10)
    }

    private func place(_ task: PursuitTask, _ isIn: Bool) {
        if let rite = task.step.rite { draft.move(rite.id, to: isIn ? .priority : .out) } else { draft.setPursuitStep(task.id, isIn) }
    }

    @ViewBuilder
    private func addPursuitMenu(_ taken: [PursuitTask]) -> some View {
        let open = PursuitGuide.tasks(store.pursuits).filter { task in
            !taken.contains { $0.id == task.id } && !(task.step.riteId.map(draft.plan.riteIds.contains) ?? false)
        }
        if !open.isEmpty {
            Menu("Add") {
                ForEach(store.activePursuits.filter { pursuit in open.contains { $0.pursuit.id == pursuit.id } }) { pursuit in
                    Section(pursuit.name) {
                        ForEach(open.filter { $0.pursuit.id == pursuit.id }) { task in Button(task.title) { place(task, true) } }
                    }
                }
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(AppTheme.cyan)
            .accessibilityLabel("Add a pursuit step")
        }
    }

    private func pursuitRow(_ task: PursuitTask) -> some View {
        let done = task.step.isDone(in: store.log(for: store.selectedDateKey))
        return HStack(spacing: 9) {
            Image(systemName: done ? "checkmark" : (task.step.rite?.icon ?? "flag.fill"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.cyan)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(task.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.85)
                Text("\(task.pursuit.name), \(store.weekLine(task.step))").font(.system(size: 11)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
            }
            Spacer(minLength: 4)
            icon("xmark", "Leave out \(task.title)") { place(task, false) }
        }
        .padding(.leading, 8)
        .padding(.trailing, 2)
        .frame(height: 42)
    }

    private func addMenu(_ level: PlanDraft.Level) -> some View {
        let taken = Set(draft.plan.riteIds).union(draft.plan.bonusIds)
        return Menu("Add") {
            ForEach(DailyProgress.blocks, id: \.self) { slot in
                let open = RiteCatalog.rites(slot: slot).filter { !taken.contains($0.id) && PlanMaker.isOpen($0, context) }
                if !open.isEmpty {
                    Section(slot.title) {
                        ForEach(RiteCatalog.grouped(open), id: \.category) { group in
                            Menu(group.category.title) {
                                ForEach(group.rites) { rite in Button(rite.title) { draft.move(rite.id, to: level) } }
                            }
                        }
                    }
                }
            }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(AppTheme.cyan)
        .accessibilityLabel(level == .priority ? "Add a priority" : "Add something optional")
    }

    private func row(_ rite: Rite, _ level: PlanDraft.Level) -> some View {
        let done = context.completed.contains(rite.id)
        let main = level == .priority
        return HStack(spacing: 9) {
            Image(systemName: done ? "checkmark" : rite.icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(main ? AppTheme.cyan : AppTheme.mutedText)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(rite.title)
                    .font(.system(size: main ? 14 : 13, weight: main ? .semibold : .regular))
                    .foregroundStyle(main ? AppTheme.text : AppTheme.mutedText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if main { Text(rite.category.title).font(.system(size: 11)).foregroundStyle(AppTheme.mutedText) }
            }
            Spacer(minLength: 4)
            icon(main ? "arrow.down" : "arrow.up", main ? "Only if there is time" : "Make it a priority") {
                draft.move(rite.id, to: main ? .bonus : .priority)
            }
            icon("xmark", "Leave out \(rite.title)") { draft.move(rite.id, to: .out) }
        }
        .padding(.leading, 8)
        .padding(.trailing, 2)
        .frame(height: main ? 42 : 30)
        .background(hovered == rite.id ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil }
        }
    }

    private func icon(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button { hovered = nil; action() } label: {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(AppTheme.mutedText)
                .frame(width: 22, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

struct PlannerSummary: View {
    @EnvironmentObject private var store: TrackerStore
    var draft: PlanDraft
    var context: PlanMaker.Context
    var onStart: () -> Void
    var onCancel: () -> Void

    var body: some View {
        let rites = draft.plan.rites
        let basics = rites.filter { context.essentials.contains($0.id) }.count
        let pursuits = store.pursuitTasks(forDay: draft.plan)
        let priorities = rites.count - basics - Set(pursuits.compactMap(\.step.riteId)).count
        let ready = draft.plan.size >= DayPlan.minimumRites
        let parts = ["\(basics) basic\(basics == 1 ? "" : "s")"]
            + (pursuits.isEmpty ? [] : ["\(pursuits.count) for your pursuits"])
            + ["\(priorities) \(priorities == 1 ? "priority" : "priorities")"]
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(parts.formatted(.list(type: .and)))
                    .font(.display(18))
                Text(note(ready))
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.mutedText)
                    .lineLimit(2, reservesSpace: true)
            }
            HStack(spacing: 8) {
                GuideButton(title: draft.isEdit ? "Save plan" : "Start this plan", symbol: draft.isEdit ? "checkmark" : "play.fill", role: .primary, action: onStart)
                    .disabled(!ready)
                    .opacity(ready ? 1 : 0.4)
                Spacer()
                GuideButton(title: draft.isEdit ? "Cancel" : "Skip, show all rites", role: .quiet, action: onCancel)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .glassPanel(padding: 16)
    }

    private func note(_ ready: Bool) -> String {
        if !ready { return "Add at least one priority to start." }
        if draft.plan.gentle { return "A light day, with the easy version of each rite. That is all it takes for 100%." }
        return "That is all it takes for 100%. Everything else is a bonus."
    }
}
