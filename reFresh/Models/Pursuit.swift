import Foundation

/// How far away a goal is. Near goals carry the effort, far ones give it direction.
enum GoalRange: String, Codable, CaseIterable, Identifiable, Hashable {
    case short, medium, long
    var id: String { rawValue }

    var title: String {
        switch self {
        case .short: return "Short term"
        case .medium: return "Medium term"
        case .long: return "Long term"
        }
    }

    var span: String {
        switch self {
        case .short: return "Weeks"
        case .medium: return "Months"
        case .long: return "A year or more"
        }
    }
}

/// A mark on the way. Reaching it does not end the pursuit.
struct Goal: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var range: GoalRange = .short
    var dueDate: String?
    var reachedOn: String?
}

extension Goal {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        range = (try? c.decodeIfPresent(GoalRange.self, forKey: .range)) ?? .medium
        dueDate = try c.decodeIfPresent(String.self, forKey: .dueDate)
        reachedOn = try c.decodeIfPresent(String.self, forKey: .reachedOn)
    }
}

/// Nothing here is ever "finished": a pursuit is active or it is resting.
enum PursuitStatus: String, Codable, Hashable {
    /// Its steps are offered to the day.
    case active
    case paused = "later"
}

/// Something small to do a few times a week.
struct PursuitStep: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var perWeek = 2
    /// Hard on the body, so never two days in a row.
    var needsRest = false
    /// The rite that is this step. Keeping the rite counts, and nothing is ticked twice.
    var riteId: String?
    /// When and where it happens, in the user's words.
    var cue = ""
    /// Weekdays it belongs to, Monday 0 to Sunday 6. Empty means any day.
    var days: [Int] = []

    var rite: Rite? { riteId.flatMap(RiteCatalog.rite) }

    func isDone(in log: DailyLog?) -> Bool {
        guard let log else { return false }
        return log.goalStepIds.contains(id) || riteId.map(log.completedHabitIds.contains) == true
    }

    /// The cue as a sentence start, or nil when there is none.
    var cueText: String? {
        let text = cue.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text.prefix(1).uppercased() + text.dropFirst()
    }

    /// Picking days sets the weekly target to match.
    mutating func toggleDay(_ day: Int) {
        if days.contains(day) { days.removeAll { $0 == day } } else { days = (days + [day]).sorted() }
        if !days.isEmpty { perWeek = days.count }
    }
}

extension PursuitStep {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        perWeek = min(7, max(1, try c.decodeIfPresent(Int.self, forKey: .perWeek) ?? 2))
        needsRest = try c.decodeIfPresent(Bool.self, forKey: .needsRest) ?? false
        riteId = try c.decodeIfPresent(String.self, forKey: .riteId)
        cue = try c.decodeIfPresent(String.self, forKey: .cue) ?? ""
        days = (try c.decodeIfPresent([Int].self, forKey: .days) ?? []).filter((0..<7).contains)
    }
}

struct PursuitNote: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var date: String
    var text: String
}

/// One number to watch, like dunks out of ten.
struct PursuitMeasure: Codable, Hashable {
    struct Entry: Codable, Hashable, Identifiable {
        var id = UUID().uuidString
        var date: String
        var value: Double
    }

    var name: String
    var target: Double?
    /// Oldest first.
    var entries: [Entry] = []

    /// One number a day: a second one replaces the first.
    mutating func log(_ value: Double, on date: String) {
        entries.removeAll { $0.date == date }
        entries.append(Entry(date: date, value: value))
        entries.sort { $0.date < $1.date }
    }
}

