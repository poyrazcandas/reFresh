import AppKit
import XCTest

final class DayPlanTests: XCTestCase {
    private let running = "3c0e6538-7fda-41a7-b1f7-9784655bcdf5"
    private let coffee = RiteCatalog.coffeeID

    private func suggest(_ sleep: DayLevel, _ energy: DayLevel, _ aim: Stat = .fog, fullness: DayLevel = .middle, include: [RiteCategory] = [],
                         phase: DayPhase = .morning, hour: Int = 8, done: Set<String> = []) -> [Rite] {
        PlanMaker.suggest(DayPlan(sleep: sleep, energy: energy, aim: aim, fullness: fullness, include: include, riteIds: []),
                          context: .init(phase: phase, hour: hour, completed: done))
            .compactMap(RiteCatalog.rite)
    }

    private func log(_ plan: [String], done: [String] = [], aside: [String] = []) -> DailyLog {
        DailyLog(date: "2026-12-27", completedHabitIds: done,
                 plan: DayPlan(sleep: .middle, energy: .middle, aim: .fog, riteIds: plan, setAsideIds: aside))
    }

    func testRoughDayIsSmallerAndLighterThanAStrongOne() {
        let rough = suggest(.low, .low), strong = suggest(.high, .high)
        XCTAssertEqual(rough.count, 10)
        XCTAssertEqual(strong.count, 22)
        XCTAssertLessThan(suggest(.middle, .middle, fullness: .low).count, suggest(.middle, .middle, fullness: .high).count)
        XCTAssertFalse(rough.contains { $0.guide.effort == .hard })
    }

    func testEverySuggestionIsSensible() {
        for sleep in DayLevel.allCases { for energy in DayLevel.allCases { for aim in DayPlan.aims.map(\.stat) { for (phase, hour) in [(DayPhase.morning, 8), (.day, 15), (.day, 19), (.night, 21), (.night, 23)] {
            let rites = suggest(sleep, energy, aim, phase: phase, hour: hour)
            XCTAssertGreaterThanOrEqual(rites.count, DayPlan.minimumRites)
            XCTAssertFalse(rites.contains { $0.negative })
            XCTAssertLessThanOrEqual(rites.filter { $0.guide.kind == .workout }.count, 1)
            XCTAssertLessThanOrEqual(rites.filter { $0.guide.kind == .stillness }.count, 1)
            XCTAssertGreaterThanOrEqual(Set(rites.map(\.category)).count, 2)
            if hour >= 17 { XCTAssertFalse(rites.contains { $0.slot == .day && $0.guide.daytimeOnly }) }
            if hour >= 22 { XCTAssertTrue(rites.allSatisfy { $0.slot == .night }) }
            if hour >= 14 { XCTAssertFalse(rites.contains { $0.id == coffee || $0.slot == .morning }) }
        } } } }
    }

    func testRequestedKindsAreIncluded() {
        for item in RiteCategory.requestable {
            XCTAssertTrue(suggest(.low, .low, include: [item.category]).contains { $0.category == item.category }, item.title)
            XCTAssertTrue(suggest(.middle, .middle, include: [item.category], phase: .day, hour: 18).contains { $0.category == item.category }, item.title)
        }
        XCTAssertLessThanOrEqual(suggest(.high, .high, .body, fullness: .high, include: [.movement]).filter { $0.guide.kind == .workout }.count, 2)
    }

    func testSpecialActivitiesWaitUntilTheyHaveBeenDone() {
        let body = DayPlan(sleep: .high, energy: .high, aim: .body, fullness: .high, include: [.movement], riteIds: [])
        func special(regular: String?) -> [String] {
            PlanMaker.suggest(body, context: .init(phase: .morning, hour: 8, recent: regular.map { [$0: 10] } ?? [:], known: regular.map { [$0] } ?? [])).filter { RiteCatalog.rite(id: $0)!.guide.special }
        }
        XCTAssertEqual(special(regular: nil), [])
        XCTAssertEqual(special(regular: "rite.swimming"), ["rite.swimming"])
    }

    func testIdeasAreFreshAndVaried() {
        let context = PlanMaker.Context(phase: .day, hour: 18)
        let plan = DayPlan(sleep: .middle, energy: .middle, aim: .fog, riteIds: suggest(.middle, .middle, phase: .day, hour: 18).map(\.id))
        let ideas = PlanMaker.ideas(.day, plan: plan, context: context)
        XCTAssertEqual(ideas.count, 3)
        XCTAssertEqual(Set(ideas.map(\.category)).count, 3)
        XCTAssertTrue(ideas.allSatisfy { !plan.riteIds.contains($0.id) && !$0.guide.daytimeOnly })
    }

    func testPlansSavedBeforeCategoriesStillOpen() throws {
        let old = #"{"sleep":0,"energy":2,"aim":"calm","riteIds":["rite.walk"],"setAsideIds":["rite.walk"]}"#
        let plan = try JSONDecoder().decode(DayPlan.self, from: Data(old.utf8))
        XCTAssertEqual(plan, DayPlan(sleep: .low, energy: .high, aim: .calm, riteIds: ["rite.walk"], setAsideIds: ["rite.walk"]))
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
        XCTAssertEqual(id(step([], .night, 21)), "rite.walk", "Early evening still has room for the day")
        XCTAssertEqual(id(step([], .night, 22)), "rite.plan", "Screens down comes last")
        XCTAssertEqual(step(["rite.bed", "rite.walk"], .day, 15), .waiting(.night))
        XCTAssertEqual(step(["rite.screens", "rite.plan"], .night, 22), .closed(2))
        XCTAssertEqual(step(["rite.bed", "rite.walk", "rite.plan"], .night, 22, aside: ["rite.screens"]), .setAside(1))
        XCTAssertEqual(step(plan, .night, 22), .complete)
        XCTAssertNil(DayGuide.step(log: DailyLog(date: "2026-12-27"), phase: .day, hour: 13))
    }

    func testEveryRiteHasAGuideAndAnIcon() {
        for rite in RiteCatalog.rites {
            guard let guide = RiteGuides.all[rite.id] else { XCTFail(rite.title); continue }
            XCTAssertFalse(guide.steps.isEmpty, rite.title)
            XCTAssertFalse(guide.easy.isEmpty, rite.title)
            XCTAssertNotNil(NSImage(systemSymbolName: rite.icon, accessibilityDescription: nil), rite.icon)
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
}
