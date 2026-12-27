import Foundation

enum DayLevel: Int, Codable, CaseIterable, Identifiable, Hashable {
    case low, middle, high
    var id: Int { rawValue }
}

/// What the user chose for one day. Days without a plan keep the 15-rite scoring.
struct DayPlan: Codable, Hashable {
    var sleep: DayLevel
    var energy: DayLevel
    /// The stat the day is for.
    var aim: Stat
    /// How much to fit in, on top of what sleep and energy allow.
    var fullness: DayLevel = .middle
    /// Kinds of rites the user asked to have in it.
    var include: [RiteCategory] = []
    var riteIds: [String]
    /// "Not today": no longer suggested, but still counted as open.
    var setAsideIds: [String] = []

    static let minimumRites = 3

    var rites: [Rite] {
        let ids = Set(riteIds)
        return RiteCatalog.rites.filter { ids.contains($0.id) && !$0.negative }
    }

    /// A day that calls for the easy versions.
    var gentle: Bool { sleep.rawValue + energy.rawValue <= 1 }

    static let aims: [(stat: Stat, title: String)] = [
        (.fog, "Clear my head"), (.focus, "Focus"), (.body, "Move my body"),
        (.calm, "Slow down"), (.social, "See people"), (.discipline, "Get in order"),
    ]
}

extension DayPlan {
    /// Plans saved before fullness and categories existed still open.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sleep = try c.decode(DayLevel.self, forKey: .sleep)
        energy = try c.decode(DayLevel.self, forKey: .energy)
        aim = try c.decode(Stat.self, forKey: .aim)
        fullness = try c.decodeIfPresent(DayLevel.self, forKey: .fullness) ?? .middle
        include = try c.decodeIfPresent([RiteCategory].self, forKey: .include) ?? []
        riteIds = try c.decode([String].self, forKey: .riteIds)
        setAsideIds = try c.decodeIfPresent([String].self, forKey: .setAsideIds) ?? []
    }
}

extension DailyLog {
    /// The plan this day is scored by, if it still names rites that exist.
    var activePlan: DayPlan? {
        guard let plan, !plan.rites.isEmpty else { return nil }
        return plan
    }
}

/// Picks a varied set of rites from a few answers. Plain rules, nothing leaves the Mac.
enum PlanMaker {
    struct Context {
        var phase: DayPhase
        var hour: Int
        var completed: Set<String> = []
        /// Days kept in the last two weeks, by rite.
        var recent: [String: Int] = [:]
        /// Everything ever kept.
        var known: Set<String> = []
    }

    /// Rites per block: about 10 on a rough day, 22 on a strong one, then scaled by fullness.
    static func size(_ plan: DayPlan) -> [RiteSlot: Int] {
        let base: (Int, Int, Int)
        switch plan.sleep.rawValue + plan.energy.rawValue {
        case 0: base = (3, 4, 3)
        case 1: base = (4, 5, 4)
        case 2: base = (4, 7, 5)
        case 3: base = (5, 8, 5)
        default: base = (6, 10, 6)
        }
        let scale = [0.6, 1.0, 1.4][plan.fullness.rawValue]
        func scaled(_ count: Int) -> Int { max(2, Int((Double(count) * scale).rounded())) }
        return [.morning: scaled(base.0), .day: scaled(base.1), .night: scaled(base.2)]
    }

    /// Rite IDs for the answers in `answers`; its own rite list is ignored.
    static func suggest(_ answers: DayPlan, context: Context) -> [String] {
        var sizes = size(answers)
        // A block that has passed is not planned after the fact, but the early evening still has room for some of the day.
        switch context.phase {
        case .morning: break
        case .day: sizes[.morning] = 0
        case .night:
            sizes[.morning] = 0
            sizes[.day] = isEvening(context.hour) ? ((sizes[.day] ?? 0) + 1) / 2 : 0
        }

        var chosen = Set(RiteCatalog.rites.filter { !$0.negative && context.completed.contains($0.id) }.map(\.id))
        for slot in DailyProgress.blocks {
            let wanted = sizes[slot] ?? 0
            guard wanted > 0 else { continue }
            var picked = RiteCatalog.rites(slot: slot).filter { chosen.contains($0.id) }
            var pool = candidates(slot, answers, context).filter { !chosen.contains($0.id) }

            func take(_ rite: Rite) {
                picked.append(rite)
                chosen.insert(rite.id)
                pool.removeAll { $0.id == rite.id }
            }
            // Everything asked for by name gets in first.
            for category in answers.include where !picked.contains(where: { $0.category == category }) {
                let match = highestFirst(pool.filter { $0.category == category }) { score($0, answers, context) }.first
                if let match, picked.count < wanted { take(match) }
            }
            while picked.count < wanted {
                let open = pool.filter { !clashes($0, with: chosen, answers) }
                // Each further rite of one kind is worth less, so a day stays varied.
                let best = highestFirst(open) { rite in
                    let same = picked.filter { $0.category == rite.category }.count
                    return score(rite, answers, context) - Double(same * 9)
                }.first
                guard let best else { break }
                take(best)
            }
        }
        return RiteCatalog.rites.map(\.id).filter(chosen.contains)
    }

