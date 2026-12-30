import Foundation

/// What a full day asks for: the day's own plan, or without one a fixed 5 + 5 + 5. Nobody runs, lifts, plays a sport and meditates twice in one
/// day, so readiness is measured against a realistic target instead of the whole catalog.
enum DailyProgress {
    static let blocks: [RiteSlot] = [.morning, .day, .night]

    static func target(for slot: RiteSlot) -> Int {
        switch slot {
        case .morning, .day, .night: return 5
        case .weather: return 0
        }
    }

    static var fullDayTarget: Int { blocks.map(target).reduce(0, +) }

    struct BlockProgress: Equatable {
        var slot: RiteSlot
        var completed: Int
        var target: Int
        var isComplete: Bool { completed >= target }
        /// Rites that count toward readiness. Extra ones still move the attributes.
        var counted: Int { min(completed, target) }
    }

    static func progress(_ slot: RiteSlot, completedIds: Set<String>) -> BlockProgress {
        BlockProgress(
            slot: slot,
            completed: RiteCatalog.rites(slot: slot).filter { completedIds.contains($0.id) }.count,
            target: target(for: slot)
        )
    }

    static func countedRites(completedIds: Set<String>) -> Int {
        blocks.map { progress($0, completedIds: completedIds).counted }.reduce(0, +)
    }

    static func readiness(completedIds: Set<String>) -> Int {
        Int((Double(countedRites(completedIds: completedIds)) / Double(fullDayTarget) * 100).rounded())
    }

    // MARK: Whole logs, scored by their plan when they have one

    static func target(_ log: DailyLog) -> Int { log.activePlan?.size ?? fullDayTarget }

    static func countedRites(_ log: DailyLog) -> Int {
        let completed = Set(log.completedHabitIds)
        guard let plan = log.activePlan else { return countedRites(completedIds: completed) }
        return plan.rites.filter { completed.contains($0.id) }.count + Set(plan.goalStepIds).intersection(log.goalStepIds).count
    }

    static func readiness(_ log: DailyLog) -> Int {
        Int((Double(countedRites(log)) / Double(target(log)) * 100).rounded())
    }

    static func isFullDay(_ log: DailyLog) -> Bool {
        !log.rest && countedRites(log) == target(log)
    }

    /// True when the day holds anything the user put there.
    static func hasEntry(_ log: DailyLog?) -> Bool {
        guard let log else { return false }
        return log.rest || log.rating != nil || log.plan != nil || !log.completedHabitIds.isEmpty || !log.goalStepIds.isEmpty
            || !log.highlight.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !log.nextDayPlan.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
