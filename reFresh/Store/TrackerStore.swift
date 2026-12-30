import Foundation
import Combine
import AppKit
import UniformTypeIdentifiers

@MainActor
final class TrackerStore: ObservableObject {
    @Published private(set) var data: TrackerData = .empty { didSet { strengthCache = nil } }
    @Published var selectedTab: AppTab = .daily
    @Published var selectedDateKey: String = DateKeys.currentDayKey()
    @Published var todayKey: String = DateKeys.currentDayKey()
    /// Set when the last save failed or the saved file could not be read.
    @Published var storageWarning: String?
    @Published var loaded = false
    @Published var todoNavigateDateKey: String?
    @Published var now: Date = DateKeys.now
    @Published var phaseOverride: DayPhase?
    /// The optional planner, and the sheet for routines, weekly targets and sleep.
    @Published var planning = false
    @Published var showsSetup = false
    /// Off shows the simple day, on shows every rite.
    @Published var showsAllRites = false
    /// The pursuit open in the Pursuits tab.
    @Published var openPursuitId: String?
    @Published private(set) var session: RiteSession?

    /// The main window's undo manager, so checks, ratings and rest days answer to ⌘Z.
    weak var undoManager: UndoManager?

    private var strengthCache: (day: String, values: [String: HabitStrength])?
    private let ioQueue = DispatchQueue(label: "refresh.tracker.io")
    private var highlightWorkItem: DispatchWorkItem?
    private var rolloverTimer: Timer?
    private var clockTimer: Timer?
    private let fileURL: URL
    private let tempURL: URL
    private let backupURL: URL
    private let importsLegacyData: Bool

    /// Tests pass their own folder and skip the Simply import.
    init(directory: URL? = nil, importsLegacyData: Bool = true) {
        self.importsLegacyData = importsLegacyData
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        var dir = appSupport.appendingPathComponent("reFresh", isDirectory: true)
        #if DEBUG
        // Lets a test build run against a copy of the data.
        if let override = ProcessInfo.processInfo.environment["REFRESH_DATA_DIR"], !override.isEmpty {
            dir = URL(fileURLWithPath: override, isDirectory: true)
        }
        #endif
        if let directory { dir = directory }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("tracker.json")
        tempURL = dir.appendingPathComponent("tracker.json.tmp")
        backupURL = dir.appendingPathComponent("tracker.backup.json")
        loadFromDisk()
        startTodayTracking()
        startClock()
    }

    var habits: [Habit] { RiteCatalog.habits }
    var autoPhase: DayPhase { DayPhase.automatic(at: now) }
    var activePhase: DayPhase { phaseOverride ?? autoPhase }
    var routines: Routines { data.routines ?? data.essentialIds.map(Routines.init(basics:)) ?? .standard }
    var essentials: Set<String> { Set(routines.all) }
    /// Every routine step in the order of the day.
    var basics: [Rite] { let routines = routines; return DayPhase.allCases.flatMap(routines.steps) }
    var weekly: [WeeklyTarget] { data.weekly ?? WeeklyTarget.standard }
    var sleep: SleepWindow { data.sleep ?? SleepWindow() }
    var logs: [String: DailyLog] { data.logs }
    var pursuits: [Pursuit] { data.pursuits }
    var todos: [TodoItem] { data.todos }
    var todoTags: [TodoTag] { data.todoTags }
    var calendarSources: [CalendarSource] { data.calendarSources }

    func log(for dateKey: String) -> DailyLog {
        data.logs[dateKey] ?? DailyLog.blank(date: dateKey)
    }

    func displayLog(for dateKey: String) -> DailyLog {
        var log = self.log(for: dateKey)
        log.date = dateKey
        log.completedHabitIds = log.completedHabitIds.filter { RiteCatalog.ids.contains($0) }
        if let rating = log.rating {
            log.rating = DailyLog.clampRating(rating)
        }
        log.fullTime = DateKeys.isFullTimeDay(dateKey)
        if dateKey == todayKey, plansItself(dateKey) { log.plan = automaticPlan(for: dateKey) }
        return log
    }

