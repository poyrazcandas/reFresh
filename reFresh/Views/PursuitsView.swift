import Charts
import SwiftUI

/// The things the user keeps doing, each with its goals, weekly steps and notes.
/// The day only ever sees one or two of the steps.
struct PursuitsView: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var showsFindings = false

    private var shown: Pursuit? { store.pursuit(store.openPursuitId) ?? store.activePursuits.first ?? store.pursuits.first }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            if let pursuit = shown {
                sidebar(pursuit.id).frame(width: 280)
                PursuitPage(pursuit: pursuit).id(pursuit.id)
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
                Text("What do you want to keep doing?").font(.display(22))
                Text("Start with the thing itself, like basketball or music. Its short, medium and long term goals go inside, with a few steps a week that show up in your day.")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.mutedText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }
            HStack(spacing: 8) {
                GuideButton(title: "New pursuit", symbol: "plus", role: .primary, action: addBlank)
                ForEach(PursuitExample.allCases) { example in
                    GuideButton(title: example.title, symbol: example.symbol) { add(example.pursuit(on: store.todayKey)) }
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
                    group("Active", store.activePursuits, selected, count: "\(store.activePursuits.count) of \(Pursuit.activeLimit)")
                    group("Paused", store.pursuits.filter { $0.status == .paused }, selected)
                }
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            Divider().overlay(AppTheme.hairline)
            GuideButton(title: "Why it works this way", symbol: "book", role: .quiet) { showsFindings = true }
                .popover(isPresented: $showsFindings, arrowEdge: .trailing) { FindingsView() }
            HStack {
                GuideButton(title: "New pursuit", symbol: "plus", action: addBlank)
                Spacer()
                Menu {
                    ForEach(PursuitExample.allCases) { example in
                        Button(example.title) { add(example.pursuit(on: store.todayKey)) }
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

    @ViewBuilder
    private func group(_ title: String, _ pursuits: [Pursuit], _ selected: String, count: String? = nil) -> some View {
        if !pursuits.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                TierHeader(title: title, count: count ?? "\(pursuits.count)") {}
                ForEach(pursuits) { row($0, selected: $0.id == selected) }
            }
        }
    }

    private func row(_ pursuit: Pursuit, selected: Bool) -> some View {
        let target = pursuit.steps.map(\.perWeek).reduce(0, +)
        let done = pursuit.steps.map { min($0.perWeek, store.weekCount($0)) }.reduce(0, +)
        return Button { store.openPursuitId = pursuit.id } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(pursuit.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 4)
                    if target > 0 && pursuit.status == .active {
                        Text("\(done) of \(target)").font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText)
                    }
                }
                Text(pursuit.nextGoal.map { "Next: \($0.title)" } ?? "No open goal").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
                if target > 0 && pursuit.status == .active {
                    Capsule()
                        .fill(AppTheme.raised)
                        .overlay(alignment: .leading) {
                            GeometryReader { geo in Capsule().fill(AppTheme.cyan).frame(width: geo.size.width * Double(done) / Double(target)) }
                        }
                        .frame(height: 4)
                        .accessibilityHidden(true)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? AppTheme.raised : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Steps done this week")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func addBlank() { add(Pursuit(title: "", createdOn: store.todayKey)) }
    private func add(_ pursuit: Pursuit) { store.openPursuitId = store.addPursuit(pursuit) }
}

private struct FindingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Why it works this way").font(.display(16))
                ForEach(PursuitFinding.all) { finding in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(finding.title).font(.system(size: 13, weight: .semibold))
                        Text(finding.text).font(.system(size: 13)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        if let url = URL(string: finding.link) {
                            Link(finding.source, destination: url).font(.system(size: 12)).foregroundStyle(AppTheme.cyan)
                        }
                    }
                }
                Text("These are averages from groups of people. If something here does not work for you, trust that.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
        }
        .frame(width: 380, height: 520)
        .background(AppTheme.card)
        .foregroundStyle(AppTheme.text)
        .preferredColorScheme(.dark)
    }
}

