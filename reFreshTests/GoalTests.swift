import XCTest

@MainActor
final class GoalTests: XCTestCase {
    // 2026-12-28 is a Monday.
    private let monday = "2026-12-28"
    private let jump = GoalStep(id: "jump", title: "Jump training", perWeek: 2, needsRest: true)
    private let legs = GoalStep(id: "legs", title: "Leg strength", perWeek: 1, needsRest: true)
    private let music = GoalStep(id: "music", title: "Practice", perWeek: 4, riteId: "rite.music")
    private let reach = GoalStep(id: "reach", title: "Reach out", perWeek: 1)

    private func goal(_ id: String, _ steps: [GoalStep], _ status: GoalStatus = .active) -> Goal {
        Goal(id: id, title: id, status: status, createdOn: monday, steps: steps)
    }
    private var both: [Goal] { [goal("dunk", [jump, legs]), goal("band", [music, reach])] }
    private func logs(_ days: [String: DailyLog]) -> [String: DailyLog] { days }
    private func context(_ goals: [Goal], on key: String, _ logs: [String: DailyLog] = [:], hour: Int = 13) -> PlanMaker.Context {
        PlanMaker.Context(phase: hour >= 20 ? .night : .day, hour: hour, completed: Set(logs[key]?.completedHabitIds ?? []),
                          goalsDue: GoalGuide.due(goals, on: key, logs: logs),
                          goalsDone: GoalGuide.tasks(goals).filter { $0.step.isDone(in: logs[key]) })
    }
    private func suggest(_ context: PlanMaker.Context, _ level: DayLevel = .middle) -> PlanMaker.Suggestion {
        PlanMaker.suggest(DayPlan(sleep: level, energy: level, aims: [.fog], riteIds: []), context: context)
    }

    func testWeeksRunMondayToSundayAndCountDays() {
        XCTAssertEqual(GoalGuide.weekStart(monday), monday)
        XCTAssertEqual(GoalGuide.weekStart("2027-01-03"), monday)
        XCTAssertEqual(GoalGuide.weekStart("2027-01-04"), "2027-01-04")
        let logs = [
            "2026-12-27": DailyLog(date: "2026-12-27", completedHabitIds: ["rite.music"]),
            monday: DailyLog(date: monday, completedHabitIds: ["rite.music"], goalStepIds: ["music"]),
            "2026-12-30": DailyLog(date: "2026-12-30", completedHabitIds: ["rite.music"]),
        ]
        XCTAssertEqual(GoalGuide.count(music, weekOf: "2026-12-31", logs: logs), 2)
    }

    func testHardStepsNeverFollowEachOther() {
        let done = [monday: DailyLog(date: monday, goalStepIds: ["jump"])]
        XCTAssertFalse(GoalGuide.due(both, on: "2026-12-29", logs: done).contains { $0.step.needsRest })
        XCTAssertFalse(GoalGuide.due(both, on: monday, logs: done).contains { $0.step.needsRest })
        XCTAssertTrue(GoalGuide.due(both, on: "2026-12-30", logs: done).contains { $0.id == "jump" })
        let picked = GoalGuide.pick(GoalGuide.due([goal("dunk", [jump, legs])], on: monday, logs: [:]), limit: 2, gentle: false, hour: 13)
        XCTAssertEqual(picked.count, 1)
    }

    func testMetTargetsAndPausedGoalsAreLeftAlone() {
        let done = [monday: DailyLog(date: monday, goalStepIds: ["reach"])]
        XCTAssertFalse(GoalGuide.due(both, on: "2026-12-30", logs: done).contains { $0.id == "reach" })
        XCTAssertTrue(GoalGuide.due([goal("band", [music, reach], .later)], on: monday, logs: [:]).isEmpty)
    }

    func testAPlanHoldsOneStepFromEachGoal() {
        let plain = suggest(context([], on: monday)), withGoals = suggest(context(both, on: monday))
        XCTAssertEqual(withGoals.goalSteps, ["jump"])
        XCTAssertTrue(withGoals.rites.contains("rite.music"))
        // The linked rite takes a priority's place, so the plan grows by the one step only.
        XCTAssertEqual(withGoals.rites.count, plain.rites.count)
        XCTAssertFalse(withGoals.rites.compactMap(RiteCatalog.rite).contains { $0.guide.kind == .workout })
        XCTAssertEqual(plain.goalSteps, [])
    }

    func testRoughDaysAndEveningsLeaveOutHardSteps() {
        XCTAssertEqual(suggest(context(both, on: monday), .low).goalSteps, ["reach"])
        XCTAssertFalse(suggest(context(both, on: monday, hour: 21)).goalSteps.contains("jump"))
        XCTAssertEqual(suggest(context(both, on: monday, hour: 23)).goalSteps, [])
    }