    func previousDayPlan(for dateKey: String) -> String {
        let previous = DateKeys.addDays(dateKey, -1)
        return (data.logs[previous]?.nextDayPlan ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func openDay(_ dateKey: String) {
        selectedTab = .daily
        changeDate(to: dateKey)
    }

    func changeDate(to next: String) {
        flushPendingLogSave()
        selectedDateKey = next
    }

    func shiftDate(_ delta: Int) {
        changeDate(to: DateKeys.addDays(selectedDateKey, delta))
    }

    func goToToday() {
        changeDate(to: todayKey)
    }

    func toggleHabit(_ habitId: String, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        if session?.riteId == habitId, session?.dateKey == key { endSession() }
        mutateLog(dateKey: key, immediate: true) { log in
            if log.completedHabitIds.contains(habitId) {
                log.completedHabitIds.removeAll { $0 == habitId }
            } else {
                log.completedHabitIds.append(habitId)
            }
        }
        registerUndo("Rite", on: key) { $0.toggleHabit(habitId, dateKey: key) }
    }

    func setHighlight(_ text: String, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        mutateLog(dateKey: key, immediate: false) { log in
            log.highlight = text
        }
    }

    /// Pass nil to clear the rating.
    func setRating(_ rating: Int?, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        let previous = log(for: key).rating
        mutateLog(dateKey: key, immediate: true) { log in
            log.rating = rating.map(DailyLog.clampRating)
        }
        registerUndo("Rating", on: key) { $0.setRating(previous, dateKey: key) }
    }

    func setRest(_ rest: Bool, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        let previous = log(for: key).rest
        if rest, session?.dateKey == key { endSession() }
        mutateLog(dateKey: key, immediate: true) { log in
            log.rest = rest
        }
        registerUndo("Rest Day", on: key) { $0.setRest(previous, dateKey: key) }
    }

    /// Pass nil to go back to an unplanned day.
    func setPlan(_ plan: DayPlan?, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        let previous = log(for: key).plan
        guard plan != previous else { return }
        mutateLog(dateKey: key, immediate: true) { $0.plan = plan }
        registerUndo("Plan Change", on: key) { $0.setPlan(previous, dateKey: key) }
    }

    // MARK: Routines

    /// Ticks everything still open in a routine, as one change and one undo.
    func completeRoutine(_ phase: DayPhase, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        let done = Set(log(for: key).completedHabitIds)
        setRites(routines.steps(phase).map(\.id).filter { !done.contains($0) }, done: true, dateKey: key)
    }

    private func setRites(_ ids: [String], done: Bool, dateKey key: String) {
        guard !ids.isEmpty else { return }
        if let session, session.dateKey == key, ids.contains(session.riteId) { endSession() }
        mutateLog(dateKey: key, immediate: true) { log in
            log.completedHabitIds.removeAll(where: ids.contains)
            if done { log.completedHabitIds += ids }
        }
        registerUndo("Routine", on: key) { $0.setRites(ids, done: !done, dateKey: key) }
    }

    /// Adds or drops a routine step.
    func setEssential(_ id: String, _ isOn: Bool, in phase: DayPhase? = nil) {
        guard let rite = RiteCatalog.rite(id: id), !rite.negative, essentials.contains(id) != isOn else { return }
        var next = routines
        if isOn { next.add(rite, to: phase) } else { next.remove(id) }
        setRoutines(next)
    }

    func moveStep(_ id: String, up: Bool) {
        var next = routines
        next.move(id, up: up)
        setRoutines(next)
    }

    /// Pass nil for the standard routines.
    func setRoutines(_ next: Routines?) {
        // Older versions of the app read the plain list.
        applyRoutines(next, basics: next?.all)
    }

    private func applyRoutines(_ next: Routines?, basics: [String]?) {
        let previous = data.routines, previousBasics = data.essentialIds, before = essentials
        guard next != previous || basics != previousBasics else { return }
        data.routines = next
        data.essentialIds = basics
        let after = essentials
        // Today follows along. What is done stays counted.
        if var plan = data.logs[todayKey]?.activePlan {
            let done = Set(log(for: todayKey).completedHabitIds)
            plan.riteIds.removeAll { before.contains($0) && !after.contains($0) && !done.contains($0) }
            plan.riteIds += routines.all.filter { !plan.riteIds.contains($0) }
            plan.bonusIds.removeAll(where: after.contains)
            if plan.size >= DayPlan.minimumRites { data.logs[todayKey]?.plan = plan }
        }
        persist()
        registerQuietUndo("Routine Change") { $0.applyRoutines(previous, basics: previousBasics) }
    }

    /// The plan a day gets by itself, so nothing has to be answered first.
    func automaticPlan(for dateKey: String) -> DayPlan {
        PlanMaker.automatic(
            basics: routines.all,
            due: PursuitGuide.due(pursuits, on: dateKey, logs: data.logs),
            done: PursuitGuide.tasks(pursuits).filter { $0.step.isDone(in: data.logs[dateKey]) },
            hour: dateKey == todayKey ? Calendar.current.component(.hour, from: now) : 12, sleep: sleep
        )
    }

    /// Only today and last night: older days keep the score they had.
    private func plansItself(_ dateKey: String) -> Bool {
        (dateKey == todayKey || dateKey == DateKeys.addDays(todayKey, -1)) && data.logs[dateKey]?.activePlan == nil && !routines.all.isEmpty
    }

    // MARK: Strength, week and sleep

    /// Every rite ever kept, and how well it holds today.
    var strengths: [String: HabitStrength] {
        if let cached = strengthCache, cached.day == todayKey { return cached.values }
        let values = HabitStrength.all(on: todayKey, logs: data.logs)
        strengthCache = (todayKey, values)
        return values
    }

    var automaticIds: Set<String> { Set(data.automaticIds ?? []) }
    /// The routine steps still worth attention.
    var focus: Set<String> { HabitStrength.focus(routines.all, automatic: automaticIds, strengths: strengths) }

    func setAutomatic(_ id: String, _ isOn: Bool) {
        guard automaticIds.contains(id) != isOn else { return }
        data.automaticIds = isOn ? (data.automaticIds ?? []) + [id] : (data.automaticIds ?? []).filter { $0 != id }
        persist()
        registerQuietUndo("Habit") { $0.setAutomatic(id, !isOn) }
    }

    /// Days a routine was missed before today, if this is a comeback.
    func gap(_ phase: DayPhase) -> Int? { HabitStrength.gap(routines[phase], on: todayKey, logs: data.logs) }

    func setWeekly(_ targets: [WeeklyTarget]) {
        let previous = weekly
        guard targets != previous else { return }
        data.weekly = targets
        persist()
        registerQuietUndo("Weekly Target") { $0.setWeekly(previous) }
    }

    /// Days in that week the rite was kept.
    func weekCount(rite id: String, on dateKey: String) -> Int {
        PursuitGuide.week(of: dateKey).filter { data.logs[$0]?.completedHabitIds.contains(id) == true }.count
    }

    func setSleep(_ window: SleepWindow) {
        guard window != sleep else { return }
        data.sleep = window
        scheduleDebouncedSave()
    }

    /// Minutes after midnight, by the store's clock.
    var minutesNow: Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: now)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    func planContext(for dateKey: String) -> PlanMaker.Context {
        var recent: [String: Int] = [:]
        for offset in 1...14 {
            for id in Set(data.logs[DateKeys.addDays(dateKey, -offset)]?.completedHabitIds ?? []) { recent[id, default: 0] += 1 }
        }
        return PlanMaker.Context(
            phase: autoPhase,
            hour: Calendar.current.component(.hour, from: now),
            completed: Set(log(for: dateKey).completedHabitIds),
            recent: recent,
            known: Set(data.logs.values.flatMap(\.completedHabitIds)),
            essentials: essentials,
            pursuitsDue: PursuitGuide.due(pursuits, on: dateKey, logs: data.logs),
            pursuitsDone: PursuitGuide.tasks(pursuits).filter { $0.step.isDone(in: data.logs[dateKey]) },
            sleep: sleep
        )
    }

    // MARK: Pursuits

    var activePursuits: [Pursuit] { pursuits.filter { $0.status == .active } }
    func pursuit(_ id: String?) -> Pursuit? { pursuits.first { $0.id == id } }

    /// Any step by its id, from active pursuits or not.
    func pursuitTask(_ id: String?) -> PursuitTask? {
        for pursuit in pursuits { if let step = pursuit.steps.first(where: { $0.id == id }) { return PursuitTask(pursuit: pursuit, step: step) } }
        return nil
    }

    /// The active step a rite counts for.
    func activeTask(forRite id: String) -> PursuitTask? { PursuitGuide.tasks(pursuits).first { $0.step.riteId == id } }

    /// Pursuit steps in a plan that are not rites.
    func pursuitTasks(in plan: DayPlan?) -> [PursuitTask] { (plan?.goalStepIds ?? []).compactMap { pursuitTask($0) } }

    /// What a day's plan holds for pursuits: their own steps, and rites that are a step. Basics stay basics.
    func pursuitTasks(forDay plan: DayPlan) -> [PursuitTask] {
        pursuitTasks(in: plan) + plan.rites.filter { !essentials.contains($0.id) }.compactMap { activeTask(forRite: $0.id) }
    }

    /// "2 of 3 this week"
    func weekLine(_ step: PursuitStep) -> String { "\(weekCount(step)) of \(step.perWeek) this week" }

    func run(_ step: PursuitStep, of pursuit: Pursuit) -> (weeks: Int, hasSpare: Bool) {
        PursuitGuide.run(step, since: pursuit.createdOn, on: todayKey, logs: data.logs)
    }

    func weekCount(_ step: PursuitStep, on dateKey: String? = nil) -> Int {
        PursuitGuide.count(step, weekOf: dateKey ?? todayKey, logs: data.logs)
    }

    /// Over the limit, a new pursuit waits under "Paused". Returns its id.
    @discardableResult
    func addPursuit(_ pursuit: Pursuit, at index: Int? = nil) -> String {
        var pursuit = pursuit
        if pursuit.status == .active, activePursuits.count >= Pursuit.activeLimit { pursuit.status = .paused }
        data.pursuits.insert(pursuit, at: min(index ?? data.pursuits.count, data.pursuits.count))
        persist()
        registerQuietUndo("New Pursuit") { $0.deletePursuit(pursuit.id) }
        return pursuit.id
    }

    func deletePursuit(_ id: String) {
        guard let index = data.pursuits.firstIndex(where: { $0.id == id }) else { return }
        let pursuit = data.pursuits.remove(at: index)
        persist()
        registerQuietUndo("Delete Pursuit") { $0.addPursuit(pursuit, at: index) }
        tidyTodaysPursuits()
    }

    /// Changes one part of a pursuit. Without an undo name it is typing: saved after a pause.
    func editPursuit<Value: Equatable>(_ id: String, _ part: WritableKeyPath<Pursuit, Value>, to value: Value, undo name: String? = nil) {
        guard let index = data.pursuits.firstIndex(where: { $0.id == id }) else { return }
        let previous = data.pursuits[index][keyPath: part]
        guard previous != value else { return }
        data.pursuits[index][keyPath: part] = value
        guard let name else { scheduleDebouncedSave(); return }
        persist()
        registerQuietUndo(name) { $0.editPursuit(id, part, to: previous, undo: name) }
        tidyTodaysPursuits()
    }

    func addNote(_ text: String, to id: String) {
        guard let pursuit = pursuit(id) else { return }
        editPursuit(id, \.notes, to: [PursuitNote(date: todayKey, text: text)] + pursuit.notes, undo: "New Note")
    }

    func openPursuit(_ id: String) {
        openPursuitId = id
        selectedTab = .pursuits
    }

    func setPursuitStatus(_ id: String, _ status: PursuitStatus) {
        if status == .active, pursuit(id)?.status != .active, activePursuits.count >= Pursuit.activeLimit { return }
        editPursuit(id, \.status, to: status, undo: "Pursuit Change")
    }

    func togglePursuitStep(_ step: PursuitStep, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        let log = log(for: key)
        // A step that is a rite is ticked as the rite, so its stats and combos count too.
        if let rite = step.rite, !log.goalStepIds.contains(step.id) {
            toggleHabit(rite.id, dateKey: key)
            return
        }
        if let rite = step.rite, log.completedHabitIds.contains(rite.id) { toggleHabit(rite.id, dateKey: key) }
        mutateLog(dateKey: key, immediate: true) { log in
            if log.goalStepIds.contains(step.id) {
                log.goalStepIds.removeAll { $0 == step.id }
            } else {
                log.goalStepIds.append(step.id)
            }
        }
        registerUndo("Pursuit Step", on: key) { $0.togglePursuitStep(PursuitStep(id: step.id, title: step.title), dateKey: key) }
    }

    func isInTodaysPlan(_ step: PursuitStep) -> Bool {
        guard let plan = displayLog(for: todayKey).activePlan else { return false }
        return plan.goalStepIds.contains(step.id) || step.riteId.map(plan.riteIds.contains) == true
    }

    func addToToday(_ step: PursuitStep) {
        guard var plan = displayLog(for: todayKey).activePlan, !isInTodaysPlan(step) else { return }
        if let rite = step.rite {
            plan.riteIds.append(rite.id)
            plan.bonusIds.removeAll { $0 == rite.id }
        } else {
            plan.goalStepIds.append(step.id)
        }
        setPlan(plan, dateKey: todayKey)
    }

    /// Steps that were deleted, paused or became a rite must not stay open in today's plan.
    private func tidyTodaysPursuits() {
        let today = log(for: todayKey)
        guard var plan = today.plan, !plan.goalStepIds.isEmpty else { return }
        for id in plan.goalStepIds {
            let task = pursuitTask(id)
            if let task, today.goalStepIds.contains(id) || (task.step.riteId == nil && task.pursuit.status == .active) { continue }
            plan.goalStepIds.removeAll { $0 == id }
            plan.setAsideIds.removeAll { $0 == id }
            if let rite = task?.step.rite, task?.pursuit.status == .active, !plan.riteIds.contains(rite.id) {
                plan.riteIds.append(rite.id)
                plan.bonusIds.removeAll { $0 == rite.id }
            }
        }
        setPlan(plan, dateKey: todayKey)
    }

    /// Unlike a day's undo, this one stays where the user is.
    private func registerQuietUndo(_ name: String, _ action: @escaping @MainActor (TrackerStore) -> Void) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { store in MainActor.assumeIsolated { action(store) } }
        undoManager.setActionName(name)
    }

