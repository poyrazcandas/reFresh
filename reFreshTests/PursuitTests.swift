import XCTest

@MainActor
final class PursuitTests: XCTestCase {
    // 2026-12-28 is a Monday.
    private let monday = "2026-12-28"
    private let jump = PursuitStep(id: "jump", title: "Jump training", perWeek: 2, needsRest: true)
    private let legs = PursuitStep(id: "legs", title: "Leg strength", perWeek: 1, needsRest: true)
    private let music = PursuitStep(id: "music", title: "Practice", perWeek: 4, riteId: "rite.music")
    private let reach = PursuitStep(id: "reach", title: "Reach out", perWeek: 1)

    private func pursuit(_ id: String, _ steps: [PursuitStep], _ status: PursuitStatus = .active) -> Pursuit {
        Pursuit(id: id, title: id, status: status, createdOn: monday, steps: steps)
    }
    private var both: [Pursuit] { [pursuit("dunk", [jump, legs]), pursuit("band", [music, reach])] }
    private func logs(_ days: [String: DailyLog]) -> [String: DailyLog] { days }
    private func context(_ pursuits: [Pursuit], on key: String, _ logs: [String: DailyLog] = [:], hour: Int = 13) -> PlanMaker.Context {
        PlanMaker.Context(phase: hour >= 20 ? .night : .day, hour: hour, completed: Set(logs[key]?.completedHabitIds ?? []),
                          pursuitsDue: PursuitGuide.due(pursuits, on: key, logs: logs),
                          pursuitsDone: PursuitGuide.tasks(pursuits).filter { $0.step.isDone(in: logs[key]) })
    }
    private func suggest(_ context: PlanMaker.Context, _ level: DayLevel = .middle) -> PlanMaker.Suggestion {
        PlanMaker.suggest(DayPlan(sleep: level, energy: level, aims: [.fog], riteIds: []), context: context)
    }

    func testWeeksRunMondayToSundayAndCountDays() {
        XCTAssertEqual(PursuitGuide.weekStart(monday), monday)
        XCTAssertEqual(PursuitGuide.weekStart("2027-01-03"), monday)
        XCTAssertEqual(PursuitGuide.weekStart("2027-01-04"), "2027-01-04")
        let logs = [
            "2026-12-27": DailyLog(date: "2026-12-27", completedHabitIds: ["rite.music"]),
            monday: DailyLog(date: monday, completedHabitIds: ["rite.music"], goalStepIds: ["music"]),
            "2026-12-30": DailyLog(date: "2026-12-30", completedHabitIds: ["rite.music"]),
        ]
        XCTAssertEqual(PursuitGuide.count(music, weekOf: "2026-12-31", logs: logs), 2)
    }

    func testHardStepsNeverFollowEachOther() {
        let done = [monday: DailyLog(date: monday, goalStepIds: ["jump"])]
        XCTAssertFalse(PursuitGuide.due(both, on: "2026-12-29", logs: done).contains { $0.step.needsRest })
        XCTAssertFalse(PursuitGuide.due(both, on: monday, logs: done).contains { $0.step.needsRest })
        XCTAssertTrue(PursuitGuide.due(both, on: "2026-12-30", logs: done).contains { $0.id == "jump" })
        let picked = PursuitGuide.pick(PursuitGuide.due([pursuit("dunk", [jump, legs])], on: monday, logs: [:]), limit: 2, gentle: false, hour: 13)
        XCTAssertEqual(picked.count, 1)
    }

    func testMetTargetsAndPausedPursuitsAreLeftAlone() {
        let done = [monday: DailyLog(date: monday, goalStepIds: ["reach"])]
        XCTAssertFalse(PursuitGuide.due(both, on: "2026-12-30", logs: done).contains { $0.id == "reach" })
        XCTAssertTrue(PursuitGuide.due([pursuit("band", [music, reach], .paused)], on: monday, logs: [:]).isEmpty)
    }

