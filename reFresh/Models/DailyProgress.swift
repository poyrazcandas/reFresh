import Foundation

/// What a full day asks for. Nobody runs, lifts, plays a sport and meditates twice in one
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

    static func isFullDay(_ log: DailyLog) -> Bool {
        !log.rest && countedRites(completedIds: Set(log.completedHabitIds)) == fullDayTarget
    }

    /// True when the day holds anything the user put there.
    static func hasEntry(_ log: DailyLog?) -> Bool {
        guard let log else { return false }
        return log.rest || log.rating != nil || !log.completedHabitIds.isEmpty
            || !log.highlight.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !log.nextDayPlan.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
