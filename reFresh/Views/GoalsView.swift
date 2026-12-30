import Charts
import SwiftUI

/// Where goals are written and tracked. The day only ever sees one or two of their steps.
struct GoalsView: View {
    @EnvironmentObject private var store: TrackerStore

    private var shown: Goal? { store.goal(store.openGoalId) ?? store.activeGoals.first ?? store.goals.first }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            if let goal = shown {
                sidebar(goal.id).frame(width: 280)
                GoalPage(goal: goal).id(goal.id)
            } else {
                welcome
            }
        }
        .frame(maxWidth: 1240, maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                Text("What are you working toward?").font(.display(22))
                Text("Write a goal down, split it into milestones, and give it a few steps a week. Your daily plan then offers up to two of them a day.")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.mutedText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }
            HStack(spacing: 8) {
                GuideButton(title: "New goal", symbol: "plus", role: .primary, action: addBlank)
                ForEach(GoalExample.allCases) { example in
                    GuideButton(title: example.title, symbol: example.symbol) { add(example.goal(on: store.todayKey)) }
                        .help("Start from an example you can change")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func sidebar(_ selected: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    group("Active", store.activeGoals, selected, count: "\(store.activeGoals.count) of \(Goal.activeLimit)")
                    group("Later", store.goals.filter { $0.status == .later }, selected)
                    group("Reached", store.goals.filter { $0.status == .reached }, selected)
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            Divider().overlay(AppTheme.hairline)
            HStack {
                GuideButton(title: "New goal", symbol: "plus", action: addBlank)
                Spacer()
                Menu {
                    ForEach(GoalExample.allCases) { example in
                        Button(example.title) { add(example.goal(on: store.todayKey)) }
                    }
                } label: {
                    GuideButtonLabel(title: "Examples", role: .quiet)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .glassPanel(padding: 10)
    }

    /// Nearest goals first.
    @ViewBuilder
    private func group(_ title: String, _ goals: [Goal], _ selected: String, count: String? = nil) -> some View {
        if !goals.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                TierHeader(title: title, count: count ?? "\(goals.count)") {}
                ForEach(GoalRange.allCases) { range in
                    ForEach(goals.filter { $0.range == range }) { goal in row(goal, selected: goal.id == selected) }
                }
            }
        }
    }

    private func row(_ goal: Goal, selected: Bool) -> some View {
        Button { store.openGoalId = goal.id } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(goal.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                HStack {
                    Text(goal.range.title)
                    Spacer()
                    if !goal.milestones.isEmpty { Text("\(goal.reachedMilestones) of \(goal.milestones.count)").monospacedDigit() }
                }
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.mutedText)
                if !goal.milestones.isEmpty { MilestoneBar(goal: goal) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func addBlank() { add(Goal(title: "", createdOn: store.todayKey)) }
    private func add(_ goal: Goal) { store.openGoalId = store.addGoal(goal) }
}

private struct MilestoneBar: View {
    var goal: Goal

    var body: some View {
        HStack(spacing: 3) {
            ForEach(goal.milestones) { milestone in
                Capsule().fill(milestone.reachedOn == nil ? AppTheme.raised : AppTheme.cyan).frame(height: 4)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct GoalPage: View {
    @EnvironmentObject private var store: TrackerStore
    var goal: Goal
    @State private var confirmsDelete = false
    @FocusState private var titleFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 16) {
                        GoalSteps(goal: goal)
                        GoalMilestones(goal: goal)
                    }
                    VStack(spacing: 16) {
                        GoalProgress(goal: goal)
                        GoalNotes(goal: goal)
                    }
                }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { if goal.title.isEmpty { titleFocused = true } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                TextField("Goal", text: text(\.title), prompt: Text("Name the goal").foregroundStyle(AppTheme.mutedText))
                    .textFieldStyle(.plain)
                    .font(.display(22))
                    .focused($titleFocused)
                statusActions
            }
            TextField("Why it matters", text: text(\.why), prompt: Text("Why does it matter to you?").foregroundStyle(AppTheme.mutedText), axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .lineLimit(1...8)
            HStack(spacing: 6) {
                ForEach(GoalRange.allCases) { range in
                    let selected = goal.range == range
                    Button { store.editGoal(goal.id, \.range, to: range, undo: "Goal Range") } label: {
                        Text(range.title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(selected ? AppTheme.background : AppTheme.text)
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .background(selected ? AppTheme.cyan : AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help(range.span)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
                Spacer()
                dueDate
            }
        }
        .glassPanel(padding: 16)
    }

    private var statusActions: some View {
        let full = store.activeGoals.count >= Goal.activeLimit
        return HStack(spacing: 4) {
            switch goal.status {
            case .active:
                GuideButton(title: "Reached it", symbol: "flag.checkered") { store.setGoalStatus(goal.id, .reached) }
                GuideButton(title: "Move to Later", role: .quiet) { store.setGoalStatus(goal.id, .later) }
            case .later, .reached:
                GuideButton(title: goal.status == .later ? "Make active" : "Reopen", symbol: "play.fill") { store.setGoalStatus(goal.id, .active) }
                    .disabled(full)
                    .opacity(full ? 0.4 : 1)
                    .help(full ? "Three goals are active. Move one to Later first." : "Offer its steps to your day")
            }
            Button { confirmsDelete = true } label: {
                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).frame(width: 28, height: 28).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Delete this goal")
            .accessibilityLabel("Delete this goal")
            .confirmationDialog("Delete “\(goal.name)”?", isPresented: $confirmsDelete) {
                Button("Delete goal", role: .destructive) { store.deleteGoal(goal.id) }
            } message: {
                Text("Its notes, milestones and progress go with it. ⌘Z brings it back until you quit.")
            }
        }
    }

    @ViewBuilder
    private var dueDate: some View {
        if let due = goal.dueDate {
            HStack(spacing: 6) {
                Text(countdown(due)).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                DatePicker("Target date", selection: Binding(
                    get: { DateKeys.parseDateKey(due) },
                    set: { store.editGoal(goal.id, \.dueDate, to: DateKeys.formatDateKey($0), undo: "Target Date") }
                ), displayedComponents: .date)
                .labelsHidden()
                GoalRemoveButton(label: "Remove the target date") { store.editGoal(goal.id, \.dueDate, to: nil, undo: "Target Date") }
            }
        } else {
            GuideButton(title: "Set a target date", symbol: "calendar", role: .quiet) {
                let days = [GoalRange.short: 30, .medium: 120, .long: 365][goal.range] ?? 120
                store.editGoal(goal.id, \.dueDate, to: DateKeys.addDays(store.todayKey, days), undo: "Target Date")
            }
        }
    }

    private func countdown(_ due: String) -> String {
        let days = DateKeys.daysBetween(store.todayKey, due)
        if days < 0 { return "Target date passed" }
        if days == 0 { return "Today" }
        return days < 60 ? "\(days) day\(days == 1 ? "" : "s") left" : "\(days / 30) months left"
    }

    private func text(_ part: WritableKeyPath<Goal, String>) -> Binding<String> {
        Binding(get: { goal[keyPath: part] }, set: { store.editGoal(goal.id, part, to: $0) })
    }
}

// MARK: Weekly steps

private struct GoalSteps: View {
    @EnvironmentObject private var store: TrackerStore
    var goal: Goal
    @State private var opened: String?

    var body: some View {
        GoalSection(title: "This week", detail: goal.steps.isEmpty ? "Add a few small steps. Your daily plan offers them until the week's target is met." : nil) {
            ForEach(goal.steps) { step in
                VStack(alignment: .leading, spacing: 8) {
                    summary(step)
                    if opened == step.id { options(step).padding(.leading, 30) }
                }
                .padding(.vertical, 4)
            }
            GoalAddField(prompt: "Add a step, like “Jump training”") { title in
                store.editGoal(goal.id, \.steps, to: goal.steps + [GoalStep(title: title)], undo: "New Step")
            }
        }
    }

    private func summary(_ step: GoalStep) -> some View {
        let task = GoalTask(goal: goal, step: step)
        let done = step.isDone(in: store.logs[store.todayKey])
        let count = store.weekCount(step)
        return HStack(spacing: 10) {
            GoalCheck(done: done, label: "\(task.title) today") { store.toggleGoalStep(step, dateKey: store.todayKey) }
                .help(done ? "Done today" : "Mark done today")
            Button { opened = opened == step.id ? nil : step.id } label: {
                HStack(spacing: 10) {
                    Text(task.title).font(.system(size: 14, weight: .medium)).lineLimit(2).multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    WeekDots(step: step)
                    Text("\(count) of \(step.perWeek)")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(count >= step.perWeek ? AppTheme.cyan : AppTheme.mutedText)
                        .frame(width: 40, alignment: .trailing)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(opened == step.id ? 90 : 0))
                }
                .frame(minHeight: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(task.title), \(count) of \(step.perWeek) this week")
            .accessibilityHint("Shows its options")
        }
    }

    private func options(_ step: GoalStep) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Step", text: Binding(get: { step.title }, set: { title in change(step, undo: nil) { $0.title = title } }))
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Stepper(value: Binding(get: { step.perWeek }, set: { value in change(step, undo: "Weekly Target") { $0.perWeek = value } }), in: 1...7) {
                Text(step.perWeek == 1 ? "Once a week" : "\(step.perWeek) times a week").font(.system(size: 13)).monospacedDigit()
            }
            Toggle("Hard on the body, rest the day after", isOn: Binding(get: { step.needsRest }, set: { value in change(step, undo: "Rest After") { $0.needsRest = value } }))
                .toggleStyle(.checkbox)
                .font(.system(size: 13))
            HStack(spacing: 6) {
                Text("Same as").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
                riteMenu(step)
            }
            .help("Pick a rite if this step already is one. Ticking the rite then counts here too.")
            HStack(spacing: 8) {
                if store.isInTodaysPlan(step) {
                    Text("In today's plan").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
                } else if goal.status == .active, store.log(for: store.todayKey).activePlan != nil {
                    GuideButton(title: "Add to today", symbol: "plus") { store.addToToday(step) }
                }
                Spacer()
                GuideButton(title: "Remove step", role: .quiet) {
                    store.editGoal(goal.id, \.steps, to: goal.steps.filter { $0.id != step.id }, undo: "Remove Step")
                }
            }
        }
    }

    private func riteMenu(_ step: GoalStep) -> some View {
        Menu {
            Button("No rite") { change(step, undo: "Linked Rite") { $0.riteId = nil } }
            Divider()
            ForEach(RiteCatalog.grouped(RiteCatalog.rites.filter { !$0.negative }), id: \.category) { group in
                Menu(group.category.title) {
                    ForEach(group.rites) { rite in
                        Button(rite.title) { change(step, undo: "Linked Rite") { $0.riteId = rite.id } }
                    }
                }
            }
        } label: {
            GuideButtonLabel(title: step.rite?.title ?? "No rite", symbol: step.rite?.icon, role: .secondary)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private func change(_ step: GoalStep, undo: String?, _ update: (inout GoalStep) -> Void) {
        var steps = goal.steps
        guard let index = steps.firstIndex(where: { $0.id == step.id }) else { return }
        update(&steps[index])
        store.editGoal(goal.id, \.steps, to: steps, undo: undo)
    }
}

/// Monday to Sunday, with today outlined.
struct WeekDots: View {
    @EnvironmentObject private var store: TrackerStore
    var step: GoalStep

    var body: some View {
        HStack(spacing: 4) {
            ForEach(GoalGuide.week(of: store.todayKey), id: \.self) { key in
                Circle()
                    .fill(step.isDone(in: store.logs[key]) ? AppTheme.cyan : AppTheme.raised)
                    .frame(width: 8, height: 8)
                    .overlay { if key == store.todayKey { Circle().strokeBorder(AppTheme.cyan.opacity(0.7)).padding(-2) } }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Milestones

private struct GoalMilestones: View {
    @EnvironmentObject private var store: TrackerStore
    var goal: Goal

    var body: some View {
        GoalSection(title: "Milestones", count: goal.milestones.isEmpty ? nil : "\(goal.reachedMilestones) of \(goal.milestones.count)",
                    detail: goal.milestones.isEmpty ? "The bigger marks on the way, in order." : nil) {
            ForEach(goal.milestones) { milestone in
                HStack(spacing: 10) {
                    GoalCheck(done: milestone.reachedOn != nil, label: milestone.title) {
                        change(milestone, undo: "Milestone") { $0.reachedOn = $0.reachedOn == nil ? store.todayKey : nil }
                    }
                    TextField("Milestone", text: Binding(get: { milestone.title }, set: { title in change(milestone, undo: nil) { $0.title = title } }))
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: milestone.id == goal.nextMilestone?.id ? .semibold : .regular))
                        .foregroundStyle(milestone.reachedOn == nil ? AppTheme.text : AppTheme.mutedText)
                    if let date = milestone.reachedOn {
                        Text(GoalDate.short(date)).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).fixedSize()
                    } else if milestone.id == goal.nextMilestone?.id {
                        Text("Next").font(.system(size: 12)).foregroundStyle(AppTheme.cyan)
                    }
                    GoalRemoveButton(label: "Remove \(milestone.title)") {
                        store.editGoal(goal.id, \.milestones, to: goal.milestones.filter { $0.id != milestone.id }, undo: "Remove Milestone")
                    }
                }
                .frame(minHeight: 30)
                .contextMenu {
                    Button("Move Up") { move(milestone, by: -1) }.disabled(goal.milestones.first?.id == milestone.id)
                    Button("Move Down") { move(milestone, by: 1) }.disabled(goal.milestones.last?.id == milestone.id)
                }
            }
            GoalAddField(prompt: "Add a milestone") { title in
                store.editGoal(goal.id, \.milestones, to: goal.milestones + [GoalMilestone(title: title)], undo: "New Milestone")
            }
        }
    }

    private func change(_ milestone: GoalMilestone, undo: String?, _ update: (inout GoalMilestone) -> Void) {
        var all = goal.milestones
        guard let index = all.firstIndex(where: { $0.id == milestone.id }) else { return }
        update(&all[index])
        store.editGoal(goal.id, \.milestones, to: all, undo: undo)
    }

    private func move(_ milestone: GoalMilestone, by offset: Int) {
        var all = goal.milestones
        guard let index = all.firstIndex(where: { $0.id == milestone.id }), all.indices.contains(index + offset) else { return }
        all.swapAt(index, index + offset)
        store.editGoal(goal.id, \.milestones, to: all, undo: "Move Milestone")
    }
}

// MARK: Progress

private struct GoalProgress: View {
    @EnvironmentObject private var store: TrackerStore
    var goal: Goal
    @State private var entry = ""

    var body: some View {
        GoalSection(title: "Progress", detail: goal.measure == nil ? "Pick one number to watch, like dunks out of ten or songs you can play." : nil) {
            if let measure = goal.measure {
                HStack(spacing: 10) {
                    TextField("What you measure", text: Binding(get: { measure.name }, set: { name in change(undo: nil) { $0.name = name } }))
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: .medium))
                    Text("Aim for").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                    TextField("Aim", value: Binding(get: { measure.target }, set: { value in change(undo: nil) { $0.target = value } }), format: .number)
                        .goalNumberField()
                }
                if measure.entries.isEmpty {
                    Text("Log your first number to start the line.").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
                } else {
                    summary(measure)
                    if measure.entries.count > 1 { chart(measure) }
                }
                HStack(spacing: 8) {
                    TextField("Number", text: $entry, prompt: Text("Today").foregroundStyle(AppTheme.mutedText))
                        .goalNumberField()
                        .onSubmit(log)
                    GuideButton(title: "Log", action: log).disabled(number == nil).opacity(number == nil ? 0.4 : 1)
                    Spacer()
                    if let last = measure.entries.last {
                        GuideButton(title: "Remove last", role: .quiet) { change(undo: "Remove Number") { $0.entries.removeAll { $0.id == last.id } } }
                    }
                    GuideButton(title: "Stop measuring", role: .quiet) { store.editGoal(goal.id, \.measure, to: nil, undo: "Stop Measuring") }
                }
            } else {
                GoalAddField(prompt: "What will you measure?") { name in
                    store.editGoal(goal.id, \.measure, to: GoalMeasure(name: name), undo: "New Measure")
                }
            }
        }
    }

    private func summary(_ measure: GoalMeasure) -> some View {
        let first = measure.entries[0], last = measure.entries[measure.entries.count - 1]
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(last.value.formatted()).font(.display(24).monospacedDigit())
            Text(measure.entries.count > 1 ? "\(GoalDate.short(last.date)), from \(first.value.formatted()) on \(GoalDate.short(first.date))" : GoalDate.short(last.date))
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.mutedText)
        }
    }

    private func chart(_ measure: GoalMeasure) -> some View {
        Chart {
            if let target = measure.target {
                RuleMark(y: .value("Aim", target))
                    .foregroundStyle(AppTheme.mutedText.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            ForEach(measure.entries) { entry in
                LineMark(x: .value("Day", DateKeys.parseDateKey(entry.date)), y: .value(measure.name, entry.value))
                    .foregroundStyle(AppTheme.cyan)
                PointMark(x: .value("Day", DateKeys.parseDateKey(entry.date)), y: .value(measure.name, entry.value))
                    .foregroundStyle(AppTheme.cyan)
                    .symbolSize(28)
            }
        }
        .chartXScale(range: .plotDimension(startPadding: 6, endPadding: 34))
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisValueLabel().foregroundStyle(AppTheme.mutedText) } }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) {
                AxisGridLine().foregroundStyle(AppTheme.hairline)
                AxisValueLabel().foregroundStyle(AppTheme.mutedText)
            }
        }
        .frame(height: 130)
    }

    private var number: Double? {
        let text = entry.trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : ((try? Double(text, format: .number)) ?? Double(text))
    }

    private func log() {
        guard let number else { return }
        change(undo: "Log Number") { $0.log(number, on: store.todayKey) }
        entry = ""
    }

    private func change(undo: String?, _ update: (inout GoalMeasure) -> Void) {
        guard var measure = goal.measure else { return }
        update(&measure)
        store.editGoal(goal.id, \.measure, to: measure, undo: undo)
    }
}

// MARK: Notes

private struct GoalNotes: View {
    @EnvironmentObject private var store: TrackerStore
    var goal: Goal

    var body: some View {
        GoalSection(title: "Notes") {
            GoalAddField(prompt: "What happened, what did you learn?", multiline: true) { store.addNote($0, to: goal.id) }
            ForEach(goal.notes) { note in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(GoalDate.short(note.date)).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                        Spacer()
                        GoalRemoveButton(label: "Remove this note") {
                            store.editGoal(goal.id, \.notes, to: goal.notes.filter { $0.id != note.id }, undo: "Remove Note")
                        }
                    }
                    TextField("Note", text: Binding(get: { note.text }, set: { text in
                        store.editGoal(goal.id, \.notes, to: goal.notes.map { $0.id == note.id ? GoalNote(id: $0.id, date: $0.date, text: text) : $0 })
                    }), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .lineSpacing(2)
                }
            }
        }
    }
}

// MARK: Parts

enum GoalDate {
    static func short(_ key: String) -> String {
        let date = DateKeys.parseDateKey(key)
        let sameYear = key.prefix(4) == DateKeys.currentDayKey().prefix(4)
        return sameYear ? date.formatted(.dateTime.month(.abbreviated).day()) : date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}

private struct GoalSection<Content: View>: View {
    var title: String
    var count: String?
    var detail: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title).font(.display(14)).accessibilityAddTraits(.isHeader)
                if let count { Text(count).font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText) }
            }
            if let detail {
                Text(detail).font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).fixedSize(horizontal: false, vertical: true)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(padding: 16)
    }
}