    func testAPlanHoldsOneStepFromEachPursuit() {
        let plain = suggest(context([], on: monday)), withPursuits = suggest(context(both, on: monday))
        XCTAssertEqual(withPursuits.pursuitSteps, ["jump"])
        XCTAssertTrue(withPursuits.rites.contains("rite.music"))
        // The linked rite takes a priority's place, so the plan grows by the one step only.
        XCTAssertEqual(withPursuits.rites.count, plain.rites.count)
        XCTAssertFalse(withPursuits.rites.compactMap(RiteCatalog.rite).contains { $0.guide.kind == .workout })
        XCTAssertEqual(plain.pursuitSteps, [])
    }

    func testRoughDaysAndEveningsLeaveOutHardSteps() {
        XCTAssertEqual(suggest(context(both, on: monday), .low).pursuitSteps, ["reach"])
        XCTAssertFalse(suggest(context(both, on: monday, hour: 21)).pursuitSteps.contains("jump"))
        XCTAssertEqual(suggest(context(both, on: monday, hour: 23)).pursuitSteps, [])
    }

    func testStepsDoneTodayUseUpTheDaysTwo() {
        let done = [monday: DailyLog(date: monday, completedHabitIds: ["rite.music"], goalStepIds: ["jump"])]
        let plan = suggest(context(both, on: monday, done))
        XCTAssertEqual(plan.pursuitSteps, ["jump"])
        XCTAssertTrue(plan.rites.contains("rite.music"))
    }

