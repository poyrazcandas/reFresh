import SwiftUI

/// The whole day in one column. Nothing has to be answered or planned: the routine that matters now
/// is open, one button finishes it, and everything else is a single line.
struct DayColumn: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    var onTogglePursuit: (PursuitTask) -> Void
    var onFinish: (DayPhase) -> Void
    /// Routines the user opened or closed by hand.
    @State private var opened: [DayPhase: Bool] = [:]
    @State private var logging = false

    private var isToday: Bool { log.date == store.todayKey }
    private var completed: Set<String> { Set(log.completedHabitIds) }

    var body: some View {
        let completed = completed
        let phase = store.activePhase
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if isToday { notes }
                    VStack(spacing: 8) {
                        ForEach(DayPhase.allCases) { routine($0, completed, now: phase) }
                    }
                    week
                    pursuits
                    picked(completed)
                    more(completed)
                }
                .padding(6)
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: .infinity, alignment: .top)
            if !isToday || phase == .night {
                Divider().overlay(AppTheme.hairline).padding(.vertical, 12)
                CloseTheDay(log: log, stacked: true).padding(.horizontal, 8).padding(.bottom, 4)
            }
        }
        .glassPanel(padding: 10)
        .onChange(of: log.date) { _, _ in opened = [:] }
        .onChange(of: phase) { _, _ in opened = [:] }
    }

    // MARK: Notes

    @ViewBuilder
    private var notes: some View {
        let note = store.previousDayPlan(for: log.date)
        let yesterday = DateKeys.addDays(log.date, -1)
        let last = store.log(for: yesterday)
        let nightOpen = store.routines.steps(.night).contains { !last.completedHabitIds.contains($0.id) }
        VStack(alignment: .leading, spacing: 10) {
            Button { store.showsSetup = true } label: {
                Label(store.sleep.advice(at: store.minutesNow), systemImage: "moon.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedText)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Change your bedtime")
            if !note.isEmpty {
                Text(note).font(.system(size: 14, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("From the night before: \(note)")
            }
            // Nobody logs from bed, so the night can be ticked the morning after.
            if store.autoPhase == .morning, !last.rest, nightOpen, !log.rest {
                HStack {
                    Text("Did last night's routine?").font(.system(size: 13))
                    Spacer()
                    GuideButton(title: "Yes, all of it", symbol: "checkmark") { store.completeRoutine(.night, dateKey: yesterday) }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    // MARK: Routines

    @ViewBuilder
    private func routine(_ phase: DayPhase, _ completed: Set<String>, now: DayPhase) -> some View {
        let steps = store.routines.steps(phase)
        if !steps.isEmpty {
            let done = steps.filter { completed.contains($0.id) }.count
            let finished = done == steps.count
            let order = DayPhase.allCases
            let reached = !isToday || order.firstIndex(of: phase)! <= order.firstIndex(of: now)!
            let open = opened[phase] ?? (isToday && phase == now && !finished && !log.rest)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Button { withAnimation(.easeOut(duration: 0.18)) { opened[phase] = !open } } label: {
                        HStack(spacing: 10) {
                            Image(systemName: finished ? "checkmark" : phase.symbol)
                                .font(.system(size: 12, weight: finished ? .bold : .medium))
                                .foregroundStyle(finished ? AppTheme.background : (reached ? AppTheme.cyan : AppTheme.mutedText))
                                .frame(width: 26, height: 26)
                                .background(finished ? AppTheme.cyan : AppTheme.raised, in: Circle())
                            Text(phase.title).font(.display(open ? 16 : 14)).foregroundStyle(finished || !reached ? AppTheme.mutedText : AppTheme.text)
                            Text("\(done) of \(steps.count)").font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText)
                            Spacer(minLength: 0)
                        }
                        .frame(height: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(phase.title) routine, \(done) of \(steps.count) done")
                    .accessibilityValue(open ? "Open" : "Folded")
                    if !open, !finished, reached, !log.rest {
                        GuideButton(title: done == 0 ? "All done" : "Finish", symbol: "checkmark") { onFinish(phase) }
                            .help("Tick the whole \(phase.title.lowercased()) routine")
                    }
                }
                if open {
                    if isToday, let line = comeback(phase, steps) {
                        Text(line).font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
                    }
                    let focus = store.focus
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, rite in
                        ChainRow(rite: rite, done: completed.contains(rite.id), isLast: index == steps.count - 1,
                                 note: note(rite, focus), hovered: $hovered, onToggle: onToggle)
                    }
                    if !finished {
                        Button { onFinish(phase) } label: {
                            Label(done == 0 ? "All done" : "Finish the rest", systemImage: "checkmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(AppTheme.background)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(AppTheme.cyan, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 10)
                        .padding(.bottom, 12)
                        .help(isToday && phase == now ? "Tick the whole routine (⌘↩)" : "Tick the whole routine")
                    } else {
                        Color.clear.frame(height: 6)
                    }
                }
            }
            .padding(.horizontal, 12)
            .background(open ? AppTheme.raised.opacity(0.7) : AppTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    /// After a miss the smallest version comes first, without scolding.
    private func comeback(_ phase: DayPhase, _ steps: [Rite]) -> String? {
        guard let gap = store.gap(phase), let first = steps.first else { return nil }
        return (gap == 1 ? "Yesterday slipped, and one miss changes little. " : "Good to have you back. ") + "One step is enough: \(first.guide.easy.lowercasedFirst)"
    }

    /// How far a habit in focus has come, once there is something to show.
    private func note(_ rite: Rite, _ focus: Set<String>) -> String? {
        if rite.id == "rite.bedontime" { return "by \(store.sleep.bedText)" }
        guard focus.contains(rite.id), let strength = store.strengths[rite.id], strength.kept >= 5 else { return nil }
        return "\(strength.kept) of \(strength.counted) days"
    }

    // MARK: This week

    @ViewBuilder
    private var week: some View {
        let targets = store.weekly.filter { $0.rite != nil }
        if !targets.isEmpty {
            let counts = targets.map { min($0.times, store.weekCount(rite: $0.riteId, on: log.date)) }
            VStack(alignment: .leading, spacing: 8) {
                TierHeader(title: isToday ? "This week" : "That week", count: "\(counts.reduce(0, +)) of \(targets.map(\.times).reduce(0, +))") {}
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, targets.count)), spacing: 8) {
                    ForEach(targets) { target in
                        if let rite = target.rite {
                            WeekTile(rite: rite, target: target, count: store.weekCount(rite: rite.id, on: log.date), done: completed.contains(rite.id), hovered: $hovered) { onToggle(rite) }
                        }
                    }
                }
            }
        }
    }

    // MARK: Pursuits and picks

    @ViewBuilder
    private var pursuits: some View {
        let done = PursuitGuide.tasks(store.pursuits).filter { $0.step.riteId == nil && log.goalStepIds.contains($0.id) }
        let planned = log.activePlan.map(store.pursuitTasks(forDay:)) ?? []
        let tasks = planned + done.filter { task in !planned.contains { $0.id == task.id } }
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                TierHeader(title: "Your pursuits") {}
                ForEach(tasks) { task in
                    CheckRow(title: task.title, note: store.weekLine(task.step), done: task.step.isDone(in: log)) { onTogglePursuit(task) }
                        .contextMenu {
                            Button("Open pursuit") { store.openPursuit(task.pursuit.id) }
                            Button("Not today") { drop(task) }
                        }
                        .help([task.pursuit.name, task.step.cueText].compactMap { $0 }.joined(separator: ". "))
                }
            }
        }
    }

    private func drop(_ task: PursuitTask) {
        guard var plan = log.activePlan, plan.size > DayPlan.minimumRites else { return }
        plan.goalStepIds.removeAll { $0 == task.id }
        if let rite = task.step.riteId, !store.essentials.contains(rite) { plan.riteIds.removeAll { $0 == rite } }
        store.setPlan(plan)
    }

    /// Rites placed by hand or in the planner.
    private var picks: [Rite] {
        guard let plan = log.activePlan else { return [] }
        let shown = store.essentials.union(store.pursuitTasks(forDay: plan).compactMap(\.step.riteId)).union(store.weekly.map(\.riteId))
        return (plan.rites + plan.bonusRites).filter { !shown.contains($0.id) }
    }

    @ViewBuilder
    private func picked(_ completed: Set<String>) -> some View {
        let picks = picks
        if !picks.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                TierHeader(title: isToday ? "Picked for today" : "Picked for that day") {
                    if isToday {
                        Button("Edit") { store.planning = true }.buttonStyle(.plain).font(.system(size: 12, weight: .medium)).foregroundStyle(AppTheme.cyan)
                    }
                }
                ForEach(picks) { rite in
                    let optional = log.activePlan?.riteIds.contains(rite.id) == false
                    CheckRow(title: rite.title, note: optional ? "If you have time" : "", done: completed.contains(rite.id)) { onToggle(rite) }
                        .onHover { inside in if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil } }
                }
            }
        }
    }

    // MARK: Anything else

    private func more(_ completed: Set<String>) -> some View {
        let shown = store.essentials.union(store.weekly.map(\.riteId)).union(picks.map(\.id))
            .union(log.activePlan.map(store.pursuitTasks(forDay:))?.compactMap(\.step.riteId) ?? [])
        let extra = RiteCatalog.rites.filter { completed.contains($0.id) && !shown.contains($0.id) }
        return VStack(alignment: .leading, spacing: 8) {
            if !extra.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    TierHeader(title: "Also") {}
                    ForEach(extra) { rite in
                        CheckRow(title: rite.title, note: rite.category.shortTitle, done: true, tone: rite.negative ? AppTheme.magenta : AppTheme.cyan) { onToggle(rite) }
                    }
                }
            }
            Button { logging = true } label: {
                Label("Log something else", systemImage: "plus")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.mutedText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $logging, arrowEdge: .leading) { LogPopover(dateKey: log.date, onToggle: onToggle) }
        }
    }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}