    // MARK: Guided sessions

    func startSession(_ rite: Rite) {
        session = RiteSession(riteId: rite.id, dateKey: todayKey)
        // The session lives on today's page, wherever it was started.
        openDay(todayKey)
    }

    func moveSession(by offset: Int) {
        guard let current = session, let rite = RiteCatalog.rite(id: current.riteId) else { return }
        session?.step = min(max(0, current.step + offset), max(0, rite.guide.steps.count - 1))
    }

    func endSession() { session = nil }

    func setNextDayPlan(_ text: String, dateKey: String? = nil) {
        let key = dateKey ?? selectedDateKey
        mutateLog(dateKey: key, immediate: false) { log in
            log.nextDayPlan = text
        }
    }

    func exportTracker() {
        flushPendingLogSave()
        let snapshot = normalize(data)
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "refresh-tracker.json"
        panel.allowedContentTypes = [.json]
        panel.begin { response in
            guard response == .OK, let dest = panel.url else { return }
            do {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let payload = try encoder.encode(snapshot)
                try payload.write(to: dest, options: .atomic)
            } catch {
                NSLog("reFresh: failed to export tracker.json: \(error)")
            }
        }
    }

    func saveHabits(_ habits: [Habit]) {
        data.habits = RiteCatalog.habits
        persist()
    }

