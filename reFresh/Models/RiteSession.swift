import Foundation

/// Walking through a guided rite one step at a time. Lives in memory only; what counts is the check at the end.
struct RiteSession: Equatable {
    var riteId: String
    /// The day it began, so finishing after 05:00 still counts for the right one.
    var dateKey: String
    var step = 0
}