/// One link of a routine. The line down to the next one is the point: this step is its cue.
private struct ChainRow: View {
    @EnvironmentObject private var store: TrackerStore
    var rite: Rite
    var done: Bool
    var isLast: Bool
    var note: String?
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    @State private var showsDetail = false

    var body: some View {
        HStack(spacing: 0) {
            Button { onToggle(rite) } label: {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(done ? AppTheme.cyan : AppTheme.raised)
                        Image(systemName: done ? "checkmark" : rite.icon)
                            .font(.system(size: 11, weight: done ? .bold : .medium))
                            .foregroundStyle(done ? AppTheme.background : AppTheme.cyan)
                    }
                    .frame(width: 26, height: 26)
                    .background(alignment: .top) {
                        if !isLast { Rectangle().fill(done ? AppTheme.cyan.opacity(0.6) : AppTheme.raised).frame(width: 2, height: 12).offset(y: 26) }
                    }
                    Text(rite.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(done ? AppTheme.mutedText : AppTheme.text)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if let note { Text(note).font(.system(size: 12).monospacedDigit()).foregroundStyle(AppTheme.mutedText).fixedSize() }
                }
                .frame(height: 38)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(rite.title)
            .accessibilityValue(done ? "Checked" : "Not checked")
            .accessibilityAddTraits(.isToggle)
            Button { showsDetail = true } label: {
                Image(systemName: "info.circle").font(.system(size: 11)).foregroundStyle(AppTheme.mutedText).frame(width: 24, height: 38).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(hovered == rite.id || showsDetail ? 1 : 0)
            .accessibilityLabel("About \(rite.title)")
            .popover(isPresented: $showsDetail, arrowEdge: .leading) {
                RiteDetailPopover(rite: rite, dateKey: store.selectedDateKey) { _ in showsDetail = false; onToggle(rite) }
            }
        }
        .animation(.easeOut(duration: 0.15), value: done)
        .onHover { inside in if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil } }
    }
}

