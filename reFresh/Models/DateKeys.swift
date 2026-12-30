import Foundation

enum DateKeys {
    /// The clock the app lives by. A debug build can run ahead by REFRESH_CLOCK_HOURS to try other times of day.
    static var now: Date { Date().addingTimeInterval(shift) }
    private static let shift: TimeInterval = {
        #if DEBUG
        return (ProcessInfo.processInfo.environment["REFRESH_CLOCK_HOURS"].flatMap(Double.init) ?? 0) * 3600
        #else
        return 0
        #endif
    }()

    private static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        return cal
    }()

    static func formatDateKey(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let y = c.year ?? 0
        let m = c.month ?? 1
        let d = c.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func parseDateKey(_ key: String) -> Date {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 3 else { return calendar.startOfDay(for: Date()) }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        comps.hour = 0
        comps.minute = 0
        comps.second = 0
        return calendar.date(from: comps) ?? calendar.startOfDay(for: Date())
    }

    static func addDays(_ key: String, _ delta: Int) -> String {
        let date = parseDateKey(key)
        let next = calendar.date(byAdding: .day, value: delta, to: date) ?? date
        return formatDateKey(next)
    }

    static func daysBetween(_ fromKey: String, _ toKey: String) -> Int {
        let from = parseDateKey(fromKey)
        let to = parseDateKey(toKey)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    static func isToday(_ key: String, today: String? = nil) -> Bool {
        key == (today ?? currentDayKey())
    }

    static func formatDisplayDate(_ key: String, today: String? = nil) -> String {
        let date = parseDateKey(key)
        let todayKey = today ?? currentDayKey()
        let yesterday = addDays(todayKey, -1)
        let tomorrow = addDays(todayKey, 1)

        let includeYear = calendar.component(.year, from: date) != calendar.component(.year, from: Date())
        var formatted = date.formatted(
            Date.FormatStyle()
                .weekday(.wide)
                .month(.wide)
                .day()
        )
        if includeYear {
            formatted = date.formatted(
                Date.FormatStyle()
                    .weekday(.wide)
                    .month(.wide)
                    .day()
                    .year()
            )
        }

        if key == todayKey { return "Today · \(formatted)" }
        if key == yesterday { return "Yesterday · \(formatted)" }
        if key == tomorrow { return "Tomorrow · \(formatted)" }
        return formatted
    }

    /// Night rites run until 05:00, so the day does too. A rite checked at 01:00 belongs to
    /// the evening it finishes, not to a morning that has not started.
    static let dayStartHour = 5

    static func currentDayKey(at now: Date = DateKeys.now) -> String {
        let today = formatDateKey(now)
        return calendar.component(.hour, from: now) < dayStartHour ? addDays(today, -1) : today
    }

    static func secondsUntilNextDay(from now: Date = DateKeys.now) -> TimeInterval {
        let next = calendar.nextDate(after: now, matching: DateComponents(hour: dayStartHour), matchingPolicy: .nextTime)
        return max(1, (next ?? now.addingTimeInterval(3600)).timeIntervalSince(now)) + 0.05
    }

    /// Days since Monday (Mon=0 … Sun=6).
    static func daysFromMonday(_ date: Date) -> Int {
        let dow = calendar.component(.weekday, from: date) // Sun=1
        return (dow + 5) % 7
    }

    static func weekdaySundayIndexed(_ key: String) -> Int {
        calendar.component(.weekday, from: parseDateKey(key))
    }

    /// Saturday or Sunday in the local calendar.
    static func isWeekend(_ key: String) -> Bool {
        let dow = weekdaySundayIndexed(key) // Sunday = 1, Saturday = 7
        return dow == 1 || dow == 7
    }

    /// Weekdays use standard (full-time) quotas; weekends use the part-time extra.
    static func isFullTimeDay(_ key: String) -> Bool {
        !isWeekend(key)
    }

    static func startOfMonth(_ key: String) -> String {
        let date = parseDateKey(key)
        let comps = calendar.dateComponents([.year, .month], from: date)
        return formatDateKey(calendar.date(from: comps) ?? date)
    }

    static func addMonths(_ key: String, _ delta: Int) -> String {
        let date = parseDateKey(startOfMonth(key))
        let next = calendar.date(byAdding: .month, value: delta, to: date) ?? date
        return formatDateKey(next)
    }

    static func daysInMonth(_ key: String) -> Int {
        let date = parseDateKey(startOfMonth(key))
        return calendar.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    static func monthTitle(_ key: String) -> String {
        parseDateKey(startOfMonth(key)).formatted(.dateTime.month(.wide).year())
    }

    /// Monday-first weekday index for the first of the month. Mon=0 … Sun=6.
    static func leadingBlanksMondayFirst(_ monthKey: String) -> Int {
        daysFromMonday(parseDateKey(startOfMonth(monthKey)))
    }

    static func dayKey(monthKey: String, day: Int) -> String {
        addDays(startOfMonth(monthKey), day - 1)
    }
}
