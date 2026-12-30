import Foundation

enum DayLevel: Int, Codable, CaseIterable, Identifiable, Hashable {
    case low, middle, high
    var id: Int { rawValue }
}

/// What the user chose for one day. Days without a plan keep the 15-rite scoring.
struct DayPlan: Codable, Hashable {
    var sleep: DayLevel
    var energy: DayLevel
    /// The stats the day is for. Empty means a balanced day.
    var aims: [Stat]
    /// How much to fit in, on top of what sleep and energy allow.
    var fullness: DayLevel = .middle
    /// Kinds of rites the user asked to have in it.
    var include: [RiteCategory] = []
    /// What makes the day full: the daily basics and a few priorities.
    var riteIds: [String]
    /// Worth doing if there is time. Never counted against the day.
    var bonusIds: [String] = []
    /// "Not today": no longer suggested, but still counted as open.
    var setAsideIds: [String] = []
    /// Steps toward a pursuit that count today. Steps that are a rite are in `riteIds`.
    var goalStepIds: [String] = []

    static let minimumRites = 1

    var rites: [Rite] {
        let ids = Set(riteIds)
        return RiteCatalog.rites.filter { ids.contains($0.id) && !$0.negative }
    }

    var bonusRites: [Rite] {
        let ids = Set(bonusIds).subtracting(riteIds)
        return RiteCatalog.rites.filter { ids.contains($0.id) && !$0.negative }
    }

    /// How many things make the day full. Pursuits deleted later still count, so old scores hold.
    var size: Int { rites.count + Set(goalStepIds).count }

    /// A day that calls for the easy versions.
    var gentle: Bool { sleep.rawValue + energy.rawValue <= 1 }

    static let aimChoices: [(stat: Stat, title: String)] = [
        (.fog, "Clear my head"), (.focus, "Focus"), (.body, "Move my body"),
        (.calm, "Slow down"), (.social, "See people"), (.discipline, "Get in order"),
    ]
}

extension DayPlan {
    private enum OldKeys: String, CodingKey { case aim }

    /// Plans saved before fullness, categories and several aims existed still open.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sleep = try c.decode(DayLevel.self, forKey: .sleep)
        energy = try c.decode(DayLevel.self, forKey: .energy)
        if let several = try c.decodeIfPresent([Stat].self, forKey: .aims) {
            aims = several
        } else {
            aims = [try decoder.container(keyedBy: OldKeys.self).decode(Stat.self, forKey: .aim)]
        }
        fullness = try c.decodeIfPresent(DayLevel.self, forKey: .fullness) ?? .middle
        include = try c.decodeIfPresent([RiteCategory].self, forKey: .include) ?? []
        riteIds = try c.decode([String].self, forKey: .riteIds)
        bonusIds = try c.decodeIfPresent([String].self, forKey: .bonusIds) ?? []
        setAsideIds = try c.decodeIfPresent([String].self, forKey: .setAsideIds) ?? []
        goalStepIds = try c.decodeIfPresent([String].self, forKey: .goalStepIds) ?? []
    }
}

extension DailyLog {
    /// The plan this day is scored by, if it still names rites that exist.
    var activePlan: DayPlan? {
        guard let plan, plan.size > 0 else { return nil }
        return plan
    }
}

/// Builds a short plan: the daily basics, a few priorities, and extras for spare time.
/// Plain rules, nothing leaves the Mac.
enum PlanMaker {
    struct Context {
        var phase: DayPhase
        var hour: Int
        var completed: Set<String> = []
        /// Days kept in the last two weeks, by rite.
        var recent: [String: Int] = [:]
        /// Everything ever kept.
        var known: Set<String> = []
        var essentials: Set<String> = Set(RiteCatalog.defaultEssentials)
        /// Pursuit steps still owed this week, the most pressing first.
        var pursuitsDue: [PursuitTask] = []
        /// Pursuit steps already done today.
        var pursuitsDone: [PursuitTask] = []
    }

    struct Suggestion: Equatable {
        var rites: [String]
        var bonus: [String]
        /// Pursuit steps that are not rites. The ones that are rites are in `rites`.
        var pursuitSteps: [String] = []
    }

    /// How many priorities to suggest on top of the basics. Generous on purpose, and more with
    /// every aim: taking something out is quicker than looking for something to add.
    static func priorityCount(_ plan: DayPlan, _ context: Context) -> Int {
        let base = [3, 3, 4, 5, 6][plan.sleep.rawValue + plan.energy.rawValue] + [-1, 0, 2][plan.fullness.rawValue]
        let more = extraAims(plan)
        guard context.phase == .night else { return min(12, base + more * (plan.gentle ? 1 : 2)) }
        // An evening is short, and a late night shorter still.
        return isEvening(context.hour) ? min(base, 4) + more : min(base, 2) + (more + 1) / 2
    }

