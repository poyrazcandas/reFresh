import SwiftUI

struct SanctumView: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var hovered: String?
    @State private var landed: Landed?
    @State private var surge: Surge?
    @State private var burst: ComboBurst?
    /// Set while a plan is being made or edited.
    @State private var draft: PlanDraft?
    @State private var focused: String?

    /// Watched as a pair, so opening another day does not look like landing its combos.
    private struct DayCombos: Equatable {
        var dateKey: String
        var combos: [Combo]
    }

    private struct Landed: Equatable {
        var id = UUID()
        var message: String
        var deltas: [Stat: Int]
        var holds = 1.8
    }

    private var log: DailyLog { store.displayLog(for: store.selectedDateKey) }
    private var isToday: Bool { store.selectedDateKey == store.todayKey }
    /// Only today is guided. Past days, rest days and "All rites" keep the full lists.
    private var guided: Bool { isToday && !store.showsAllRites && !log.rest }
    private var context: PlanMaker.Context { store.planContext(for: store.selectedDateKey) }
    private var draftBinding: Binding<PlanDraft> {
        Binding(get: { draft ?? PlanDraft(log: log, context: context) }, set: { draft = $0 })
    }

    var body: some View {
        let log = log
        let completed = Set(log.completedHabitIds)
        let stats = PlayerStats.compute(log: log)

        HStack(alignment: .top, spacing: 16) {
            if guided {
                if let plan = log.activePlan, draft == nil {
                    guidedDay(log, plan, stats)
                } else {
                    planner(log, completed, stats)
                }
            } else {
                leftColumn(completed)
                    .frame(width: 300)
                center {
                    figure(stats, deltas(log), caption(stats))
                    if isToday && store.session != nil { SessionCard(onFinish: finishSession) } else { CloseTheDayBar(log: log) }
                }
                rightColumn(completed)
                    .frame(width: 300)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .task(id: landed?.id) {
            guard let landed else { return }
            try? await Task.sleep(for: .seconds(landed.holds))
            if !Task.isCancelled { self.landed = nil }
        }
        .task(id: surge) {
            guard surge != nil else { return }
            try? await Task.sleep(for: .seconds(Surge.duration + 0.1))
            if !Task.isCancelled { surge = nil }
        }
        .task(id: burst) {
            guard burst != nil else { return }
            try? await Task.sleep(for: .seconds(ComboBurst.duration + 0.1))
            if !Task.isCancelled { burst = nil }
        }
        // Wherever the rite was ticked: a tile, the planner, the menu bar or a redo.
        .onChange(of: DayCombos(dateKey: store.selectedDateKey, combos: log.rest ? [] : Combo.active(completed))) { old, new in
            guard old.dateKey == new.dateKey else { burst = nil; return }
            guard let combo = new.combos.first(where: { !old.combos.contains($0) }) else {
                if old.combos != new.combos { burst = nil }
                return
            }
            let radiant = old.combos.count < Combo.radiantCount && new.combos.count >= Combo.radiantCount
            landed = Landed(message: radiant ? "\(combo.title). Three combos, you are radiant." : "\(combo.title). \(combo.line)", deltas: landed?.deltas ?? [:], holds: ComboBurst.duration)
            burst = ComboBurst(start: Date(), kind: combo.kind, radiant: radiant)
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
            draft = nil
            focused = nil
        }
        .onChange(of: store.showsAllRites) { _, _ in
            hovered = nil
            draft = nil
        }
        // Undoing or changing the plan elsewhere closes a draft made from the old one.
        .onChange(of: log.plan) { _, _ in draft = nil }
    }

    // MARK: Guided day

    private func center<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 14, content: content)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func figure(_ stats: PlayerStatsSnapshot, _ deltas: [Stat: Int], _ caption: String) -> some View {
        FigureView(stats: stats, deltas: deltas, surge: surge, caption: caption, completed: Set(log.completedHabitIds), burst: burst) { combo in
            burst = ComboBurst(start: Date(), kind: combo.kind, radiant: false)
        }
    }

    @ViewBuilder
    private func guidedDay(_ log: DailyLog, _ plan: DayPlan, _ stats: PlayerStatsSnapshot) -> some View {
        let step = DayGuide.step(log: log, phase: store.activePhase, hour: context.hour, essentials: store.essentials, pursuits: store.pursuitTasks(in: plan)) ?? .complete
        let current = currentRite(step)
        let currentPursuit: PursuitTask? = if case let .pursuit(task) = step, store.session == nil { task } else { nil }
        PlanPanel(log: log, plan: plan, current: currentPursuit?.id ?? current?.id, focused: $focused, hovered: $hovered, onToggle: toggle, onTogglePursuit: toggle) {
            hovered = nil
            draft = PlanDraft(log: log, context: context)
        }
        .frame(width: 300)
        center {
            figure(stats, deltas(log), caption(stats))
            NowCard(log: log, step: step, hovered: $hovered, onToggle: toggle, onTogglePursuit: toggle, onFinishSession: finishSession, onEditPlan: {
                draft = PlanDraft(log: log, context: context)
            }, onShow: { focused = $0.id })
        }
        VStack(spacing: 14) {
            ScrollView {
                if let task = store.pursuitTask(focused) ?? (focused == nil ? currentPursuit : nil) {
                    VStack(alignment: .leading, spacing: 12) {
                        if focused != nil, let title = currentPursuit?.title ?? current?.title, focused != currentPursuit?.id {
                            GuideButton(title: "Back to \(title)", symbol: "chevron.left", role: .quiet) { focused = nil }
                        }
                        PursuitTaskDetail(task: task, log: log, onToggle: toggle).id(task.id)
                    }
                    .padding(6)
                } else if let rite = focused.flatMap(RiteCatalog.rite) ?? current {
                    VStack(alignment: .leading, spacing: 12) {
                        if focused != nil, let title = currentPursuit?.title ?? current?.title, current?.id != focused {
                            GuideButton(title: "Back to \(title)", symbol: "chevron.left", role: .quiet) { focused = nil }
                        }
                        RiteDetailView(rite: rite, log: log, isToday: true, onToggle: toggle)
                    }
                    .padding(6)
                } else {
                    Text("Pick a rite from the plan to read about it.")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.mutedText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(6)
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: .infinity, alignment: .top)
            .glassPanel(padding: 10)
            CloseTheDayBar(log: log, stacked: true)
        }
        .frame(width: 300)
    }

    /// The running session wins over the suggestion.
    private func currentRite(_ step: DayGuide.Step) -> Rite? {
        if let session = store.session { return RiteCatalog.rite(id: session.riteId) }
        if case let .next(rite, _) = step { return rite }
        // Between blocks, preview what comes next.
        guard case .waiting = step, let plan = log.activePlan else { return nil }
        return plan.rites.first { !log.completedHabitIds.contains($0.id) && !plan.setAsideIds.contains($0.id) }
    }

    @ViewBuilder
    private func planner(_ log: DailyLog, _ completed: Set<String>, _ stats: PlayerStatsSnapshot) -> some View {
        let current = draftBinding.wrappedValue
        PlannerQuestions(draft: draftBinding, context: context, hovered: $hovered).frame(width: 300)
        center {
            figure(stats, hovered == nil ? projection(current.plan, log, stats) : deltas(log),
                   hovered.flatMap(RiteCatalog.rite).map { comboHint($0) ?? $0.detail } ?? "What keeping this plan would change today")
            if store.session != nil { SessionCard(onFinish: finishSession) }
            PlannerSummary(draft: current, context: context) {
                hovered = nil
                focused = nil
                store.setPlan(current.plan)
                draft = nil
            } onCancel: {
                if current.isEdit { draft = nil } else { store.showsAllRites = true }
            }
        }
        PlannerPreview(draft: draftBinding, context: context, hovered: $hovered).frame(width: 300)
    }

    private func projection(_ plan: DayPlan, _ log: DailyLog, _ stats: PlayerStatsSnapshot) -> [Stat: Int] {
        var next = log
        next.completedHabitIds = Array(Set(log.completedHabitIds).union(plan.riteIds))
        let after = PlayerStats.compute(log: next)
        return Dictionary(uniqueKeysWithValues: Stat.allCases.compactMap { stat in
            after[stat] == stats[stat] ? nil : (stat, after[stat] - stats[stat])
        })
    }

    private func finishSession() {
        guard let session = store.session, let rite = RiteCatalog.rite(id: session.riteId) else { return }
        store.endSession()
        // Already ticked in a list, or begun before 05:00: record it without the show.
        if store.log(for: session.dateKey).completedHabitIds.contains(rite.id) { return }
        if session.dateKey == store.selectedDateKey { toggle(rite) } else { store.toggleHabit(rite.id, dateKey: session.dateKey) }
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
                    VStack(alignment: .leading, spacing: 8) {
                        TierHeader(title: "Daily basics", count: "\(store.basics.filter { completed.contains($0.id) }.count) of \(store.basics.count)") { BasicsMenu() }
                        BasicsGrid(rites: store.basics, completed: completed, hovered: $hovered, onToggle: toggle)
                    }
                    PursuitStepList(log: log, onToggle: toggle)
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
        // A running session keeps the part of the body it works on lit.
        guard let id = hovered ?? (isToday ? store.session?.riteId : nil) else { return [:] }
        return PlayerStats.preview(toggling: id, in: log)
    }

    private func caption(_ stats: PlayerStatsSnapshot) -> String {
        if let landed { return landed.message }
        if let hovered, let rite = RiteCatalog.rite(id: hovered) { return comboHint(rite) ?? rite.detail }
        if stats.rest { return stats.readinessHint }
        if let task = store.pursuitTask(hovered) { return "For \(task.pursuit.name). \(store.weekLine(task.step))" }
        return "\(stats.readinessHint), \(stats.countedRites) of \(stats.targetRites) \(stats.planned ? "planned" : "rites")"
    }

    private func comboHint(_ rite: Rite) -> String? {
        Combo.finished(by: rite.id, Set(log.completedHabitIds)).map { "Finishes the \($0.title) combo" }
    }

    private var fullDayMessage: String {
        log.activePlan == nil ? "Full day. All \(DailyProgress.target(log)) rites kept." : "Full day. Everything you planned is done."
    }

    private func toggle(_ task: PursuitTask) {
        if let rite = task.step.rite, !log.goalStepIds.contains(task.id) { toggle(rite); return }
        let before = log
        let completing = !task.step.isDone(in: before)
        store.togglePursuitStep(task.step)
        hovered = nil
        if focused == task.id { focused = nil }
        let finishesDay = completing && !DailyProgress.isFullDay(before) && DailyProgress.isFullDay(log)
        landed = Landed(message: finishesDay ? fullDayMessage : "\(task.title), \(completing ? "done" : "undone"). \(store.weekLine(task.step))", deltas: [:])
        surge = finishesDay ? Surge(start: Date(), stats: Set(Stat.allCases), negative: false) : nil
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
        if focused == rite.id { focused = nil }
        let served = completing ? store.activeTask(forRite: rite.id) : nil
        landed = Landed(message: message + (served.map { ". \($0.pursuit.name), \(store.weekLine($0.step))" } ?? ""), deltas: change)
        guard completing, !before.rest else { surge = nil; return }
        let finishesDay = !DailyProgress.isFullDay(before) && DailyProgress.isFullDay(log)
        if finishesDay {
            // The one rite that completes the day lights the whole body.
            landed?.message = fullDayMessage
        }
        surge = Surge(
            start: Date(),
            stats: finishesDay ? Set(Stat.allCases) : Set(change.keys),
            negative: rite.negative
        )
    }
}

struct PhaseSwitcher: View {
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
    var stacked = false

    var body: some View {
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(spacing: 20))
        layout {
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
            .frame(width: stacked ? nil : 210)
        }
        .glassPanel()
    }

    private func field(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text, prompt: Text(prompt).foregroundStyle(AppTheme.mutedText))
            .textFieldStyle(.plain)
            .font(.system(size: 13))
    }
}