/// Something the user does and means to keep doing, like basketball or a band.
/// Goals live inside it and come and go.
struct Pursuit: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var why = ""
    var status: PursuitStatus = .active
    var createdOn: String
    var goals: [Goal] = []
    var steps: [PursuitStep] = []
    var measure: PursuitMeasure?
    /// Newest first.
    var notes: [PursuitNote] = []

    /// Plans for many things at once stop helping, so only a few are active.
    static let activeLimit = 3

    var name: String { title.trimmingCharacters(in: .whitespaces).isEmpty ? "Untitled pursuit" : title }
    /// The nearest open goal.
    var nextGoal: Goal? { GoalRange.allCases.lazy.compactMap { open($0).first }.first }
    var reachedGoals: [Goal] { goals.filter { $0.reachedOn != nil }.sorted { $0.reachedOn! > $1.reachedOn! } }
    func open(_ range: GoalRange) -> [Goal] { goals.filter { $0.range == range && $0.reachedOn == nil } }

    /// A goal reached in the last week whose range has nothing after it yet.
    func needsNextGoal(on dateKey: String) -> Goal? {
        reachedGoals.first { goal in
            open(goal.range).isEmpty && (0...7).contains(DateKeys.daysBetween(goal.reachedOn!, dateKey))
        }
    }
}

extension Pursuit {
    private enum OldKeys: String, CodingKey { case milestones, range, dueDate }

    /// Fields a later version adds or renames must not cost the user what they wrote.
    /// The first version had one goal on the outside with milestones inside; those become the goals.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        why = try c.decodeIfPresent(String.self, forKey: .why) ?? ""
        status = (try? c.decodeIfPresent(PursuitStatus.self, forKey: .status)) ?? .paused
        createdOn = try c.decodeIfPresent(String.self, forKey: .createdOn) ?? DateKeys.currentDayKey()
        if let saved = try c.decodeIfPresent([Goal].self, forKey: .goals) {
            goals = saved
        } else {
            let old = try decoder.container(keyedBy: OldKeys.self)
            let range = (try? old.decodeIfPresent(GoalRange.self, forKey: .range)) ?? .medium
            goals = (try old.decodeIfPresent([Goal].self, forKey: .milestones) ?? []).map { var goal = $0; goal.range = range; return goal }
            if let due = try old.decodeIfPresent(String.self, forKey: .dueDate), !goals.isEmpty { goals[goals.count - 1].dueDate = due }
        }
        steps = try c.decodeIfPresent([PursuitStep].self, forKey: .steps) ?? []
        measure = try c.decodeIfPresent(PursuitMeasure.self, forKey: .measure)
        notes = try c.decodeIfPresent([PursuitNote].self, forKey: .notes) ?? []
    }
}

/// A step together with the pursuit it serves.
struct PursuitTask: Hashable, Identifiable {
    var pursuit: Pursuit
    var step: PursuitStep
    var id: String { step.id }
    var title: String { step.title.trimmingCharacters(in: .whitespaces).isEmpty ? (step.rite?.title ?? "Untitled step") : step.title }
}

/// Weekly targets, and which steps a day should offer.
enum PursuitGuide {
    /// Few enough that the day still belongs to its basics and priorities.
    static let perDay = 2

    /// Weeks run Monday to Sunday.
    static func weekStart(_ dateKey: String) -> String {
        DateKeys.addDays(dateKey, -DateKeys.daysFromMonday(DateKeys.parseDateKey(dateKey)))
    }

    static func week(of dateKey: String) -> [String] {
        let start = weekStart(dateKey)
        return (0..<7).map { DateKeys.addDays(start, $0) }
    }

    /// Days this week the step was done.
    static func count(_ step: PursuitStep, weekOf dateKey: String, logs: [String: DailyLog]) -> Int {
        week(of: dateKey).filter { step.isDone(in: logs[$0]) }.count
    }