private struct PursuitPage: View {
    @EnvironmentObject private var store: TrackerStore
    var pursuit: Pursuit
    @State private var confirmsDelete = false
    @FocusState private var titleFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 16) {
                        PursuitSteps(pursuit: pursuit)
                        PursuitProgress(pursuit: pursuit)
                    }
                    VStack(spacing: 16) {
                        PursuitGoals(pursuit: pursuit)
                        PursuitNotes(pursuit: pursuit)
                    }
                }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { if pursuit.title.isEmpty { titleFocused = true } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                TextField("Pursuit", text: text(\.title), prompt: Text("What do you do? Basketball, music…").foregroundStyle(AppTheme.mutedText))
                    .textFieldStyle(.plain)
                    .font(.display(22))
                    .focused($titleFocused)
                statusActions
            }
            TextField("Why it matters", text: text(\.why), prompt: Text("Why does it matter to you?").foregroundStyle(AppTheme.mutedText), axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .lineLimit(1...8)
        }
        .glassPanel(padding: 16)
    }

    private var statusActions: some View {
        let full = store.activePursuits.count >= Pursuit.activeLimit
        return HStack(spacing: 4) {
            switch pursuit.status {
            case .active:
                GuideButton(title: "Pause") { store.setPursuitStatus(pursuit.id, .paused) }
                    .help("Keep everything, but leave it out of your days for now")
            case .paused:
                GuideButton(title: "Pick it up again", symbol: "play.fill") { store.setPursuitStatus(pursuit.id, .active) }
                    .disabled(full)
                    .opacity(full ? 0.4 : 1)
                    .help(full ? "Three pursuits are active. Pause one first." : "Offer its steps to your day")
            }
            Button { confirmsDelete = true } label: {
                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).frame(width: 28, height: 28).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Delete this pursuit")
            .accessibilityLabel("Delete this pursuit")
            .confirmationDialog("Delete “\(pursuit.name)”?", isPresented: $confirmsDelete) {
                Button("Delete pursuit", role: .destructive) { store.deletePursuit(pursuit.id) }
            } message: {
                Text("Its goals, notes and progress go with it. ⌘Z brings it back until you quit.")
            }
        }
    }

    private func text(_ part: WritableKeyPath<Pursuit, String>) -> Binding<String> {
        Binding(get: { pursuit[keyPath: part] }, set: { store.editPursuit(pursuit.id, part, to: $0) })
    }
}

// MARK: Weekly steps

private struct PursuitSteps: View {
    @EnvironmentObject private var store: TrackerStore
    var pursuit: Pursuit
    @State private var opened: String?

    var body: some View {
        PursuitSection(title: "This week", detail: pursuit.steps.isEmpty ? "What do you do for it each week? Your daily plan offers these until the week's target is met." : nil) {
            ForEach(pursuit.steps) { step in
                VStack(alignment: .leading, spacing: 8) {
                    summary(step)
                    if opened == step.id { options(step).padding(.leading, 30) }
                }
                .padding(.vertical, 4)
            }
            PursuitAddField(prompt: "Add a step, like “Jump training”") { title in
                store.editPursuit(pursuit.id, \.steps, to: pursuit.steps + [PursuitStep(title: title)], undo: "New Step")
            }
        }
    }

