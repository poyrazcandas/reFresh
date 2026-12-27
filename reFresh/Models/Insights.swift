import Foundation

struct RiteImpact: Identifiable {
    var rite: Rite
    var ratingWhenDone: Double
    var ratingWhenMissed: Double
    var daysDone: Int
    var daysMissed: Int
    var difference: Double { ratingWhenDone - ratingWhenMissed }
    var id: String { rite.id }
}

struct RiteConsistency: Identifiable {
    var rite: Rite
    var current: Int
    var best: Int
    var total: Int
    /// Kept the day before yesterday, missed yesterday, still open today.
    var slipping: Bool
    var id: String { rite.id }
}

struct WeekSummary {
    var logged = 0
    var rest = 0
    var full = 0
    var ritesKept = 0
    var averageRating: Double?
}

struct HighlightEntry: Identifiable {
    var date: String
    var text: String
    var rating: Int?
    var id: String { date }
}

struct InsightsPayload {
    var impacts: [RiteImpact]
    var consistency: [RiteConsistency]
    var week: WeekSummary
    var highlights: [HighlightEntry]
    var ratedDays: Int
    var loggedDays: Int
    var averageRating: Double?
    var fullDays: Int
}

enum Insights {
    /// Below this many days on either side, a rating difference is noise.
    static let minimumSample = 3

    static func compute(_ data: TrackerData, today: String) -> InsightsPayload {
        let logs = data.logs
        let rated = logs.values.filter { $0.hasRating && !$0.rest }
        return InsightsPayload(
            impacts: impacts(rated),
            consistency: consistency(logs, today: today),
            week: week(logs, today: today),
            highlights: highlights(logs),
            ratedDays: rated.count,
            loggedDays: logs.values.filter { DailyProgress.hasEntry($0) }.count,
            averageRating: average(rated.compactMap(\.rating)),
            fullDays: logs.values.filter { DailyProgress.isFullDay($0) }.count
        )
    }

    private static func average(_ values: [Int]) -> Double? {
        values.isEmpty ? nil : Double(values.reduce(0, +)) / Double(values.count)
    }

    private static func impacts(_ rated: [DailyLog]) -> [RiteImpact] {
        RiteCatalog.rites.compactMap { impact($0, rated) }.sorted { $0.difference > $1.difference }
    }

    static func impact(_ rite: Rite, _ rated: [DailyLog]) -> RiteImpact? {
        // A rite that did not exist yet was not missed, so count from its first check.
        guard let first = rated.filter({ $0.completedHabitIds.contains(rite.id) }).map(\.date).min() else { return nil }
        var done: [Int] = [], missed: [Int] = []
        for log in rated where log.date >= first {
            guard let rating = log.rating else { continue }
            if log.completedHabitIds.contains(rite.id) { done.append(rating) } else { missed.append(rating) }
        }
        guard done.count >= minimumSample, missed.count >= minimumSample,
              let a = average(done), let b = average(missed) else { return nil }
        return RiteImpact(rite: rite, ratingWhenDone: a, ratingWhenMissed: b, daysDone: done.count, daysMissed: missed.count)
    }

    private static func consistency(_ logs: [String: DailyLog], today: String) -> [RiteConsistency] {
        RiteCatalog.rites.filter { !$0.negative }.compactMap { rite in
            let days = Set(logs.values.filter { $0.completedHabitIds.contains(rite.id) }.map(\.date))
            guard !days.isEmpty else { return nil }
            let yesterday = previousActiveDay(before: today, logs)
            return RiteConsistency(
                rite: rite,
                current: streak(endingAt: days.contains(today) ? today : yesterday, days: days, logs: logs),
                best: days.map { streak(endingAt: $0, days: days, logs: logs) }.max() ?? 0,
                total: days.count,
                slipping: logs[today]?.rest != true && !days.contains(today) && !days.contains(yesterday)
                    && days.contains(previousActiveDay(before: yesterday, logs))
            )
        }
        .sorted { ($0.current, $0.total) > ($1.current, $1.total) }
    }

    /// Rest days are skipped, so they never break a streak.
    private static func previousActiveDay(before key: String, _ logs: [String: DailyLog]) -> String {
        var cursor = DateKeys.addDays(key, -1)
        while logs[cursor]?.rest == true { cursor = DateKeys.addDays(cursor, -1) }
        return cursor
    }

    private static func streak(endingAt key: String, days: Set<String>, logs: [String: DailyLog]) -> Int {
        var count = 0
        var cursor = key
        while days.contains(cursor) {
            count += 1
            cursor = previousActiveDay(before: cursor, logs)
        }
        return count
    }

    private static func week(_ logs: [String: DailyLog], today: String) -> WeekSummary {
        var summary = WeekSummary()
        var ratings: [Int] = []
        for offset in 0..<7 {
            guard let log = logs[DateKeys.addDays(today, -offset)], DailyProgress.hasEntry(log) else { continue }
            if log.rest { summary.rest += 1; continue }
            summary.logged += 1
            if DailyProgress.isFullDay(log) { summary.full += 1 }
            summary.ritesKept += PlayerStats.compute(log: log).completedCount
            if let rating = log.rating { ratings.append(rating) }
        }
        summary.averageRating = average(ratings)
        return summary
    }

    private static func highlights(_ logs: [String: DailyLog]) -> [HighlightEntry] {
        logs.values
            .map { HighlightEntry(date: $0.date, text: $0.highlight.trimmingCharacters(in: .whitespacesAndNewlines), rating: $0.rating) }
            .filter { !$0.text.isEmpty }
            .sorted { $0.date > $1.date }
    }
}