    func saveTodos(_ todos: [TodoItem], tags: [TodoTag]? = nil) {
        let normalizedTags = TodoTags.normalizeTodoTags(tags ?? data.todoTags)
        data.todoTags = normalizedTags
        data.todos = TodoTags.stripTodoTagIds(Todos.normalizeTodos(todos), tags: normalizedTags)
        persist()
    }

    func saveCalendarSources(_ sources: [CalendarSource]) {
        data.calendarSources = CalendarSources.normalize(sources)
        persist()
    }

    func openTodoTabForToday() {
        selectedTab = .todos
        todoNavigateDateKey = todayKey
    }

    func flushPendingLogSave() {
        guard highlightWorkItem != nil else { return }
        persist()
    }

    /// Blocks until everything typed so far is on disk. Used when quitting.
    func flushBeforeQuit() {
        flushPendingLogSave()
        ioQueue.sync {}
    }

    func refreshToday() {
        let next = DateKeys.currentDayKey()
        guard next != todayKey else { return }
        // A window left open overnight should land on the new day, not keep logging to the old one.
        let wasOnToday = selectedDateKey == todayKey
        todayKey = next
        refreshBackup()
        phaseOverride = nil
        planning = false
        if wasOnToday { changeDate(to: next) }
        if Features.todoCalendar { todoNavigateDateKey = next }
    }