    private func summary(_ step: PursuitStep) -> some View {
        let task = PursuitTask(pursuit: pursuit, step: step)
        let done = step.isDone(in: store.logs[store.todayKey])
        let count = store.weekCount(step)
        return HStack(spacing: 10) {
            PursuitCheck(done: done, label: "\(task.title) today") { store.togglePursuitStep(step, dateKey: store.todayKey) }
                .help(done ? "Done today" : "Mark done today")
            Button { opened = opened == step.id ? nil : step.id } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title).font(.system(size: 14, weight: .medium))
                        if let line = subtitle(step) { Text(line).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText) }
                    }
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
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

    private func subtitle(_ step: PursuitStep) -> String? {
        let weeks = store.run(step, of: pursuit).weeks
        let parts = [step.cueText, weeks > 1 ? "\(weeks) weeks running" : nil].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }

    private func dayPicker(_ step: PursuitStep) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { day in
                let on = step.days.contains(day)
                let name = Calendar(identifier: .gregorian).weekdaySymbols[(day + 1) % 7]
                Button { change(step, undo: "Step Days") { $0.toggleDay(day) } } label: {
                    Text(name.prefix(2))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(on ? AppTheme.background : AppTheme.text)
                        .frame(maxWidth: .infinity, minHeight: 26)
                        .background(on ? AppTheme.cyan : AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(name)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func options(_ step: PursuitStep) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Step", text: Binding(get: { step.title }, set: { title in change(step, undo: nil) { $0.title = title } }))
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text("When and where").font(.system(size: 12, weight: .medium)).foregroundStyle(AppTheme.mutedText)
                TextField("When and where", text: Binding(get: { step.cue }, set: { cue in change(step, undo: nil) { $0.cue = cue } }),
                          prompt: Text("After class, at the gym").foregroundStyle(AppTheme.mutedText))
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                dayPicker(step)
                Text(step.days.isEmpty ? "A fixed moment makes it easier to follow through. No days picked means any day." : "Offered on these days, or later in the week if you miss one.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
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
            let run = store.run(step, of: pursuit)
            if run.weeks > 0 {
                Text("\(run.weeks) week\(run.weeks == 1 ? "" : "s") running. " + (run.hasSpare ? "You have a spare week if one goes wrong." : "Your spare week is used. A new one comes after four weeks."))
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if store.isInTodaysPlan(step) {
                    Text("In today's plan").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
                } else if pursuit.status == .active, store.log(for: store.todayKey).activePlan != nil {
                    GuideButton(title: "Add to today", symbol: "plus") { store.addToToday(step) }
                }
                Spacer()
                GuideButton(title: "Remove step", role: .quiet) {
                    store.editPursuit(pursuit.id, \.steps, to: pursuit.steps.filter { $0.id != step.id }, undo: "Remove Step")
                }
            }
        }
    }

    private func riteMenu(_ step: PursuitStep) -> some View {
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

    private func change(_ step: PursuitStep, undo: String?, _ update: (inout PursuitStep) -> Void) {
        var steps = pursuit.steps
        guard let index = steps.firstIndex(where: { $0.id == step.id }) else { return }
        update(&steps[index])
        store.editPursuit(pursuit.id, \.steps, to: steps, undo: undo)
    }
}

/// Monday to Sunday, with today outlined.
struct WeekDots: View {
    @EnvironmentObject private var store: TrackerStore
    var step: PursuitStep

    var body: some View {
        HStack(spacing: 4) {
            ForEach(PursuitGuide.week(of: store.todayKey), id: \.self) { key in
                Circle()
                    .fill(step.isDone(in: store.logs[key]) ? AppTheme.cyan : AppTheme.raised)
                    .frame(width: 8, height: 8)
                    .overlay { if key == store.todayKey { Circle().strokeBorder(AppTheme.cyan.opacity(0.7)).padding(-2) } }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Goals

private struct PursuitGoals: View {
    @EnvironmentObject private var store: TrackerStore
    var pursuit: Pursuit
    @State private var showsReached = false

    var body: some View {
        PursuitSection(title: "Goals") {
            if let reached = pursuit.needsNextGoal(on: store.todayKey) { journey(reached) }
            ForEach(GoalRange.allCases) { range in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(range.title).font(.system(size: 12, weight: .semibold))
                        Text(range.span.lowercased()).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                    }
                    .padding(.top, 4)
                    ForEach(pursuit.open(range)) { row($0) }
                    PursuitAddField(prompt: prompt(range)) { title in
                        store.editPursuit(pursuit.id, \.goals, to: pursuit.goals + [Goal(title: title, range: range)], undo: "New Goal")
                    }
                }
            }
            if !pursuit.reachedGoals.isEmpty {
                Button { showsReached.toggle() } label: {
                    HStack(spacing: 6) {
                        Text("Reached").font(.system(size: 12, weight: .semibold))
                        Text("\(pursuit.reachedGoals.count)").font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(AppTheme.mutedText)
                            .rotationEffect(.degrees(showsReached ? 90 : 0))
                    }
                    .frame(minHeight: 26)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(showsReached ? "Open" : "Folded")
                if showsReached { ForEach(pursuit.reachedGoals) { row($0) } }
            }
        }
    }

    private func prompt(_ range: GoalRange) -> String {
        switch range {
        case .short: return pursuit.open(.short).isEmpty ? "What could you reach in a few weeks?" : "Add another"
        case .medium: return "Add a goal for the coming months"
        case .long: return "Add where this could go one day"
        }
    }

    /// Looking back at the way here, not only at the finish line, is what keeps people going.
    private func journey(_ goal: Goal) -> some View {
        let days = max(1, DateKeys.daysBetween(pursuit.createdOn, goal.reachedOn ?? store.todayKey) + 1)
        let sessions = PursuitGuide.sessions(pursuit, logs: store.logs)
        return VStack(alignment: .leading, spacing: 4) {
            Text("You reached “\(goal.title)”").font(.system(size: 14, weight: .semibold))
            Text("It took \(days) day\(days == 1 ? "" : "s"), and you put work in on \(sessions) of them. \(pursuit.name) goes on, so what comes next?")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.mutedText)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cyan.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func row(_ goal: Goal) -> some View {
        HStack(spacing: 10) {
            PursuitCheck(done: goal.reachedOn != nil, label: goal.title) {
                change(goal, undo: "Goal") { $0.reachedOn = $0.reachedOn == nil ? store.todayKey : nil }
            }
            TextField("Goal", text: Binding(get: { goal.title }, set: { title in change(goal, undo: nil) { $0.title = title } }))
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: goal.id == pursuit.nextGoal?.id ? .semibold : .regular))
                .foregroundStyle(goal.reachedOn == nil ? AppTheme.text : AppTheme.mutedText)
            if let date = goal.reachedOn {
                Text(PursuitDate.short(date)).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).fixedSize()
            } else if let due = goal.dueDate {
                DatePicker("Target date", selection: Binding(
                    get: { DateKeys.parseDateKey(due) },
                    set: { date in change(goal, undo: "Target Date") { $0.dueDate = DateKeys.formatDateKey(date) } }
                ), displayedComponents: .date)
                .datePickerStyle(.field)
                .labelsHidden()
                .fixedSize()
                .help(countdown(due))
            }
            options(goal)
        }
        .frame(minHeight: 30)
    }

    private func options(_ goal: Goal) -> some View {
        Menu {
            if goal.dueDate == nil {
                Button("Set a target date") {
                    let days = [GoalRange.short: 30, .medium: 120, .long: 365][goal.range] ?? 120
                    change(goal, undo: "Target Date") { $0.dueDate = DateKeys.addDays(store.todayKey, days) }
                }
            } else {
                Button("Remove target date") { change(goal, undo: "Target Date") { $0.dueDate = nil } }
            }
            ForEach(GoalRange.allCases.filter { $0 != goal.range }) { range in
                Button("Move to \(range.title.lowercased())") { change(goal, undo: "Move Goal") { $0.range = range } }
            }
            Divider()
            Button("Remove goal") {
                store.editPursuit(pursuit.id, \.goals, to: pursuit.goals.filter { $0.id != goal.id }, undo: "Remove Goal")
            }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText).frame(width: 24, height: 24).contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Options for \(goal.title)")
    }

    private func countdown(_ due: String) -> String {
        let days = DateKeys.daysBetween(store.todayKey, due)
        if days < 0 { return "The date has passed. Move it, the goal still counts." }
        return days == 0 ? "Today" : "\(days) day\(days == 1 ? "" : "s") left"
    }

    private func change(_ goal: Goal, undo: String?, _ update: (inout Goal) -> Void) {
        var all = pursuit.goals
        guard let index = all.firstIndex(where: { $0.id == goal.id }) else { return }
        update(&all[index])
        store.editPursuit(pursuit.id, \.goals, to: all, undo: undo)
    }
}

// MARK: Progress

private struct PursuitProgress: View {
    @EnvironmentObject private var store: TrackerStore
    var pursuit: Pursuit
    @State private var entry = ""

    var body: some View {
        PursuitSection(title: "Progress", detail: pursuit.measure == nil ? "Pick one number to watch, like dunks out of ten or songs you can play." : nil) {
            if let measure = pursuit.measure {
                HStack(spacing: 10) {
                    TextField("What you measure", text: Binding(get: { measure.name }, set: { name in change(undo: nil) { $0.name = name } }))
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: .medium))
                    Text("Aim for").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                    TextField("Aim", value: Binding(get: { measure.target }, set: { value in change(undo: nil) { $0.target = value } }), format: .number)
                        .pursuitNumberField()
                }
                if measure.entries.isEmpty {
                    Text("Log your first number to start the line.").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
                } else {
                    summary(measure)
                    if measure.entries.count > 1 { chart(measure) }
                }
                HStack(spacing: 8) {
                    TextField("Number", text: $entry, prompt: Text("Today").foregroundStyle(AppTheme.mutedText))
                        .pursuitNumberField()
                        .onSubmit(log)
                    GuideButton(title: "Log", action: log).disabled(number == nil).opacity(number == nil ? 0.4 : 1)
                    Spacer()
                    if let last = measure.entries.last {
                        GuideButton(title: "Remove last", role: .quiet) { change(undo: "Remove Number") { $0.entries.removeAll { $0.id == last.id } } }
                    }
                    GuideButton(title: "Stop measuring", role: .quiet) { store.editPursuit(pursuit.id, \.measure, to: nil, undo: "Stop Measuring") }
                }
            } else {
                PursuitAddField(prompt: "What will you measure?") { name in
                    store.editPursuit(pursuit.id, \.measure, to: PursuitMeasure(name: name), undo: "New Measure")
                }
            }
        }
    }

    private func summary(_ measure: PursuitMeasure) -> some View {
        let first = measure.entries[0], last = measure.entries[measure.entries.count - 1]
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(last.value.formatted()).font(.display(24).monospacedDigit())
            Text(measure.entries.count > 1 ? "\(PursuitDate.short(last.date)), from \(first.value.formatted()) on \(PursuitDate.short(first.date))" : PursuitDate.short(last.date))
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.mutedText)
        }
    }

    private func chart(_ measure: PursuitMeasure) -> some View {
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

    private func change(undo: String?, _ update: (inout PursuitMeasure) -> Void) {
        guard var measure = pursuit.measure else { return }
        update(&measure)
        store.editPursuit(pursuit.id, \.measure, to: measure, undo: undo)
    }
}

