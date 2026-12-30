import Foundation

/// How far away a goal is.
enum GoalRange: String, Codable, CaseIterable, Identifiable, Hashable {
    case short, medium, long
    var id: String { rawValue }

    var title: String {
        switch self {
        case .short: return "Short range"
        case .medium: return "Medium range"
        case .long: return "Long range"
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

enum GoalStatus: String, Codable, Hashable {
    /// Its steps are offered to the day.
    case active
    case later, reached
}

struct GoalMilestone: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var reachedOn: String?
}

/// Something small to do a few times a week.
struct GoalStep: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var perWeek = 2
    /// Hard on the body, so never two days in a row.
    var needsRest = false
    /// The rite that is this step. Keeping the rite counts, and nothing is ticked twice.
    var riteId: String?

    var rite: Rite? { riteId.flatMap(RiteCatalog.rite) }

    func isDone(in log: DailyLog?) -> Bool {
        guard let log else { return false }
        return log.goalStepIds.contains(id) || riteId.map(log.completedHabitIds.contains) == true
    }
}

struct GoalNote: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var date: String
    var text: String
}

/// One number to watch, like dunks out of ten.
struct GoalMeasure: Codable, Hashable {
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

struct Goal: Codable, Hashable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var why = ""
    var range: GoalRange = .medium
    var dueDate: String?
    var status: GoalStatus = .active
    var createdOn: String
    var milestones: [GoalMilestone] = []
    var steps: [GoalStep] = []
    var measure: GoalMeasure?
    /// Newest first.
    var notes: [GoalNote] = []

    /// A few at a time, or the goals become one more long list.
    static let activeLimit = 3

    var name: String { title.trimmingCharacters(in: .whitespaces).isEmpty ? "Untitled goal" : title }
    var nextMilestone: GoalMilestone? { milestones.first { $0.reachedOn == nil } }
    var reachedMilestones: Int { milestones.filter { $0.reachedOn != nil }.count }
}

extension Goal {
    /// Fields a later version adds or renames must not cost the user what they wrote.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        why = try c.decodeIfPresent(String.self, forKey: .why) ?? ""
        range = (try? c.decodeIfPresent(GoalRange.self, forKey: .range)) ?? .medium
        dueDate = try c.decodeIfPresent(String.self, forKey: .dueDate)
        status = (try? c.decodeIfPresent(GoalStatus.self, forKey: .status)) ?? .later
        createdOn = try c.decodeIfPresent(String.self, forKey: .createdOn) ?? DateKeys.currentDayKey()
        milestones = try c.decodeIfPresent([GoalMilestone].self, forKey: .milestones) ?? []
        steps = try c.decodeIfPresent([GoalStep].self, forKey: .steps) ?? []
        measure = try c.decodeIfPresent(GoalMeasure.self, forKey: .measure)
        notes = try c.decodeIfPresent([GoalNote].self, forKey: .notes) ?? []
    }
}

/// A step together with the goal it serves.
struct GoalTask: Hashable, Identifiable {
    var goal: Goal
    var step: GoalStep
    var id: String { step.id }
    var title: String { step.title.trimmingCharacters(in: .whitespaces).isEmpty ? (step.rite?.title ?? "Untitled step") : step.title }
}

/// Weekly targets, and which steps a day should offer.
enum GoalGuide {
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
    static func count(_ step: GoalStep, weekOf dateKey: String, logs: [String: DailyLog]) -> Int {
        week(of: dateKey).filter { step.isDone(in: logs[$0]) }.count
    }

    static func tasks(_ goals: [Goal]) -> [GoalTask] {
        goals.filter { $0.status == .active }.flatMap { goal in goal.steps.map { GoalTask(goal: goal, step: $0) } }
    }

    /// Steps still owed this week and possible today, the most pressing first.
    static func due(_ goals: [Goal], on dateKey: String, logs: [String: DailyLog]) -> [GoalTask] {
        let all = tasks(goals)
        let yesterday = logs[DateKeys.addDays(dateKey, -1)], today = logs[dateKey]
        let resting = all.contains { $0.step.needsRest && ($0.step.isDone(in: yesterday) || $0.step.isDone(in: today)) }
        let daysLeft = DateKeys.daysBetween(dateKey, DateKeys.addDays(weekStart(dateKey), 7))
        let open: [(offset: Int, task: GoalTask, pressure: Double)] = all.enumerated().compactMap { offset, task in
            let owed = task.step.perWeek - count(task.step, weekOf: dateKey, logs: logs)
            guard owed > 0, !task.step.isDone(in: today), !(task.step.needsRest && resting) else { return nil }
            return (offset, task, Double(owed) / Double(max(1, daysLeft)))
        }
        return open.sorted { $0.pressure == $1.pressure ? $0.offset < $1.offset : $0.pressure > $1.pressure }.map(\.task)
    }

    /// Up to `limit` of them: different goals first, and one hard session at most.
    static func pick(_ due: [GoalTask], limit: Int, gentle: Bool, hour: Int) -> [GoalTask] {
        var open = due.filter { fits($0, hour: hour) && !(gentle && $0.step.needsRest) }
        var picked: [GoalTask] = []
        while picked.count < limit, !open.isEmpty {
            let index = open.firstIndex { task in !picked.contains { $0.goal.id == task.goal.id } } ?? 0
            let task = open.remove(at: index)
            picked.append(task)
            if task.step.needsRest { open.removeAll { $0.step.needsRest } }
        }
        return picked
    }

    /// Nothing hard in the evening, and nothing new at bedtime.
    static func fits(_ task: GoalTask, hour: Int) -> Bool {
        if hour >= 22 || hour < DateKeys.dayStartHour { return false }
        return !(task.step.needsRest && hour >= 20)
    }
}

/// Filled-in goals to start from. Everything in them can be changed.
enum GoalExample: CaseIterable, Identifiable {
    case dunk, band
    var id: Self { self }

    var title: String {
        switch self {
        case .dunk: return "Dunk consistently"
        case .band: return "Join a band"
        }
    }

    var symbol: String {
        switch self {
        case .dunk: return "basketball.fill"
        case .band: return "music.mic"
        }
    }

    func goal(on dateKey: String) -> Goal {
        switch self {
        case .dunk:
            return Goal(
                title: title, range: .long, createdOn: dateKey,
                milestones: ["Touch the rim", "Hang on the rim", "Dunk a smaller ball", "First real dunk", "Dunk in a game"].map { GoalMilestone(title: $0) },
                steps: [
                    GoalStep(title: "Jump training", perWeek: 2, needsRest: true),
                    GoalStep(title: "Leg strength", perWeek: 1, needsRest: true),
                    GoalStep(title: "Ankle and hip mobility", perWeek: 2),
                ],
                measure: GoalMeasure(name: "Dunks out of 10 tries", target: 8)
            )
        case .band:
            return Goal(
                title: title, range: .medium, createdOn: dateKey,
                milestones: ["Three songs ready to show", "Find out who is looking", "Play with other people once", "Audition", "Join"].map { GoalMilestone(title: $0) },
                steps: [
                    GoalStep(title: "Practice", perWeek: 4, riteId: "rite.music"),
                    GoalStep(title: "Reach out to a musician", perWeek: 1),
                ],
                measure: GoalMeasure(name: "Songs I can play through", target: 10)
            )
        }
    }
}
