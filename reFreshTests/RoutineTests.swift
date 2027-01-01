import XCTest

final class RoutineTests: XCTestCase {
    private let meditation = "0245dcd9-e641-4bca-9aa7-8f37b6d8da82"
    private let today = "2026-12-31"

    private func logs(_ id: String, daysAgo: [Int], rest: [Int] = []) -> [String: DailyLog] {
        var logs: [String: DailyLog] = [:]
        for offset in Set(daysAgo + rest) {
            let key = DateKeys.addDays(today, -offset)
            logs[key] = DailyLog(date: key, completedHabitIds: daysAgo.contains(offset) ? [id] : [], rest: rest.contains(offset))
        }
        return logs
    }

    private func strength(_ logs: [String: DailyLog]) -> HabitStrength { HabitStrength.all(on: today, logs: logs)[meditation] ?? .none }

    func testStandardRoutinesNameRealRites() {
        let all = Routines.standard.all
        XCTAssertEqual(all.count, 13)
        XCTAssertEqual(Set(all).count, 13)
        XCTAssertEqual(Routines.standard.night.last, "rite.bedontime")
        XCTAssertEqual(all.compactMap(RiteCatalog.rite).filter { !$0.negative }.count, 13)
        XCTAssertTrue(WeeklyTarget.standard.allSatisfy { $0.rite != nil })
    }

    func testOlderBasicsBecomeRoutines() {
        let routines = Routines(basics: ["rite.shower", "rite.plan", "rite.bed", "rite.bedontime", "gone"])
        XCTAssertEqual(routines, Routines(morning: ["rite.bed"], day: [], night: ["rite.shower", "rite.plan", "rite.bedontime"]))
    }

    func testStepsMoveWithinAndBetweenRoutines() {
        var routines = Routines(morning: ["a", "b"], day: ["c"], night: [])
        routines.move("b", up: true)
        XCTAssertEqual(routines.morning, ["b", "a"])
        routines.move("a", up: false)
        XCTAssertEqual(routines, Routines(morning: ["b"], day: ["a", "c"], night: []))
        routines.move("b", up: true)
        XCTAssertEqual(routines.morning, ["b"], "Nothing comes before the first step")
        routines.move("c", up: false)
        XCTAssertEqual(routines.night, ["c"])
    }

    func testStrengthBuildsSlowlyAndOneMissBarelyMovesIt() {
        XCTAssertFalse(strength(logs(meditation, daysAgo: Array(0..<14))).isStrong)
        let steady = strength(logs(meditation, daysAgo: Array(0..<45)))
        XCTAssertTrue(steady.isStrong)
        XCTAssertEqual(steady.kept, 30)
        let slipped = strength(logs(meditation, daysAgo: Array(0..<45).filter { $0 != 1 }))
        XCTAssertTrue(slipped.isStrong)
        XCTAssertLessThan(steady.value - slipped.value, 0.06)
        XCTAssertLessThan(strength(logs(meditation, daysAgo: Array(40..<80))).value, 0.2, "It fades when left alone")
    }

    func testTodayAndRestDaysAreNotMisses() {
        let open = strength(logs(meditation, daysAgo: [1, 2, 3]))
        XCTAssertEqual([open.kept, open.counted], [3, 3])
        let rested = strength(logs(meditation, daysAgo: [2, 3], rest: [1]))
        XCTAssertEqual([rested.kept, rested.counted], [2, 2])
    }

    func testComebackOnlyAfterAMiss() {
        func gap(_ logs: [String: DailyLog]) -> Int? { HabitStrength.gap([meditation], on: today, logs: logs) }
        XCTAssertNil(gap([:]), "Never started is not a comeback")
        XCTAssertNil(gap(logs(meditation, daysAgo: [1])))
        XCTAssertEqual(gap(logs(meditation, daysAgo: [2])), 1)
        XCTAssertEqual(gap(logs(meditation, daysAgo: [5])), 4)
        XCTAssertNil(gap(logs(meditation, daysAgo: [2], rest: [1])))
        XCTAssertNil(gap(logs(meditation, daysAgo: [0, 5])), "Already back")
    }

    func testFocusIsAFewStepsNearestToHolding() {
        let strengths = ["a": HabitStrength(value: 0.9, kept: 30, counted: 30, total: 60), "b": HabitStrength(value: 0.5, kept: 15, counted: 30, total: 20)]
        XCTAssertEqual(HabitStrength.focus(["a", "c", "b", "d", "e"], automatic: ["c"], strengths: strengths), ["b", "d", "e"])
    }