/// A few times a week, any day. The dots fill up and start again on Monday.
private struct WeekTile: View {
    @EnvironmentObject private var store: TrackerStore
    var rite: Rite
    var target: WeeklyTarget
    var count: Int
    var done: Bool
    @Binding var hovered: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: rite.icon).font(.system(size: 17, weight: .medium)).frame(height: 20)
                    .foregroundStyle(done ? AppTheme.background : AppTheme.cyan)
                Text(rite.shortTitle).font(.system(size: 12, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                    .foregroundStyle(done ? AppTheme.background : AppTheme.text)
                HStack(spacing: 4) {
                    ForEach(0..<max(target.times, count), id: \.self) { index in
                        Circle().fill(index < count ? (done ? AppTheme.background : AppTheme.cyan) : (done ? AppTheme.background.opacity(0.25) : AppTheme.mutedText.opacity(0.45))).frame(width: 6, height: 6)
                    }
                }
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .frame(height: 78)
            .background(done ? AppTheme.cyan.opacity(0.88) : AppTheme.cyan.opacity(hovered == rite.id ? 0.18 : 0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in if inside { hovered = rite.id } else if hovered == rite.id { hovered = nil } }
        .animation(.easeOut(duration: 0.15), value: done)
        .contextMenu { Button("Change weekly targets") { store.showsSetup = true } }
        .help("\(rite.title), \(count) of \(target.times) this week")
        .accessibilityLabel(rite.title)
        .accessibilityValue("\(count) of \(target.times) this week, \(done ? "done today" : "not done today")")
        .accessibilityAddTraits(.isToggle)
    }
}

struct CheckRow: View {
    var title: String
    var note: String
    var done: Bool
    var tone = AppTheme.cyan
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(done ? tone : AppTheme.raised)
                    if done { Image(systemName: "checkmark").font(.system(size: 10.5, weight: .bold)).foregroundStyle(AppTheme.background) }
                }
                .frame(width: 20, height: 20)
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(done ? AppTheme.mutedText : AppTheme.text).lineLimit(1)
                Spacer(minLength: 4)
                Text(note).font(.system(size: 11)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(done ? "Checked" : "Not checked")
        .accessibilityAddTraits(.isToggle)
    }
}