    static func bonusCount(_ plan: DayPlan, _ context: Context) -> Int {
        let base = (plan.gentle ? 4 : 6) + [-2, 0, 2][plan.fullness.rawValue]
        let more = extraAims(plan)
        guard context.phase == .night else { return min(14, base + more * 2) }
        return isEvening(context.hour) ? min(base, 6) + more * 2 : min(base, 3) + (more + 1) / 2
    }

    private static func extraAims(_ plan: DayPlan) -> Int { max(0, plan.aims.count - 1) }

    /// Whether a rite can still be planned: its block is not over and the hour suits it.
    static func isOpen(_ rite: Rite, _ context: Context) -> Bool {
        guard fits(rite, hour: context.hour) else { return false }
        switch rite.slot {
        case .morning: return context.phase == .morning
        case .day: return context.phase != .night || isEvening(context.hour)
        case .night: return true
        case .weather: return false
        }
    }

    /// A plan for the answers in `answers`; its own rite lists are ignored.
    static func suggest(_ answers: DayPlan, context: Context) -> Suggestion {
        let positive = RiteCatalog.rites.filter { !$0.negative }
        // What is already done belongs to the day, and so do the basics that are still possible.
        var chosen = Set(positive.filter {
            context.completed.contains($0.id) || (context.essentials.contains($0.id) && isOpen($0, context))
        }.map(\.id))
        // Steps toward a pursuit come before ordinary priorities. A basic is in the day anyway.
        let owed = context.pursuitsDue.filter { task in
            task.step.rite.map { !chosen.contains($0.id) && isOpen($0, context) && !($0.guide.effort == .hard && answers.gentle) } ?? true
        }
        let served = context.pursuitsDone.filter { !($0.step.riteId.map(context.essentials.contains) ?? false) }.count
        let pursuits = context.pursuitsDone + PursuitGuide.pick(owed, limit: max(0, PursuitGuide.perDay - served), gentle: answers.gentle, hour: context.hour)
        chosen.formUnion(pursuits.compactMap(\.step.riteId))
        let pursuitWorkout = pursuits.contains { $0.step.riteId == nil && $0.step.needsRest }
        var priorities = positive.filter { chosen.contains($0.id) && !context.essentials.contains($0.id) }
        // A long list must not fall back on things that need gear or that a rough day cannot carry.
        var pool = positive.filter {
            !chosen.contains($0.id) && !context.essentials.contains($0.id) && isOpen($0, context)
                && !($0.guide.special && !context.known.contains($0.id)) && !($0.guide.effort == .hard && answers.gentle)
        }

        func pick(from open: [Rite], beside picked: [Rite], after earlier: [Rite] = []) -> Rite? {
            // With several aims, each pick serves the one that has got the least so far.
            let served = answers.aims.map { aim in (picked + earlier).map { gain($0, aim) }.reduce(0, +) }
            let next = served.min().flatMap { served.firstIndex(of: $0) }.map { [answers.aims[$0]] } ?? []
            return highestFirst(open.filter { !clashes($0, with: chosen, answers, pursuitWorkout: pursuitWorkout) }) { rite in
                // Each further rite of one kind or block is worth less, so a short list stays varied.
                let sameKind = picked.filter { $0.category == rite.category }.count
                let sameBlock = picked.filter { $0.slot == rite.slot }.count
                let offAim = next.contains { gain(rite, $0) <= 0 } ? 40 : 0
                return score(rite, answers, context, aims: next) - Double(sameKind * 24 + sameBlock * 2 + offAim)
            }.first
        }

        let wanted = max(priorityCount(answers, context), min(priorities.count + 1, 3))
        // Kinds asked for by name go first.
        for category in answers.include where priorities.count < wanted && !priorities.contains(where: { $0.category == category }) {
            guard let rite = pick(from: pool.filter { $0.category == category }, beside: priorities) else { continue }
            priorities.append(rite); chosen.insert(rite.id); pool.removeAll { $0.id == rite.id }
        }
        while priorities.count < wanted, let rite = pick(from: pool, beside: priorities) {
            priorities.append(rite); chosen.insert(rite.id); pool.removeAll { $0.id == rite.id }
        }

        var bonus: [Rite] = []
        while bonus.count < bonusCount(answers, context), let rite = pick(from: pool, beside: bonus, after: priorities) {
            bonus.append(rite); pool.removeAll { $0.id == rite.id }
        }
        let extra = Set(bonus.map(\.id))
        return Suggestion(
            rites: positive.map(\.id).filter(chosen.contains),
            bonus: positive.map(\.id).filter(extra.contains),
            pursuitSteps: pursuits.filter { $0.step.riteId == nil }.map(\.id)
        )
    }

