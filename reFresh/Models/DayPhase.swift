import Foundation

enum DayPhase: String, CaseIterable, Identifiable, Hashable {
    case morning
    case day
    case night

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "Morning"
        case .day: return "Day"
        case .night: return "Night"
        }
    }

    var symbol: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .day: return "sun.max.fill"
        case .night: return "moon.stars.fill"
        }
    }

    /// Morning 05:00–11:59, day 12:00–19:59, night 20:00–04:59.
    static func automatic(at date: Date = Date()) -> DayPhase {
        let hour = Calendar.current.component(.hour, from: date)
        if hour >= DateKeys.dayStartHour && hour < 12 { return .morning }
        if hour >= 20 || hour < DateKeys.dayStartHour { return .night }
        return .day
    }
}