    /// How many weeks in a row met the target. One short week in four is forgiven, so a bad
    /// week is a dent and not a reset. This week counts once it is met.
    static func run(_ step: PursuitStep, since createdOn: String, on dateKey: String, logs: [String: DailyLog]) -> (weeks: Int, hasSpare: Bool) {
        let current = weekStart(dateKey)
        var week = weekStart(createdOn), index = 0, weeks = 0
        var spareUsed: Int?
        func isSpareReady() -> Bool { spareUsed.map { index - $0 >= 4 } ?? true }
        while week < current {
            if count(step, weekOf: week, logs: logs) >= step.perWeek { weeks += 1 }
            else if weeks > 0 && isSpareReady() { spareUsed = index }
            else { weeks = 0; spareUsed = nil }
            week = DateKeys.addDays(week, 7)
            index += 1
        }
        if count(step, weekOf: current, logs: logs) >= step.perWeek { weeks += 1 }
        return (weeks, isSpareReady())
    }

    /// Days on which any of its steps was done, since it began.
    static func sessions(_ pursuit: Pursuit, logs: [String: DailyLog]) -> Int {
        logs.values.filter { log in log.date >= weekStart(pursuit.createdOn) && pursuit.steps.contains { $0.isDone(in: log) } }.count
    }

    static func tasks(_ pursuits: [Pursuit]) -> [PursuitTask] {
        pursuits.filter { $0.status == .active }.flatMap { pursuit in pursuit.steps.map { PursuitTask(pursuit: pursuit, step: $0) } }
    }

    /// Steps still owed this week and possible today, the most pressing first.
    static func due(_ pursuits: [Pursuit], on dateKey: String, logs: [String: DailyLog]) -> [PursuitTask] {
        let all = tasks(pursuits)
        let yesterday = logs[DateKeys.addDays(dateKey, -1)], today = logs[dateKey]
        let resting = all.contains { $0.step.needsRest && ($0.step.isDone(in: yesterday) || $0.step.isDone(in: today)) }
        let daysLeft = DateKeys.daysBetween(dateKey, DateKeys.addDays(weekStart(dateKey), 7))
        let open: [(offset: Int, task: PursuitTask, pressure: Double)] = all.enumerated().compactMap { offset, task in
            let owed = task.step.perWeek - count(task.step, weekOf: dateKey, logs: logs)
            guard owed > 0, !task.step.isDone(in: today), !(task.step.needsRest && resting) else { return nil }
            let pressure = Double(owed) / Double(max(1, daysLeft))
            guard !task.step.days.isEmpty else { return (offset, task, pressure) }
            // Its own day comes first. On other days it waits, unless too few of them are left.
            let weekday = 7 - daysLeft
            if task.step.days.contains(weekday) { return (offset, task, pressure + 1) }
            return task.step.days.filter { $0 > weekday }.count >= owed ? nil : (offset, task, pressure)
        }
        return open.sorted { $0.pressure == $1.pressure ? $0.offset < $1.offset : $0.pressure > $1.pressure }.map(\.task)
    }

    /// Up to `limit` of them: different pursuits first, and one hard session at most.
    static func pick(_ due: [PursuitTask], limit: Int, gentle: Bool, hour: Int, sleep: SleepWindow = SleepWindow()) -> [PursuitTask] {
        var open = due.filter { fits($0, hour: hour, sleep: sleep) && !(gentle && $0.step.needsRest) }
        var picked: [PursuitTask] = []
        while picked.count < limit, !open.isEmpty {
            let index = open.firstIndex { task in !picked.contains { $0.pursuit.id == task.pursuit.id } } ?? 0
            let task = open.remove(at: index)
            picked.append(task)
            if task.step.needsRest { open.removeAll { $0.step.needsRest } }
        }
        return picked
    }

    /// Nothing hard close to bed, and nothing new at bedtime.
    static func fits(_ task: PursuitTask, hour: Int, sleep: SleepWindow = SleepWindow()) -> Bool {
        if hour >= 22 || hour < DateKeys.dayStartHour { return false }
        return !(task.step.needsRest && sleep.isLateForTraining(hour * 60))
    }
}

/// Filled-in pursuits to start from. Everything in them can be changed.
enum PursuitExample: CaseIterable, Identifiable {
    case basketball, band
    var id: Self { self }

    var title: String {
        switch self {
        case .basketball: return "Basketball"
        case .band: return "Playing in a band"
        }
    }

