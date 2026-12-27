import AppKit
import XCTest

final class DayPlanTests: XCTestCase {
    private let running = "3c0e6538-7fda-41a7-b1f7-9784655bcdf5"
    private let coffee = RiteCatalog.coffeeID

    private let basics = Set(RiteCatalog.defaultEssentials)

    private func plan(_ sleep: DayLevel, _ energy: DayLevel, _ aims: [Stat] = [.fog], fullness: DayLevel = .middle, include: [RiteCategory] = [],
                      phase: DayPhase = .morning, hour: Int = 8, done: Set<String> = []) -> PlanMaker.Suggestion {
        PlanMaker.suggest(DayPlan(sleep: sleep, energy: energy, aims: aims, fullness: fullness, include: include, riteIds: []),
                          context: .init(phase: phase, hour: hour, completed: done))
    }

    /// Only the priorities, without the basics.
    private func priorities(_ suggestion: PlanMaker.Suggestion) -> [Rite] {
        suggestion.rites.filter { !basics.contains($0) }.compactMap(RiteCatalog.rite)
    }

    private func log(_ plan: [String], done: [String] = [], aside: [String] = []) -> DailyLog {
        DailyLog(date: "2026-12-27", completedHabitIds: done,
                 plan: DayPlan(sleep: .middle, energy: .middle, aims: [.fog], riteIds: plan, setAsideIds: aside))
    }

    func testPlansGrowWithTheDayAndTheAims() {
        XCTAssertEqual(priorities(plan(.low, .low)).count, 3)
        XCTAssertEqual(priorities(plan(.middle, .middle)).count, 4)
        XCTAssertEqual(priorities(plan(.high, .high)).count, 6)
        XCTAssertFalse(priorities(plan(.low, .low)).contains { $0.guide.effort == .hard })
        for (phase, hour) in [(DayPhase.morning, 8), (.day, 15), (.night, 21)] {
            var last = (0, 0)
            for count in 1...4 {
                let suggestion = plan(.middle, .middle, Array(DayPlan.aimChoices.map(\.stat).prefix(count)), phase: phase, hour: hour)
                let now = (priorities(suggestion).count, suggestion.bonus.count)
                XCTAssertGreaterThan(now.0, last.0, "\(count) aims at \(hour)")
                XCTAssertGreaterThan(now.1, last.1, "\(count) aims at \(hour)")
                last = now
            }
        }
    }

    func testEveryAimGetsSeveralChoices() {
        let aims: [Stat] = [.focus, .social, .body]
        let suggestion = plan(.middle, .middle, aims)
        let offered = (suggestion.rites.filter { !basics.contains($0) } + suggestion.bonus).compactMap(RiteCatalog.rite)
        for aim in aims { XCTAssertGreaterThanOrEqual(offered.filter { $0.effects[aim] >= 6 }.count, 3, "\(aim)") }
    }

    func testBasicsAreAlwaysInWhileTheyArePossible() {
        XCTAssertTrue(basics.isSubset(of: plan(.low, .low).rites))
        XCTAssertTrue(basics.isSubset(of: RiteCatalog.ids))
        let late = plan(.middle, .middle, phase: .night, hour: 23).rites
        XCTAssertTrue(late.contains("rite.bedontime"))
        let evening = plan(.middle, .middle, phase: .day, hour: 19).rites
        XCTAssertTrue(evening.contains("2ac3a37b-3d1d-4fc9-ad38-819e4e586186"), "Water can still be finished in the evening")
        XCTAssertFalse(late.contains("811f066c-cc88-4656-8e7c-f2de212f1cc9"), "The morning is over")
    }