struct GoalCheck: View {
    var done: Bool
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(done ? AppTheme.cyan : AppTheme.raised)
                if done { Image(systemName: "checkmark").font(.system(size: 10.5, weight: .bold)).foregroundStyle(AppTheme.background) }
            }
            .frame(width: 20, height: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(done ? "Checked" : "Not checked")
        .accessibilityAddTraits(.isToggle)
    }
}

private struct GoalRemoveButton: View {
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(AppTheme.mutedText).frame(width: 22, height: 22).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// One line to type into. Return or the button adds it and clears the field.
struct GoalAddField: View {
    var prompt: String
    var multiline = false
    var onAdd: (String) -> Void
    @State private var text = ""

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        HStack(spacing: 8) {
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(AppTheme.mutedText), axis: multiline ? .vertical : .horizontal)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .lineLimit(1...6)
                .onSubmit(add)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            if !trimmed.isEmpty { GuideButton(title: "Add", action: add) }
        }
    }

    private func add() {
        guard !trimmed.isEmpty else { return }
        onAdd(trimmed)
        text = ""
    }
}

private extension View {
    func goalNumberField() -> some View {
        textFieldStyle(.plain)
            .font(.system(size: 13).monospacedDigit())
            .multilineTextAlignment(.trailing)
            .padding(.horizontal, 8)
            .frame(width: 64, height: 26)
            .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