    var symbol: String {
        switch self {
        case .basketball: return "basketball.fill"
        case .band: return "music.mic"
        }
    }

    func pursuit(on dateKey: String) -> Pursuit {
        switch self {
        case .basketball:
            return Pursuit(
                title: title, createdOn: dateKey,
                goals: [
                    Goal(title: "Touch the rim", range: .short),
                    Goal(title: "First real dunk", range: .medium),
                    Goal(title: "Join a club team", range: .medium),
                    Goal(title: "Dunk consistently", range: .long),
                ],
                steps: [
                    PursuitStep(title: "Jump training", perWeek: 2, needsRest: true),
                    PursuitStep(title: "Leg strength", perWeek: 1, needsRest: true),
                    PursuitStep(title: "Ankle and hip mobility", perWeek: 2),
                ],
                measure: PursuitMeasure(name: "Dunks out of 10 tries", target: 8)
            )
        case .band:
            return Pursuit(
                title: title, createdOn: dateKey,
                goals: [
                    Goal(title: "Three songs ready to show", range: .short),
                    Goal(title: "Play with other people once", range: .short),
                    Goal(title: "Join a band", range: .medium),
                    Goal(title: "Play a show together", range: .long),
                ],
                steps: [
                    PursuitStep(title: "Practice", perWeek: 4, riteId: "rite.music"),
                    PursuitStep(title: "Reach out to a musician", perWeek: 1),
                ],
                measure: PursuitMeasure(name: "Songs I can play through", target: 10)
            )
        }
    }
}

/// The findings behind the design, shown in the app. Each one shapes something it does.
struct PursuitFinding: Identifiable {
    var title: String
    var text: String
    var source: String
    var link: String
    var id: String { title }

    static let all = [
        PursuitFinding(title: "Reaching a goal is not the end",
                       text: "People who saw a reached goal as part of a journey kept the behavior up more than those who saw it as a destination. So pursuits never finish, and a reached goal shows how far you came and asks what is next.",
                       source: "Huang & Aaker, 2019", link: "https://bps.org.uk/research-digest/metaphors-matter"),
        PursuitFinding(title: "Near and far goals work together",
                       text: "Close goals mobilize effort better than distant ones alone, and distant ones say what it is for. So a pursuit has short, medium and long term goals.",
                       source: "Bandura & Schunk, 1981; Höchli et al., 2018", link: "https://doi.org/10.3389/fpsyg.2018.01879"),
        PursuitFinding(title: "Decide when and where",
                       text: "Tying an action to a set moment helped across 642 tests. The boost is small to medium, and smaller for exercise. So each step can have its days, a time and a place.",
                       source: "Sheeran, Listrom & Gollwitzer, 2024", link: "https://doi.org/10.1080/10463283.2024.2334563"),
        PursuitFinding(title: "A few at a time",
                       text: "That kind of planning helps one goal much more than many at once. So three pursuits are active, and a day gets two steps at most.",
                       source: "Dalton & Spiller, 2012", link: "https://doi.org/10.1086/664500"),
        PursuitFinding(title: "Write progress down",
                       text: "Tracking progress improved results across 138 studies, more so when it was recorded. So there are weekly counts, one number to follow, and notes.",
                       source: "Harkin et al., 2016", link: "https://eprints.whiterose.ac.uk/id/eprint/87431/"),
        PursuitFinding(title: "Leave room for a bad week",
                       text: "Tough goals with a small, limited reserve kept people going after a miss. So one short week in four does not end your run.",
                       source: "Sharif & Shu, 2017 and 2019", link: "https://anderson-review.ucla.edu/emergency-reserves/"),
        PursuitFinding(title: "Hard training needs a day off",
                       text: "After hard jumping, soreness and jump height take about 48 to 72 hours to recover. So hard steps are never offered two days in a row.",
                       source: "Small recovery studies, for example this one with men and boys", link: "https://pubmed.ncbi.nlm.nih.gov/15817716/"),
    ]
}
