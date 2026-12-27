import XCTest

final class DayRulesTests: XCTestCase {
    private func at(_ text: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.date(from: text)!
    }

    private func ids(_ slot: RiteSlot, _ count: Int) -> [String] { RiteCatalog.rites(slot: slot).prefix(count).map(\.id) }

    func testTheDayEndsAtFive() {
        XCTAssertEqual(DateKeys.currentDayKey(at: at("2027-01-01 04:59")), "2026-12-31")
        XCTAssertEqual(DateKeys.currentDayKey(at: at("2027-01-01 05:00")), "2027-01-01")
        XCTAssertEqual(DateKeys.secondsUntilNextDay(from: at("2026-12-27 04:00")), 3600, accuracy: 1)
    }

    func testPhases() {
        let expected: [(String, DayPhase)] = [("04:59", .night), ("05:00", .morning), ("11:59", .morning), ("12:00", .day), ("19:59", .day), ("20:00", .night)]
        for (time, phase) in expected { XCTAssertEqual(DayPhase.automatic(at: at("2026-12-27 \(time)")), phase, time) }
    }

    func testReadinessNeedsEveryPartOfTheDay() {
        XCTAssertEqual(DailyProgress.readiness(completedIds: []), 0)
        XCTAssertEqual(DailyProgress.readiness(completedIds: Set(ids(.day, 15))), 33)
        XCTAssertEqual(DailyProgress.readiness(completedIds: Set(ids(.morning, 5) + ids(.day, 5) + ids(.night, 5))), 100)
    }

    func testPreviewMatchesWhatTogglingDoes() {
        let log = DailyLog(date: "2026-12-27", completedHabitIds: ids(.morning, 3) + ids(.weather, 1))
        for rite in RiteCatalog.rites {
            var next = log
            if next.completedHabitIds.contains(rite.id) { next.completedHabitIds.removeAll { $0 == rite.id } } else { next.completedHabitIds.append(rite.id) }
            let before = PlayerStats.compute(log: log), after = PlayerStats.compute(log: next)
            let preview = PlayerStats.preview(toggling: rite.id, in: log)
            for stat in Stat.allCases { XCTAssertEqual(before[stat] + (preview[stat] ?? 0), after[stat], "\(rite.title) \(stat)") }
        }
    }

    func testRestDaysDoNotBreakStreaks() {
        let rite = RiteCatalog.day[0].id
        var data = TrackerData.empty
        for key in ["2026-12-23", "2026-12-24", "2026-12-26"] { data.logs[key] = DailyLog(date: key, completedHabitIds: [rite]) }
        data.logs["2026-12-25"] = DailyLog(date: "2026-12-25", rest: true)
        let row = Insights.compute(data, today: "2026-12-27").consistency.first
        XCTAssertEqual(row?.current, 3)
        XCTAssertEqual(row?.best, 3)
        XCTAssertEqual(row?.slipping, false)
    }

    func testRiteIDsAreUnique() { XCTAssertEqual(RiteCatalog.ids.count, RiteCatalog.rites.count) }
}