// MARK: Notes

private struct PursuitNotes: View {
    @EnvironmentObject private var store: TrackerStore
    var pursuit: Pursuit

    var body: some View {
        PursuitSection(title: "Notes") {
            PursuitAddField(prompt: "What happened, what did you learn?", multiline: true) { store.addNote($0, to: pursuit.id) }
            ForEach(pursuit.notes) { note in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(PursuitDate.short(note.date)).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                        Spacer()
                        PursuitRemoveButton(label: "Remove this note") {
                            store.editPursuit(pursuit.id, \.notes, to: pursuit.notes.filter { $0.id != note.id }, undo: "Remove Note")
                        }
                    }
                    TextField("Note", text: Binding(get: { note.text }, set: { text in
                        store.editPursuit(pursuit.id, \.notes, to: pursuit.notes.map { $0.id == note.id ? PursuitNote(id: $0.id, date: $0.date, text: text) : $0 })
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

enum PursuitDate {
    static func short(_ key: String) -> String {
        let date = DateKeys.parseDateKey(key)
        let sameYear = key.prefix(4) == DateKeys.currentDayKey().prefix(4)
        return sameYear ? date.formatted(.dateTime.month(.abbreviated).day()) : date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}

private struct PursuitSection<Content: View>: View {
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

struct PursuitCheck: View {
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

private struct PursuitRemoveButton: View {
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
struct PursuitAddField: View {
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
    func pursuitNumberField() -> some View {
        textFieldStyle(.plain)
            .font(.system(size: 13).monospacedDigit())
            .multilineTextAlignment(.trailing)
            .padding(.horizontal, 8)
            .frame(width: 64, height: 26)
            .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