    func testStepsDoneTodayUseUpTheDaysTwo() {
        let done = [monday: DailyLog(date: monday, completedHabitIds: ["rite.music"], goalStepIds: ["jump"])]
        let plan = suggest(context(both, on: monday, done))
        XCTAssertEqual(plan.goalSteps, ["jump"])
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

    func testTheGuideOffersGoalsAfterTheBasics() {
        let task = GoalTask(goal: both[0], step: jump)
        func step(_ rites: [String], done: [String] = [], aside: [String] = [], steps: [String] = [], phase: DayPhase = .day, hour: Int = 13) -> DayGuide.Step? {
            DayGuide.step(log: DailyLog(date: monday, completedHabitIds: done, plan: DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: rites, setAsideIds: aside, goalStepIds: ["jump"]), goalStepIds: steps),
                          phase: phase, hour: hour, goals: [task])
        }
        guard case let .next(rite, _)? = step(["rite.meal", "rite.walk"]) else { return XCTFail("basics first") }
        XCTAssertEqual(rite.id, "rite.meal")
        XCTAssertEqual(step(["rite.meal", "rite.walk"], done: ["rite.meal"]), .goal(task))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], aside: ["jump"]), .setAside(1))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], phase: .night, hour: 21), .closed(1))
        XCTAssertEqual(step(["rite.walk"], done: ["rite.walk"], steps: ["jump"]), .complete)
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

    func testGoalsAreSavedAndDeletingOneCleansTodayAndUndoes() async throws {
        try await withStore { store, undo, saved in
            undo.beginUndoGrouping()
            store.addGoal(both[0])
            store.setPlan(DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: ["rite.walk"], goalStepIds: ["jump"]), dateKey: store.todayKey)
            store.addNote("Touched the net", to: "dunk")
            undo.endUndoGrouping()
            XCTAssertEqual(try saved().goals, store.goals)
            XCTAssertEqual(store.goals.first?.notes.first?.text, "Touched the net")

            undo.beginUndoGrouping()
            store.deleteGoal("dunk")
            undo.endUndoGrouping()
            XCTAssertEqual(store.log(for: store.todayKey).plan?.goalStepIds, [])
            undo.undo()
            XCTAssertEqual(store.goals.first?.notes.count, 1)
            XCTAssertEqual(store.log(for: store.todayKey).plan?.goalStepIds, ["jump"])
        }
    }

    func testALinkedStepTicksItsRite() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            store.addGoal(both[1])
            store.toggleGoalStep(music, dateKey: store.todayKey)
            XCTAssertEqual(store.log(for: store.todayKey).completedHabitIds, ["rite.music"])
            XCTAssertEqual(store.weekCount(music), 1)
            store.toggleGoalStep(music, dateKey: store.todayKey)
            XCTAssertEqual(store.weekCount(music), 0)
        }
    }

    func testTheDayListsBothKindsOfSteps() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            for goal in both { store.addGoal(goal) }
            let plan = DayPlan(sleep: .middle, energy: .middle, aims: [], riteIds: ["rite.walk", "rite.music"], goalStepIds: ["jump"])
            XCTAssertEqual(store.goalTasks(in: plan).map(\.id), ["jump"])
            XCTAssertEqual(store.goalTasks(forDay: plan).map(\.id), ["jump", "music"])
        }
    }

    func testOnlyThreeGoalsAreActive() async throws {
        try await withStore { store, undo, _ in
            undo.beginUndoGrouping()
            defer { undo.endUndoGrouping() }
            for id in ["a", "b", "c", "d"] { store.addGoal(goal(id, [])) }
            XCTAssertEqual(store.goal("d")?.status, .later)
            store.setGoalStatus("d", .active)
            XCTAssertEqual(store.goal("d")?.status, .later)
            store.setGoalStatus("a", .reached)
            store.setGoalStatus("d", .active)
            XCTAssertEqual(store.activeGoals.map(\.id), ["b", "c", "d"])
        }
    }

    func testOldTrackersOpenWithoutGoals() throws {
        let data = try JSONDecoder().decode(TrackerData.self, from: Data(#"{"logs":{"2026-05-24":{"date":"2026-05-24","completedHabitIds":["rite.walk"]}}}"#.utf8))
        XCTAssertEqual(data.goals, [])
        XCTAssertEqual(data.logs["2026-05-24"]?.goalStepIds, [])
    }

    func testMeasuresKeepOneNumberADayInOrder() {
        var measure = GoalMeasure(name: "Dunks")
        measure.log(3, on: "2026-12-29"); measure.log(1, on: monday); measure.log(4, on: "2026-12-29")
        XCTAssertEqual(measure.entries.map(\.value), [1, 4])
    }
}
