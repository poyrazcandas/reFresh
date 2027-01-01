import Foundation

/// The daily basics as three chains. The order matters: finishing one step is the cue for the next.
struct Routines: Codable, Hashable {
    var morning: [String]
    var day: [String]
    var night: [String]

    static let standard = Routines(
        morning: [
            "a7ee3d5e-a056-44bc-8b32-ae6f741c81f4", // Face wash + sunscreen
            "811f066c-cc88-4656-8e7c-f2de212f1cc9", // Brush + water floss
            "rite.news",
        ],
        day: [
            "2ac3a37b-3d1d-4fc9-ad38-819e4e586186", // Water
            "5204b6aa-5c0c-415d-be05-dedb21b7c7cc", // Read a book
            "0245dcd9-e641-4bca-9aa7-8f37b6d8da82", // Meditation
        ],
        night: [
            "rite.shower",
            "531d825c-f7fe-4b5d-ae63-9b6f2a604f2e", // Face wash + lip protection
            "0c5e7b00-a1fc-4c88-a2bf-33e5815bc21b", // Night brush + floss
            "rite.plan",
            "rite.layout", // Clothes for tomorrow
            "9111f7cc-1d71-4fc1-927b-ed632f32d8f5", // Stretching
            "rite.bedontime",
        ]
    )

    subscript(_ phase: DayPhase) -> [String] {
        get {
            switch phase {
            case .morning: return morning
            case .day: return day
            case .night: return night
            }
        }
        set {
            switch phase {
            case .morning: morning = newValue
            case .day: day = newValue
            case .night: night = newValue
            }
        }
    }

    var all: [String] { morning + day + night }

    func steps(_ phase: DayPhase) -> [Rite] { self[phase].compactMap(RiteCatalog.rite).filter { !$0.negative } }

    func phase(of id: String) -> DayPhase? { DayPhase.allCases.first { self[$0].contains(id) } }

    mutating func add(_ rite: Rite, to phase: DayPhase? = nil) {
        guard !rite.negative, !all.contains(rite.id) else { return }
        let home: DayPhase = phase ?? (rite.slot == .morning ? .morning : (rite.slot == .night ? .night : .day))
        // Going to bed stays the last thing.
        let bed = self[home].last == "rite.bedontime" ? 1 : 0
        self[home].insert(rite.id, at: self[home].count - bed)
    }

    mutating func remove(_ id: String) {
        for phase in DayPhase.allCases { self[phase].removeAll { $0 == id } }
    }

    /// One place up or down, on into the neighbouring routine at the ends.
    mutating func move(_ id: String, up: Bool) {
        guard let phase = phase(of: id), let index = self[phase].firstIndex(of: id) else { return }
        let next = index + (up ? -1 : 1)
        if self[phase].indices.contains(next) {
            self[phase].swapAt(index, next)
            return
        }
        guard let place = DayPhase.allCases.firstIndex(of: phase), DayPhase.allCases.indices.contains(place + (up ? -1 : 1)) else { return }
        let neighbour = DayPhase.allCases[place + (up ? -1 : 1)]
        self[phase].remove(at: index)
        self[neighbour].insert(id, at: up ? self[neighbour].count : 0)
    }
}

extension Routines {
    /// The set of basics chosen before routines existed.
    init(basics: [String]) {
        self = .standard
        let chosen = Set(basics)
        for id in all where !chosen.contains(id) { remove(id) }
        for rite in basics.compactMap(RiteCatalog.rite) { add(rite) }
    }
}

/// Something worth doing a few times a week instead of every day.
struct WeeklyTarget: Codable, Hashable, Identifiable {
    var riteId: String
    var times: Int
    var id: String { riteId }
    var rite: Rite? { RiteCatalog.rite(id: riteId) }

    /// Two strength days and two of cardio, close to what the WHO asks of adults.
    static let standard = [
        WeeklyTarget(riteId: "7c0b4993-e4b0-4e7e-b669-e62e4af419ab", times: 2), // Gym
        WeeklyTarget(riteId: "rite.basketball", times: 1),
        WeeklyTarget(riteId: "3c0e6538-7fda-41a7-b1f7-9784655bcdf5", times: 1), // Running
    ]
}

/// Usual bed and wake times, as minutes after midnight. Coffee, training and showers are timed from it.
struct SleepWindow: Codable, Hashable {
    /// Minutes after midnight.
    var bed = 0
    var wake = 8 * 60
    /// Hours without coffee before bed.
    var coffeeGap = 9

    static let trainingGap = 4

    /// Minutes into a day that starts at 05:00, so a bedtime after midnight still comes last.
    private static func intoDay(_ minutes: Int) -> Int { (minutes - DateKeys.dayStartHour * 60 + 2880) % 1440 }

    func isWithin(hours: Int, ofBedAt minutes: Int) -> Bool { Self.intoDay(minutes) >= Self.intoDay(bed) - hours * 60 }