    /// Other priorities that would fit now, the same kind first.
    static func alternatives(to rite: Rite, plan: DayPlan, context: Context) -> [Rite] {
        let others = Set(plan.riteIds).union(context.completed).union(context.essentials).subtracting([rite.id])
        let open = RiteCatalog.rites.filter {
            $0.id != rite.id && $0.slot == rite.slot && !others.contains($0.id)
                && fits($0, hour: context.hour) && !clashes($0, with: others, plan)
        }
        let ranked = highestFirst(open) { score($0, plan, context, aims: plan.aims) }
        return ranked.filter { $0.category == rite.category } + ranked.filter { $0.category != rite.category }
    }

    static func isLateForCaffeine(_ hour: Int) -> Bool { hour >= 14 || hour < DateKeys.dayStartHour }

    /// 20:00 to 21:59: late, but not yet bedtime.
    static func isEvening(_ hour: Int) -> Bool { (20..<22).contains(hour) }

    /// Whether a day rite still makes sense at this hour.
    static func fits(_ rite: Rite, hour: Int) -> Bool {
        if rite.id == RiteCatalog.coffeeID && isLateForCaffeine(hour) { return false }
        guard rite.slot == .day else { return true }
        let late = hour >= 17 || hour < DateKeys.dayStartHour
        if late && rite.guide.daytimeOnly { return false }
        return !((hour >= 20 || hour < DateKeys.dayStartHour) && rite.guide.effort == .hard)
    }

    /// One workout and one sit is plenty, unless the day is meant for sports.
    private static func clashes(_ rite: Rite, with chosen: Set<String>, _ plan: DayPlan, pursuitWorkout: Bool = false) -> Bool {
        guard let kind = rite.guide.kind else { return false }
        let limit = kind == .workout && plan.include.contains(.movement) && !plan.gentle ? 2 : 1
        let taken = RiteCatalog.rites.filter { $0.id != rite.id && chosen.contains($0.id) && $0.guide.kind == kind }.count
        return taken + (kind == .workout && pursuitWorkout ? 1 : 0) >= limit
    }

    /// What a rite does for a stat, counted up when it is good.
    private static func gain(_ rite: Rite, _ stat: Stat) -> Double {
        Double(stat.inverted ? -rite.effects[stat] : rite.effects[stat])
    }

    private static func score(_ rite: Rite, _ plan: DayPlan, _ context: Context, aims: [Stat]) -> Double {
        let capacity = plan.sleep.rawValue + plan.energy.rawValue
        var total: Double = Stat.allCases.map { gain(rite, $0) }.reduce(0, +) / 4
        if !aims.isEmpty { total += aims.map { gain(rite, $0) }.reduce(0, +) / Double(aims.count) * 1.5 }
        total += Double(min(context.recent[rite.id] ?? 0, 14)) * 0.8
        if rite.slot == .day { total += 4 }
        if rite.guide.special && !context.known.contains(rite.id) { total -= 40 }
        if plan.include.contains(rite.category) { total += 12 }
        switch rite.guide.effort {
        case .hard: total += capacity <= 1 ? -30 : (capacity >= 3 ? 6 : 0)
        case .medium: total += capacity <= 1 ? -8 : 0
        case .light: break
        }
        return total
    }
}

/// Ties keep the catalog order, so the same answers always give the same plan.
private func highestFirst(_ rites: [Rite], by score: (Rite) -> Double) -> [Rite] {
    let scored: [(offset: Int, score: Double)] = rites.enumerated().map { ($0.offset, score($0.element)) }
    let ordered = scored.sorted { a, b in a.score == b.score ? a.offset < b.offset : a.score > b.score }
    return ordered.map { rites[$0.offset] }
}

/// Decides the one thing to show next.
enum DayGuide {
    enum Step: Equatable {
        case next(Rite, reason: String)
        case pursuit(PursuitTask)
        /// Everything for now is done; the next block opens later.
        case waiting(DayPhase)
        /// The rest was put off with "Not today".
        case setAside(Int)
        /// The night is done, with this many earlier rites left open.
        case closed(Int)
        case complete
    }