    /// Replacements from the same block, the same kind first.
    static func alternatives(to rite: Rite, plan: DayPlan, context: Context) -> [Rite] {
        let others = Set(plan.riteIds).union(context.completed).subtracting([rite.id])
        let ranked = highestFirst(candidates(rite.slot, plan, context)) { score($0, plan, context) }
            .filter { $0.id != rite.id && !others.contains($0.id) && !clashes($0, with: others, plan) }
        return ranked.filter { $0.category == rite.category } + ranked.filter { $0.category != rite.category }
    }

    /// A few more things that would fit, one of each kind.
    static func ideas(_ slot: RiteSlot, plan: DayPlan, context: Context, limit: Int = 3) -> [Rite] {
        let taken = Set(plan.riteIds).union(context.completed)
        var kinds = Set<RiteCategory>()
        return highestFirst(candidates(slot, plan, context)) { score($0, plan, context) }
            .filter { !taken.contains($0.id) && !clashes($0, with: taken, plan) && kinds.insert($0.category).inserted }
            .prefix(limit).map { $0 }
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

    private static func candidates(_ slot: RiteSlot, _ plan: DayPlan, _ context: Context) -> [Rite] {
        RiteCatalog.rites(slot: slot).filter { fits($0, hour: context.hour) }
    }

    /// One workout and one sit is plenty, unless the day is meant for sports.
    private static func clashes(_ rite: Rite, with chosen: Set<String>, _ plan: DayPlan) -> Bool {
        guard let kind = rite.guide.kind else { return false }
        let limit = kind == .workout && plan.include.contains(.movement) && !plan.gentle ? 2 : 1
        return RiteCatalog.rites.filter { $0.id != rite.id && chosen.contains($0.id) && $0.guide.kind == kind }.count >= limit
    }

    private static func score(_ rite: Rite, _ plan: DayPlan, _ context: Context) -> Double {
        let capacity = plan.sleep.rawValue + plan.energy.rawValue
        func good(_ stat: Stat) -> Double { Double(stat.inverted ? -rite.effects[stat] : rite.effects[stat]) }
        var total: Double = Stat.allCases.map(good).reduce(0, +) / 4
        total += good(plan.aim) * 1.5
        total += Double(min(context.recent[rite.id] ?? 0, 14)) * 0.8
        if rite.guide.essential { total += 10 }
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
        /// Everything for now is done; the next block opens later.
        case waiting(DayPhase)
        /// The rest was put off with "Not today".
        case setAside(Int)
        /// The night is done, with this many earlier rites left open.
        case closed(Int)
        case complete
    }

    static func step(log: DailyLog, phase: DayPhase, hour: Int) -> Step? {
        guard let plan = log.activePlan else { return nil }
        if let rite = queue(log: log, phase: phase, hour: hour).first {
            return .next(rite, reason: reason(rite, log: log, hour: hour))
        }
        let done = Set(log.completedHabitIds)
        let open = plan.rites.filter { !done.contains($0.id) }
        if open.isEmpty { return .complete }
        let waiting = open.filter { !plan.setAsideIds.contains($0.id) }
        if waiting.isEmpty { return .setAside(open.count) }
        return phase == .night ? .closed(waiting.count) : .waiting(.night)
    }

    /// Open planned rites that make sense now, best first.
    static func queue(log: DailyLog, phase: DayPhase, hour: Int) -> [Rite] {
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
            return highestFirst(open) { Double(rank($0, weakest: weakest, hour: hour)) }
        }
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