/// Every rite behind one button, found by typing.
private struct LogPopover: View {
    @EnvironmentObject private var store: TrackerStore
    var dateKey: String
    var onToggle: (Rite) -> Void
    @State private var search = ""
    @FocusState private var searching: Bool

    var body: some View {
        let completed = Set(store.log(for: dateKey).completedHabitIds)
        let query = search.trimmingCharacters(in: .whitespaces)
        let rites = RiteCatalog.rites.filter { rite in
            query.isEmpty ? !store.essentials.contains(rite.id) : [rite.title, rite.category.title].contains { $0.localizedCaseInsensitiveContains(query) }
        }
        VStack(alignment: .leading, spacing: 10) {
            TextField("Search", text: $search, prompt: Text("What did you do?").foregroundStyle(AppTheme.mutedText))
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .focused($searching)
                .padding(.horizontal, 10)
                .frame(height: 34)
                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .onSubmit { if !query.isEmpty, let first = rites.first { onToggle(first); search = "" } }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(RiteCatalog.grouped(rites), id: \.category) { group in
                        Text(group.category == .weather ? "Set me back" : group.category.title)
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(AppTheme.mutedText)
                            .padding(.horizontal, 8).padding(.top, 10).padding(.bottom, 2)
                        ForEach(group.rites) { rite in
                            CheckRow(title: rite.title, note: "", done: completed.contains(rite.id), tone: rite.negative ? AppTheme.magenta : AppTheme.cyan) { onToggle(rite) }
                        }
                    }
                    if rites.isEmpty { Text("Nothing by that name.").font(.system(size: 13)).foregroundStyle(AppTheme.mutedText).padding(8) }
                }
            }
        }
        .padding(12)
        .frame(width: 300, height: 440)
        .background(AppTheme.card)
        .foregroundStyle(AppTheme.text)
        .preferredColorScheme(.dark)
        .onAppear { searching = true }
    }
}
