import Foundation

/// A guided timer for one rite. Lives in memory only; what counts is the check at the end.
struct RiteSession: Equatable {
    var riteId: String
    /// The day it began, so finishing after 05:00 still counts for the right one.
    var dateKey: String
    var easy: Bool
    var duration: TimeInterval
    var banked: TimeInterval = 0
    var runningSince: Date?

    var isPaused: Bool { runningSince == nil }

    func elapsed(at now: Date) -> TimeInterval {
        min(duration, banked + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0))
    }

    func remaining(at now: Date) -> TimeInterval { duration - elapsed(at: now) }
}