    /// `pursuits` are the pursuit steps in today's plan.
    static func step(log: DailyLog, phase: DayPhase, hour: Int, essentials: Set<String> = Set(RiteCatalog.defaultEssentials), pursuits: [PursuitTask] = []) -> Step? {
        guard let plan = log.activePlan else { return nil }
        let openPursuits = pursuits.filter { !$0.step.isDone(in: log) }
        let rite = queue(log: log, phase: phase, hour: hour, essentials: essentials).first
        if let task = openPursuits.first(where: { !plan.setAsideIds.contains($0.id) && PursuitGuide.fits($0, hour: hour) }), pursuitsFirst(rite, phase, essentials) {
            return .pursuit(task)
        }
        if let rite {
            return .next(rite, reason: essentials.contains(rite.id) ? "One of your daily basics. \(rite.detail)" : reason(rite, log: log, hour: hour))
        }
        let done = Set(log.completedHabitIds)
        let open = plan.rites.filter { !done.contains($0.id) }
        let left = open.map(\.id) + openPursuits.map(\.id)
        if left.isEmpty { return .complete }
        let waiting = left.filter { !plan.setAsideIds.contains($0) }
        if waiting.isEmpty { return .setAside(left.count) }
        return phase == .night ? .closed(waiting.count) : .waiting(.night)
    }

    /// Pursuit steps wait for the morning and the basics, then go ahead of the other priorities.
    private static func pursuitsFirst(_ rite: Rite?, _ phase: DayPhase, _ essentials: Set<String>) -> Bool {
        guard let rite else { return true }
        if phase == .morning && rite.slot == .morning { return false }
        return !essentials.contains(rite.id) || rite.guide.allDay || rite.guide.closesDay
    }

    /// Open planned rites that make sense now: basics first, then priorities.
    static func queue(log: DailyLog, phase: DayPhase, hour: Int, essentials: Set<String> = Set(RiteCatalog.defaultEssentials)) -> [Rite] {
        guard let plan = log.activePlan else { return [] }
        let done = Set(log.completedHabitIds), aside = Set(plan.setAsideIds)
        let slots: [RiteSlot] = switch phase {
        case .morning: [.morning, .day]
        case .day: [.day, .morning]
        case .night: PlanMaker.isEvening(hour) ? [.day, .night] : [.night]
        }
        let weakest = weakestStat(log)
        return slots.flatMap { slot -> [Rite] in
            let open = plan.rites.filter { $0.slot == slot && !done.contains($0.id) && !aside.contains($0.id) && (phase != .night || PlanMaker.fits($0, hour: hour)) }
            return highestFirst(open) { rite in
                let value = rank(rite, weakest: weakest, hour: hour)
                return Double(value > -100 && essentials.contains(rite.id) ? value + 100 : value)
            }
        }
    }

    /// Something for spare time once the plan is done.
    static func bonus(log: DailyLog, hour: Int) -> Rite? {
        let done = Set(log.completedHabitIds)
        return log.activePlan?.bonusRites.first { !done.contains($0.id) && PlanMaker.fits($0, hour: hour) }
    }

    static func weakestStat(_ log: DailyLog) -> Stat {
        let stats = PlayerStats.compute(log: log)
        func health(_ stat: Stat) -> Int { stat.inverted ? 100 - stats[stat] : stats[stat] }
        return Stat.allCases.min { health($0) < health($1) } ?? .fog
    }

    private static func rank(_ rite: Rite, weakest: Stat, hour: Int) -> Int {
        // The last thing before bed, and coffee once it is too late for it, go to the back.
        if rite.guide.closesDay { return -1000 }
        if rite.id == RiteCatalog.coffeeID && PlanMaker.isLateForCaffeine(hour) { return -500 }
        if !PlanMaker.fits(rite, hour: hour) { return -300 }
        if rite.guide.allDay { return -200 }
        let effect = rite.effects[weakest]
        return weakest.inverted ? -effect : effect
    }

    static func reason(_ rite: Rite, log: DailyLog, hour: Int) -> String {
        if rite.id == RiteCatalog.coffeeID && PlanMaker.isLateForCaffeine(hour) {
            return "It is late for caffeine, and it could cost you sleep. Swap it or leave it out."
        }
        let change = PlayerStats.preview(toggling: rite.id, in: log)
        let weakest = weakestStat(log)
        if let delta = change[weakest], weakest.isGood(delta) {
            return weakest == .fog
                ? "Fog is your weakest point right now. This clears \(abs(delta))."
                : "\(weakest.name) is your lowest stat right now. This adds \(delta)."
        }
        let best = Stat.allCases
            .compactMap { stat in change[stat].flatMap { stat.isGood($0) ? (stat, abs($0)) : nil } }
            .max { $0.1 < $1.1 }
        guard let best else { return rite.detail }
        return best.0 == .fog ? "Clears \(best.1) of the fog." : "Adds \(best.1) to \(best.0.name)."
    }
}