    func isLateForCoffee(_ minutes: Int) -> Bool { isWithin(hours: coffeeGap, ofBedAt: minutes) }
    func isLateForTraining(_ minutes: Int) -> Bool { isWithin(hours: Self.trainingGap, ofBedAt: minutes) }

    var bedText: String { Self.text(bed) }

    static func text(_ minutes: Int) -> String {
        let clock = (minutes % 1440 + 1440) % 1440
        let date = Calendar.current.date(bySettingHour: clock / 60, minute: clock % 60, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour(.twoDigits(amPM: .abbreviated)).minute(.twoDigits))
    }

    /// The one thing worth knowing about tonight's sleep right now.
    func advice(at minutes: Int) -> String {
        if isWithin(hours: 0, ofBedAt: minutes) { return "Past \(bedText). The rest can wait. Up at \(Self.text(wake))" }
        if isWithin(hours: 1, ofBedAt: minutes) { return "In bed by \(bedText), up at \(Self.text(wake))" }
        if isWithin(hours: 2, ofBedAt: minutes) { return "Good time for a warm shower. In bed by \(bedText)" }
        if isLateForTraining(minutes) { return "Too late for hard training. In bed by \(bedText)" }
        let training = "Hard training before \(Self.text(bed - Self.trainingGap * 60))"
        return isLateForCoffee(minutes) ? "No more coffee. \(training)" : "Coffee before \(Self.text(bed - coffeeGap * 60)). \(training)"
    }
}

/// How well a habit holds. It grows and fades slowly, so one miss is a dent and not a reset.
struct HabitStrength: Equatable {
    /// 0 to 1.
    var value: Double
    /// Days kept out of the last 30 that counted.
    var kept: Int
    var counted: Int
    var total: Int

    static let none = HabitStrength(value: 0, kept: 0, counted: 0, total: 0)
    static let strongFrom = 0.8

    var isStrong: Bool { value >= Self.strongFrom }
    var percent: Int { Int((value * 100).rounded()) }
    var word: String {
        if total == 0 { return "Not started" }
        if isStrong { return "Strong" }
        return value >= 0.5 ? "Solid" : (value >= 0.2 ? "Growing" : "Starting")
    }
    var line: String { "Kept \(kept) of the last \(counted) day\(counted == 1 ? "" : "s")" }

    /// Half the weight sits on the last 13 days, which takes about a month of daily keeping to call strong.
    private static let fade = pow(0.5, 1.0 / 13)
    private static let reach = 150

    /// Rest days are skipped, days before the first tick do not count, and today only counts once it is ticked.
    static func all(on today: String, logs: [String: DailyLog]) -> [String: HabitStrength] {
        var first: [String: String] = [:], totals: [String: Int] = [:]
        for log in logs.values where log.date <= today {
            for id in Set(log.completedHabitIds) {
                totals[id, default: 0] += 1
                first[id] = min(first[id] ?? log.date, log.date)
            }
        }
        let days = (0..<reach).reversed().map { DateKeys.addDays(today, -$0) }.filter { logs[$0]?.rest != true }
        let done = days.map { Set(logs[$0]?.completedHabitIds ?? []) }
        return totals.reduce(into: [:]) { result, entry in
            let (id, total) = entry
            var value = 0.0, marks: [Bool] = []
            for (index, day) in days.enumerated() where day >= first[id] ?? day {
                let kept = done[index].contains(id)
                if day == today && !kept { continue }
                value = value * fade + (kept ? 1 - fade : 0)
                marks.append(kept)
            }
            let recent = marks.suffix(30)
            result[id] = HabitStrength(value: value, kept: recent.filter { $0 }.count, counted: recent.count, total: total)
        }
    }
}

extension HabitStrength {
    /// The few steps to put attention on: the ones closest to holding by themselves.
    static let focusCount = 3

    static func focus(_ steps: [String], automatic: Set<String>, strengths: [String: HabitStrength]) -> Set<String> {
        let open = steps.enumerated().filter { !automatic.contains($0.element) && strengths[$0.element]?.isStrong != true }
        let ranked = open.sorted { a, b in
            let x = strengths[a.element]?.value ?? 0, y = strengths[b.element]?.value ?? 0
            return x == y ? a.offset < b.offset : x > y
        }
        return Set(ranked.prefix(focusCount).map(\.element))
    }

    /// Days a routine has been left alone, when it was kept before and nothing is ticked today. Nil when there is nothing to come back from.
    static func gap(_ steps: [String], on dateKey: String, logs: [String: DailyLog]) -> Int? {
        let steps = Set(steps)
        func kept(_ key: String) -> Bool { !steps.isDisjoint(with: logs[key]?.completedHabitIds ?? []) }
        guard !kept(dateKey), let last = logs.values.filter({ $0.date < dateKey && kept($0.date) }).map(\.date).max() else { return nil }
        var key = DateKeys.addDays(last, 1), missed = 0
        while key < dateKey {
            if logs[key]?.rest != true { missed += 1 }
            key = DateKeys.addDays(key, 1)
        }
        return missed == 0 ? nil : missed
    }
}
