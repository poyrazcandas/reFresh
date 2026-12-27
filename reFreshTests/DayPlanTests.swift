import XCTest

final class DayPlanTests: XCTestCase {
    private let running = "3c0e6538-7fda-41a7-b1f7-9784655bcdf5"
    private let coffee = RiteCatalog.coffeeID

    private func suggest(_ sleep: DayLevel, _ energy: DayLevel, _ aim: Stat = .fog, phase: DayPhase = .morning, hour: Int = 8, done: Set<String> = []) -> [Rite] {
        PlanMaker.suggest(sleep: sleep, energy: energy, aim: aim, context: .init(phase: phase, hour: hour, completed: done))
            .compactMap(RiteCatalog.rite)
    }

    private func log(_ plan: [String], done: [String] = [], aside: [String] = []) -> DailyLog {
        DailyLog(date: "2026-12-27", completedHabitIds: done,
                 plan: DayPlan(sleep: .middle, energy: .middle, aim: .fog, riteIds: plan, setAsideIds: aside))
    }

    func testRoughDayIsSmallerAndLighterThanAStrongOne() {
        let rough = suggest(.low, .low), strong = suggest(.high, .high)
        XCTAssertEqual(rough.count, 6)
        XCTAssertEqual(strong.count, 15)
        XCTAssertFalse(rough.contains { $0.guide.effort == .hard })
    }

    func testEverySuggestionIsSensible() {
        for sleep in DayLevel.allCases { for energy in DayLevel.allCases { for aim in DayPlan.aims.map(\.stat) { for (phase, hour) in [(DayPhase.morning, 8), (.day, 15), (.night, 22)] {
            let rites = suggest(sleep, energy, aim, phase: phase, hour: hour)
            XCTAssertGreaterThanOrEqual(rites.count, DayPlan.minimumRites)
            XCTAssertFalse(rites.contains { $0.negative })
            XCTAssertLessThanOrEqual(rites.filter { $0.guide.kind == .workout }.count, 1)
            XCTAssertLessThanOrEqual(rites.filter { $0.guide.kind == .stillness }.count, 1)
            if hour >= 14 { XCTAssertFalse(rites.contains { $0.id == coffee || $0.slot == .morning }) }
        } } } }
    }

    func testDoneRitesStayInThePlan() {
        XCTAssertTrue(suggest(.low, .low, phase: .night, hour: 22, done: [running]).contains { $0.id == running })
    }

    func testReadinessFollowsThePlanAndIgnoresExtras() {
        let plan = ["rite.bed", "rite.walk", "rite.plan"]
        XCTAssertEqual(DailyProgress.readiness(log(plan, done: ["rite.bed", running])), 33)
        XCTAssertTrue(DailyProgress.isFullDay(log(plan, done: plan)))
        // Setting a rite aside must not raise the score.
        XCTAssertEqual(DailyProgress.readiness(log(plan, done: ["rite.bed"], aside: ["rite.walk", "rite.plan"])), 33)
    }

    func testDaysWithoutAUsablePlanKeepTheOldScoring() {
        let done = ["rite.bed", "rite.walk", "rite.plan"]
        XCTAssertEqual(DailyProgress.readiness(DailyLog(date: "2026-05-24", completedHabitIds: done)), 20)
        XCTAssertEqual(DailyProgress.readiness(log(["gone"], done: done)), 20)
    }

    func testGuideStepsThroughTheDay() {
        let plan = ["rite.bed", "rite.walk", "rite.screens", "rite.plan"]
        func step(_ done: [String], _ phase: DayPhase, _ hour: Int, aside: [String] = []) -> DayGuide.Step? {
            DayGuide.step(log: log(plan, done: done, aside: aside), phase: phase, hour: hour)
        }
        func id(_ step: DayGuide.Step?) -> String? { if case let .next(rite, _) = step { return rite.id } else { return nil } }
        XCTAssertEqual(id(step([], .morning, 8)), "rite.bed")
        XCTAssertEqual(id(step([], .day, 13)), "rite.walk")
        XCTAssertEqual(id(step([], .night, 21)), "rite.plan", "Screens down comes last")
        XCTAssertEqual(step(["rite.bed", "rite.walk"], .day, 15), .waiting(.night))
        XCTAssertEqual(step(["rite.screens", "rite.plan"], .night, 22), .closed(2))
        XCTAssertEqual(step(["rite.bed", "rite.walk", "rite.plan"], .night, 22, aside: ["rite.screens"]), .setAside(1))
        XCTAssertEqual(step(plan, .night, 22), .complete)
        XCTAssertNil(DayGuide.step(log: DailyLog(date: "2026-12-27"), phase: .day, hour: 13))
    }

    func testEveryRiteHasAGuideAndTimersAddUp() {
        for rite in RiteCatalog.rites {
            guard let guide = RiteGuides.all[rite.id] else { XCTFail(rite.title); continue }
            XCTAssertFalse(guide.steps.isEmpty, rite.title)
            XCTAssertLessThanOrEqual(guide.easyMinutes, guide.minutes, rite.title)
            if guide.timed { XCTAssertEqual(guide.steps.map(\.minutes).reduce(0, +), guide.minutes, rite.title) }
        }
        XCTAssertEqual(Set(RiteGuides.all.keys), RiteCatalog.ids)
    }

    func testSwapOffersOnlyFreshRitesFromTheSameBlock() {
        let rite = RiteCatalog.rite(id: "rite.walk")!
        let plan = log(["rite.bed", "rite.walk", running]).plan!
        let options = PlanMaker.alternatives(to: rite, plan: plan, context: .init(phase: .day, hour: 15, completed: ["rite.meal"]))
        XCTAssertFalse(options.isEmpty)
        for option in options {
            XCTAssertEqual(option.slot, .day)
            XCTAssertNotEqual(option.guide.kind, .workout)
            XCTAssertFalse(["rite.walk", "rite.meal", coffee].contains(option.id))
        }
    }

    func testSessionPausesAndStopsAtItsEnd() {
        let start = Date(timeIntervalSince1970: 0)
        var session = RiteSession(riteId: "rite.walk", dateKey: "2026-12-27", easy: false, duration: 600, runningSince: start)
        XCTAssertEqual(session.elapsed(at: start.addingTimeInterval(60)), 60)
        session.banked = 60; session.runningSince = nil
        XCTAssertEqual(session.remaining(at: start.addingTimeInterval(500)), 540)
        session.runningSince = start
        XCTAssertEqual(session.remaining(at: start.addingTimeInterval(9999)), 0)
    }
}