    func testEverySuggestionIsSensible() {
        let single = DayPlan.aimChoices.map { [$0.stat] }
        let aimSets: [[Stat]] = single + [[], [.focus, .social], [.fog, .body, .calm], DayPlan.aimChoices.map(\.stat)]
        for sleep in DayLevel.allCases { for energy in DayLevel.allCases { for aims in aimSets { for (phase, hour) in [(DayPhase.morning, 8), (.day, 15), (.day, 19), (.night, 21), (.night, 23)] {
            let suggestion = plan(sleep, energy, aims, phase: phase, hour: hour)
            let picked = priorities(suggestion), bonus = suggestion.bonus.compactMap(RiteCatalog.rite)
            let rites = suggestion.rites.compactMap(RiteCatalog.rite) + bonus
            XCTAssertFalse(picked.isEmpty)
            XCTAssertFalse(bonus.isEmpty)
            XCTAssertTrue(Set(suggestion.rites).isDisjoint(with: suggestion.bonus))
            XCTAssertTrue(basics.isDisjoint(with: suggestion.bonus))
            XCTAssertFalse(rites.contains { $0.negative })
            XCTAssertLessThanOrEqual(picked.filter { $0.guide.kind == .workout }.count, 1)
            XCTAssertLessThanOrEqual(picked.filter { $0.guide.kind == .stillness }.count, 1)
            if picked.count > 1 { XCTAssertGreaterThanOrEqual(Set(picked.map(\.category)).count, 2) }
            if hour >= 17 { XCTAssertFalse(rites.contains { $0.slot == .day && $0.guide.daytimeOnly }) }
            if hour >= 22 { XCTAssertTrue(rites.allSatisfy { $0.slot == .night }) }
            if hour >= 14 { XCTAssertFalse(rites.contains { $0.id == coffee || $0.slot == .morning }) }
        } } } }
    }

    func testSeveralAimsAreAllServed() {
        for a in DayPlan.aimChoices.map(\.stat) { for b in DayPlan.aimChoices.map(\.stat) where a != b {
            let picked = priorities(plan(.middle, .middle, [a, b]))
            for aim in [a, b] {
                XCTAssertTrue(picked.contains { aim.inverted ? $0.effects[aim] <= -8 : $0.effects[aim] >= 8 }, "\(a) + \(b) misses \(aim)")
            }
        } }
    }

    func testSeveralAimsAreSaved() throws {
        let saved = DayPlan(sleep: .low, energy: .high, aims: [.focus, .social], riteIds: ["rite.walk"])
        XCTAssertEqual(try JSONDecoder().decode(DayPlan.self, from: JSONEncoder().encode(saved)), saved)
    }

    func testRequestedKindsAreIncluded() {
        for category in RiteCategory.requestable {
            XCTAssertTrue(priorities(plan(.low, .low, include: [category])).contains { $0.category == category }, category.title)
            XCTAssertTrue(priorities(plan(.middle, .middle, include: [category], phase: .day, hour: 18)).contains { $0.category == category }, category.title)
        }
    }

    func testSpecialActivitiesWaitUntilTheyHaveBeenDone() {
        let body = DayPlan(sleep: .high, energy: .high, aims: [.body], fullness: .high, include: [.movement], riteIds: [])
        func special(regular: String?) -> [String] {
            PlanMaker.suggest(body, context: .init(phase: .morning, hour: 8, recent: regular.map { [$0: 10] } ?? [:], known: regular.map { [$0] } ?? [])).rites.filter { RiteCatalog.rite(id: $0)!.guide.special }
        }
        XCTAssertEqual(special(regular: nil), [])
        XCTAssertEqual(special(regular: "rite.swimming"), ["rite.swimming"])
    }

    func testPlansSavedBeforeCategoriesStillOpen() throws {
        let old = #"{"sleep":0,"energy":2,"aim":"calm","riteIds":["rite.walk"],"setAsideIds":["rite.walk"]}"#
        let plan = try JSONDecoder().decode(DayPlan.self, from: Data(old.utf8))
        XCTAssertEqual(plan, DayPlan(sleep: .low, energy: .high, aims: [.calm], riteIds: ["rite.walk"], setAsideIds: ["rite.walk"]))
    }

    func testDoneRitesStayInThePlan() {
        XCTAssertTrue(plan(.low, .low, phase: .night, hour: 22, done: [running]).rites.contains(running))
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

    func testBasicsComeFirstButWaterNeverBlocks() {
        let water = "2ac3a37b-3d1d-4fc9-ad38-819e4e586186"
        let queue = DayGuide.queue(log: log(["rite.walk", "rite.shower", water]), phase: .day, hour: 13).map(\.id)
        XCTAssertEqual(queue, ["rite.shower", "rite.walk", water])
    }

    func testExtrasNeverCountAgainstTheDay() {
        var day = log(["rite.bed"], done: ["rite.bed"])
        day.plan?.bonusIds = ["rite.walk"]
        XCTAssertEqual(DailyProgress.readiness(day), 100)
        XCTAssertEqual(DayGuide.bonus(log: day, hour: 13)?.id, "rite.walk")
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