    func testTimesFollowTheBedtime() {
        var sleep = SleepWindow()
        XCTAssertFalse(sleep.isLateForCoffee(14 * 60 + 59), "In bed at midnight")
        XCTAssertTrue(sleep.isLateForCoffee(15 * 60))
        XCTAssertFalse(sleep.isLateForTraining(19 * 60))
        XCTAssertTrue(sleep.isLateForTraining(20 * 60))
        XCTAssertFalse(sleep.isWithin(hours: 0, ofBedAt: 23 * 60 + 59))
        XCTAssertTrue(sleep.isWithin(hours: 0, ofBedAt: 0))
        sleep.bed = 60 // 01:00
        XCTAssertFalse(sleep.isLateForTraining(20 * 60))
        XCTAssertTrue(sleep.isLateForTraining(21 * 60))
        XCTAssertTrue(sleep.isLateForTraining(30))
        XCTAssertFalse(sleep.isWithin(hours: 0, ofBedAt: 30))
        XCTAssertTrue(sleep.isWithin(hours: 0, ofBedAt: 60))
        XCTAssertFalse(sleep.isLateForCoffee(5 * 60), "A new day starts at five")
    }

    func testTheDayPlansItself() {
        var pursuit = Pursuit(title: "Basketball", createdOn: "2026-12-28")
        pursuit.steps = [PursuitStep(title: "Jump training", perWeek: 2, needsRest: true), PursuitStep(title: "Gym", perWeek: 2, riteId: "rite.walk"), PursuitStep(title: "Third", perWeek: 1)]
        let due = PursuitGuide.due([pursuit], on: today, logs: [:])
        let plan = PlanMaker.automatic(basics: ["rite.shower"], due: due, done: [], hour: 9, sleep: SleepWindow())
        XCTAssertTrue(plan.automatic)
        XCTAssertEqual(plan.size, 3, "The routine step and two pursuit steps")
        XCTAssertTrue(plan.riteIds.contains("rite.shower"))
    }

    func testEvidenceBelongsToRealRites() {
        let known = RiteCatalog.rites.compactMap { RiteEvidence.about($0.id) }
        XCTAssertGreaterThan(known.count, 20)
        XCTAssertTrue(known.allSatisfy { URL(string: $0.link)?.scheme == "https" })
    }
}

@MainActor
final class RoutineStoreTests: XCTestCase {
    private var folder: URL!

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("reFreshTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: folder) }

    private func openStore() async throws -> TrackerStore {
        let store = TrackerStore(directory: folder, importsLegacyData: false)
        for _ in 0..<200 where !store.loaded { try await Task.sleep(for: .milliseconds(10)) }
        return store
    }

    func testOneClickFinishesARoutineAndOneUndoTakesItBack() async throws {
        let store = try await openStore()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        func step(_ change: () -> Void) { undo.beginUndoGrouping(); change(); undo.endUndoGrouping() }
        let night = Routines.standard.night
        step { store.toggleHabit(night[0]) }
        step { store.completeRoutine(.night) }
        XCTAssertEqual(Set(store.log(for: store.todayKey).completedHabitIds), Set(night))
        undo.undo()
        XCTAssertEqual(store.log(for: store.todayKey).completedHabitIds, [night[0]], "What was ticked before stays")
        undo.redo()
        XCTAssertEqual(Set(store.log(for: store.todayKey).completedHabitIds), Set(night))
    }

    func testTheFirstTickSettlesThePlanButOldDaysKeepTheirs() async throws {
        let store = try await openStore()
        XCTAssertEqual(store.displayLog(for: store.todayKey).activePlan?.size, 13)
        XCTAssertNil(store.log(for: store.todayKey).plan, "Looking at the day saves nothing")
        store.completeRoutine(.morning)
        XCTAssertEqual(store.log(for: store.todayKey).plan?.automatic, true)
        XCTAssertEqual(DailyProgress.readiness(store.displayLog(for: store.todayKey)), 23)
        store.completeRoutine(.night, dateKey: DateKeys.addDays(store.todayKey, -1))
        XCTAssertNotNil(store.log(for: DateKeys.addDays(store.todayKey, -1)).plan)
        store.toggleHabit("rite.walk", dateKey: "2026-05-24")
        XCTAssertNil(store.log(for: "2026-05-24").plan)
    }

    func testSettingsAreSavedAndTodayFollows() async throws {
        let store = try await openStore()
        store.completeRoutine(.morning)
        store.setEssential("rite.shower", false)
        store.setEssential("rite.readbed", true, in: .night)
        store.setWeekly([WeeklyTarget(riteId: "rite.basketball", times: 3)])
        store.setSleep(SleepWindow(bed: 30, wake: 480, coffeeGap: 8))
        store.setAutomatic("rite.meal", true)
        let plan = try XCTUnwrap(store.log(for: store.todayKey).plan)
        XCTAssertFalse(plan.riteIds.contains("rite.shower"))
        XCTAssertTrue(plan.riteIds.contains("rite.readbed"))
        store.flushBeforeQuit()
        let again = try await openStore()
        XCTAssertEqual(again.routines, store.routines)
        XCTAssertEqual(again.weekly.first?.times, 3)
        XCTAssertEqual(again.sleep.bed, 30)
        XCTAssertEqual(again.automaticIds, ["rite.meal"])
    }
}