    func testStepsCountTowardAFullDayAndDeletedOnesKeepOldScores() {
        var log = DailyLog(date: monday, completedHabitIds: ["rite.walk"],
                           plan: DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: ["rite.walk"], goalStepIds: ["gone"]))
        XCTAssertEqual(DailyProgress.readiness(log), 50)
        log.goalStepIds = ["gone", "unplanned"]
        XCTAssertEqual(DailyProgress.readiness(log), 100)
        XCTAssertTrue(DailyProgress.isFullDay(log))
    }

    func testTheGuideOffersPursuitsAfterTheBasics() {
        let task = PursuitTask(pursuit: both[0], step: jump)
        func step(_ rites: [String], done: [String] = [], aside: [String] = [], steps: [String] = [], phase: DayPhase = .day, hour: Int = 13) -> DayGuide.Step? {
            DayGuide.step(log: DailyLog(date: monday, completedHabitIds: done, plan: DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: rites, setAsideIds: aside, goalStepIds: ["jump"]), goalStepIds: steps),
                          phase: phase, hour: hour, pursuits: [task])
        }
        guard case let .next(rite, _)? = step(["rite.meal", "rite.walk"]) else { return XCTFail("basics first") }
        XCTAssertEqual(rite.id, "rite.meal")
        XCTAssertEqual(step(["rite.meal", "rite.walk"], done: ["rite.meal"]), .pursuit(task))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], aside: ["jump"]), .setAside(1))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], phase: .night, hour: 21), .closed(1))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], steps: ["jump"]), .complete)
    }

    func testChosenDaysComeFirstAndMissedOnesAreMadeUp() {
        // Tuesday and Thursday.
        let step = PursuitStep(id: "s", title: "S", perWeek: 2, days: [1, 3])
        let all = [pursuit("p", [step, reach])]
        func ids(_ key: String, _ done: [String] = []) -> [String] {
            PursuitGuide.due(all, on: key, logs: Dictionary(uniqueKeysWithValues: done.map { ($0, DailyLog(date: $0, goalStepIds: ["s"])) })).map(\.id)
        }
        XCTAssertEqual(ids(monday), ["reach"])
        XCTAssertEqual(ids("2026-12-29"), ["s", "reach"])
        XCTAssertTrue(ids("2026-12-30").contains("s"), "Tuesday was missed, so Wednesday can make up for it")
        XCTAssertFalse(ids("2026-12-30", ["2026-12-29"]).contains("s"))
    }

    func testPickingDaysSetsTheTarget() {
        var step = PursuitStep(title: "S", perWeek: 5)
        step.toggleDay(4); step.toggleDay(0)
        XCTAssertEqual(step.days, [0, 4])
        XCTAssertEqual(step.perWeek, 2)
        step.toggleDay(0); step.toggleDay(4)
        XCTAssertEqual(step.perWeek, 1)
    }

    func testOneShortWeekInFourKeepsTheRun() {
        let step = PursuitStep(id: "s", title: "S", perWeek: 1)
        func run(_ weeks: [Bool]) -> (weeks: Int, hasSpare: Bool) {
            let start = DateKeys.addDays(monday, -7 * weeks.count)
            var logs: [String: DailyLog] = [:]
            for (index, kept) in weeks.enumerated() where kept {
                let key = DateKeys.addDays(start, index * 7 + 2)
                logs[key] = DailyLog(date: key, goalStepIds: ["s"])
            }
            return PursuitGuide.run(step, since: start, on: "2026-12-30", logs: logs)
        }
        XCTAssertEqual(run([true, true]).weeks, 2)
        XCTAssertEqual(run([true, false, true]).weeks, 2)
        XCTAssertFalse(run([true, false, true]).hasSpare)
        XCTAssertEqual(run([true, false, false, true]).weeks, 1)
        XCTAssertEqual(run([true, false, true, true, true, false, true]).weeks, 5)
        XCTAssertTrue(run([true, false, true, true, true]).hasSpare)
        XCTAssertEqual(run([false, false]).weeks, 0)
    }

    func testReachingAGoalAsksForTheNextOne() {
        var basketball = Pursuit(title: "Basketball", createdOn: monday, goals: [Goal(id: "rim", title: "Rim", range: .short), Goal(id: "dunk", title: "Dunk", range: .medium)])
        XCTAssertEqual(basketball.nextGoal?.id, "rim")
        XCTAssertNil(basketball.needsNextGoal(on: monday))
        basketball.goals[0].reachedOn = monday
        XCTAssertEqual(basketball.nextGoal?.id, "dunk")
        XCTAssertEqual(basketball.needsNextGoal(on: "2026-12-30")?.id, "rim")
        XCTAssertNil(basketball.needsNextGoal(on: "2027-01-20"))
        basketball.goals.append(Goal(title: "Hang", range: .short))
        XCTAssertNil(basketball.needsNextGoal(on: "2026-12-30"))
    }

    /// A file exactly as the first version of the Goals tab wrote it.
    func testTheFirstVersionsGoalsBecomePursuits() throws {
        let json = #"{"logs":{},"goals":[{"id":"g","title":"Dunk","why":"Fun","range":"long","status":"active","createdOn":"2026-12-30","dueDate":"2027-12-30","milestones":[{"id":"m","title":"Rim","reachedOn":"2026-12-31"},{"id":"n","title":"Ball"}],"steps":[{"id":"s","title":"Jump","perWeek":2,"needsRest":true}],"notes":[{"id":"x","date":"2026-12-30","text":"Hi"}]},{"id":"r","title":"Old","status":"reached","createdOn":"2026-12-30"}]}"#
        let pursuits = try JSONDecoder().decode(TrackerData.self, from: Data(json.utf8)).pursuits
        XCTAssertEqual(pursuits[0].goals.map(\.title), ["Rim", "Ball"])
        XCTAssertEqual(pursuits[0].goals.map(\.range), [.long, .long])
        XCTAssertEqual(pursuits[0].goals.map(\.reachedOn), ["2026-12-31", nil])
        XCTAssertEqual(pursuits[0].goals.last?.dueDate, "2027-12-30")
        XCTAssertEqual(pursuits[0].steps.first?.needsRest, true)
        XCTAssertEqual(pursuits[0].notes.first?.text, "Hi")
        XCTAssertEqual(pursuits[1].status, .paused)
        XCTAssertEqual(try JSONDecoder().decode([Pursuit].self, from: JSONEncoder().encode(pursuits)), pursuits)
    }

    // MARK: Store

    private func withStore(_ body: (TrackerStore, UndoManager, () throws -> TrackerData) throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("reFreshTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = TrackerStore(directory: folder, importsLegacyData: false)
        for _ in 0..<200 where !store.loaded { try await Task.sleep(for: .milliseconds(10)) }
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        try body(store, undo) {
            store.flushBeforeQuit()
            return try JSONDecoder().decode(TrackerData.self, from: Data(contentsOf: folder.appendingPathComponent("tracker.json")))
        }
    }

    func testPursuitsAreSavedAndDeletingOneCleansTodayAndUndoes() async throws {
        try await withStore { store, undo, saved in
            undo.beginUndoGrouping()
            store.addPursuit(both[0])
            store.setPlan(DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: ["rite.walk"], goalStepIds: ["jump"]), dateKey: store.todayKey)
            store.addNote("Touched the net", to: "dunk")
            undo.endUndoGrouping()
            XCTAssertEqual(try saved().pursuits, store.pursuits)
            XCTAssertEqual(store.pursuits.first?.notes.first?.text, "Touched the net")

            undo.beginUndoGrouping()
            store.deletePursuit("dunk")
            undo.endUndoGrouping()
            XCTAssertEqual(store.log(for: store.todayKey).plan?.goalStepIds, [])
            undo.undo()
            XCTAssertEqual(store.pursuits.first?.notes.count, 1)
            XCTAssertEqual(store.log(for: store.todayKey).plan?.goalStepIds, ["jump"])
        }
    }

    func testALinkedStepTicksItsRite() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            store.addPursuit(both[1])
            store.togglePursuitStep(music, dateKey: store.todayKey)
            XCTAssertEqual(store.log(for: store.todayKey).completedHabitIds, ["rite.music"])
            XCTAssertEqual(store.weekCount(music), 1)
            store.togglePursuitStep(music, dateKey: store.todayKey)
            XCTAssertEqual(store.weekCount(music), 0)
        }
    }

    func testTheDayListsBothKindsOfSteps() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            for pursuit in both { store.addPursuit(pursuit) }
            let plan = DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: ["rite.walk", "rite.music"], goalStepIds: ["jump"])
            XCTAssertEqual(store.pursuitTasks(in: plan).map(\.id), ["jump"])
            XCTAssertEqual(store.pursuitTasks(forDay: plan).map(\.id), ["jump", "music"])
        }
    }

    func testOnlyThreePursuitsAreActive() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            for id in ["a", "b", "c", "d"] { store.addPursuit(pursuit(id, [])) }
            XCTAssertEqual(store.pursuit("d")?.status, .paused)
            store.setPursuitStatus("d", .active)
            XCTAssertEqual(store.pursuit("d")?.status, .paused)
            store.setPursuitStatus("a", .paused)
            store.setPursuitStatus("d", .active)
            XCTAssertEqual(store.activePursuits.map(\.id), ["b", "c", "d"])
        }
    }

    func testOldTrackersOpenWithoutPursuits() throws {
        let data = try JSONDecoder().decode(TrackerData.self, from: Data(#"{"logs":{"2026-05-24":{"date":"2026-05-24","completedHabitIds":["rite.walk"]}}}"#.utf8))
        XCTAssertEqual(data.pursuits, [])
        XCTAssertEqual(data.logs["2026-05-24"]?.goalStepIds, [])
    }

    func testMeasuresKeepOneNumberADayInOrder() {
        var measure = PursuitMeasure(name: "Dunks")
        measure.log(3, on: "2026-12-29"); measure.log(1, on: monday); measure.log(4, on: "2026-12-29")
        XCTAssertEqual(measure.entries.map(\.value), [1, 4])
    }
}