    /// Undoing calls the same setter again, which registers the redo.
    private func registerUndo(_ name: String, on dateKey: String, _ action: @escaping @MainActor (TrackerStore) -> Void) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { store in
            MainActor.assumeIsolated {
                // Show the day being changed instead of editing it out of sight.
                if store.selectedDateKey != dateKey { store.openDay(dateKey) }
                action(store)
            }
        }
        undoManager.setActionName(name)
    }

    private func mutateLog(dateKey: String, immediate: Bool, update: (inout DailyLog) -> Void) {
        // Start from the stored log, not the display one: it still holds retired Simply
        // habit IDs that must survive an edit.
        let plan = plansItself(dateKey) ? automaticPlan(for: dateKey) : nil
        var log = self.log(for: dateKey)
        let before = log
        update(&log)
        // The first tick settles what the day is measured by.
        if let plan, log.plan == nil, before.plan == nil, log.completedHabitIds != before.completedHabitIds || log.goalStepIds != before.goalStepIds { log.plan = plan }
        log.date = dateKey
        if let rating = log.rating {
            log.rating = DailyLog.clampRating(rating)
        }
        log.fullTime = DateKeys.isFullTimeDay(dateKey)
        data.logs[dateKey] = log
        if immediate {
            persist()
        } else {
            scheduleDebouncedSave()
        }
    }

    private func scheduleDebouncedSave() {
        highlightWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.persist()
            }
        }
        highlightWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: item)
    }

    private func persist() {
        guard loaded else { return }
        highlightWorkItem?.cancel()
        highlightWorkItem = nil
        let snapshot = normalize(data)
        ioQueue.async { [weak self, fileURL, tempURL] in
            var failure: String?
            do {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let payload = try encoder.encode(snapshot)
                try payload.write(to: tempURL, options: [])
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    _ = try FileManager.default.replaceItemAt(fileURL, withItemAt: tempURL)
                } else {
                    try FileManager.default.moveItem(at: tempURL, to: fileURL)
                }
            } catch {
                try? FileManager.default.removeItem(at: tempURL)
                NSLog("reFresh: failed to save tracker.json: \(error)")
                failure = "Your last change could not be saved: \(error.localizedDescription)"
            }
            DispatchQueue.main.async {
                if let failure { self?.storageWarning = failure }
            }
        }
    }

    /// The app can stay open for weeks, so the backup also rolls over with the day.
    private func refreshBackup() {
        flushPendingLogSave()
        ioQueue.async { [fileURL, backupURL] in
            guard Self.decode(fileURL) != nil, let raw = try? Data(contentsOf: fileURL) else { return }
            try? raw.write(to: backupURL, options: .atomic)
        }
    }

    private func loadFromDisk() {
        ioQueue.async { [weak self, fileURL, backupURL, importsLegacyData] in
            let fm = FileManager.default
            var warning: String?
            var loaded: TrackerData?

            if fm.fileExists(atPath: fileURL.path) {
                loaded = Self.decode(fileURL)
                if loaded != nil {
                    // Last known good copy, refreshed on every clean launch.
                    if let raw = try? Data(contentsOf: fileURL) { try? raw.write(to: backupURL, options: .atomic) }
                } else {
                    // Never save over a file we could not read. Set it aside, then recover.
                    let stamp = Int(Date().timeIntervalSince1970)
                    let aside = fileURL.deletingLastPathComponent().appendingPathComponent("tracker.unreadable-\(stamp).json")
                    do {
                        try fm.moveItem(at: fileURL, to: aside)
                    } catch {
                        NSLog("reFresh: could not set aside unreadable tracker.json: \(error)")
                        DispatchQueue.main.async {
                            self?.storageWarning = "tracker.json could not be read or moved, so nothing will be saved. Check its permissions and reopen reFresh."
                        }
                        return
                    }
                    loaded = Self.decode(backupURL)
                    warning = loaded != nil
                        ? "tracker.json could not be read. Restored the copy from your last launch and kept the old file as \(aside.lastPathComponent)."
                        : "tracker.json could not be read. It was kept as \(aside.lastPathComponent)."
                }
            }
            let legacy = { importsLegacyData ? Self.migrateFromSimply() ?? Self.migrateFromWebApp() : nil }
            let result = loaded ?? legacy() ?? .empty
            DispatchQueue.main.async {
                guard let self else { return }
                self.data = self.normalize(result)
                self.loaded = true
                self.storageWarning = warning
                if !FileManager.default.fileExists(atPath: self.fileURL.path) { self.persist() }
            }
        }
    }

    nonisolated private static func decode(_ url: URL) -> TrackerData? {
        guard let raw = try? Data(contentsOf: url), !raw.isEmpty else { return nil }
        return try? JSONDecoder().decode(TrackerData.self, from: raw)
    }

    nonisolated private static func migrateFromSimply() -> TrackerData? {
        let candidate = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Application Support/simply/tracker.json")
        return decode(candidate)
    }

    nonisolated private static func migrateFromWebApp() -> TrackerData? {
        let candidate = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Desktop/ultimate-program/data/tracker.json")
        return decode(candidate)
    }

    private func normalize(_ raw: TrackerData) -> TrackerData {
        var next = raw
        next.habits = RiteCatalog.habits
        next.todoTags = TodoTags.normalizeTodoTags(raw.todoTags)
        next.todos = TodoTags.stripTodoTagIds(Todos.normalizeTodos(raw.todos), tags: next.todoTags)
        next.calendarSources = CalendarSources.normalize(raw.calendarSources)
        var logs: [String: DailyLog] = [:]
        for (key, log) in raw.logs {
            var copy = log
            copy.date = key
            if let rating = log.rating {
                copy.rating = DailyLog.clampRating(rating)
            }
            copy.fullTime = DateKeys.isFullTimeDay(key)
            copy.nextDayPlan = log.nextDayPlan
            logs[key] = copy
        }
        next.logs = logs
        return next
    }

    private func startClock() {
        clockTimer?.invalidate()
        clockTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.now = DateKeys.now
                self?.refreshToday()
            }
        }
        clockTimer?.tolerance = 2
    }

    private func startTodayTracking() {
        scheduleRollover()
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refreshToday() }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.flushBeforeQuit() }
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refreshToday() }
        }
    }

    private func scheduleRollover() {
        rolloverTimer?.invalidate()
        let interval = DateKeys.secondsUntilNextDay()
        rolloverTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.refreshToday()
                self?.scheduleRollover()
            }
        }
        rolloverTimer?.tolerance = 1
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case daily, pursuits, habits, insights, todos
    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: return "Sanctum"
        case .pursuits: return "Pursuits"
        case .habits: return "Codex"
        case .insights: return "Insights"
        case .todos: return "To-Do/Calendar"
        }
    }

    var systemImage: String {
        switch self {
        case .daily: return "calendar"
        case .pursuits: return "flag"
        case .habits: return "list.bullet.rectangle"
        case .insights: return "chart.bar"
        case .todos: return "checklist"
        }
    }
}
