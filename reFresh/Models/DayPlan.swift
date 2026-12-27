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

    /// How long a rite takes on this day.
    func minutes(_ rite: Rite) -> Int { gentle ? rite.guide.easyMinutes : rite.guide.minutes }

    static let aims: [(stat: Stat, title: String)] = [
        (.fog, "Clear my head"), (.focus, "Focus"), (.body, "Move my body"),
        (.calm, "Slow down"), (.social, "See people"), (.discipline, "Get in order"),
    ]
}

extension DailyLog {
    /// The plan this day is scored by, if it still names rites that exist.
    var activePlan: DayPlan? {
        guard let plan, !plan.rites.isEmpty else { return nil }
        return plan
    }
}

/// Picks a realistic set of rites from three answers. Plain rules, nothing leaves the Mac.
enum PlanMaker {
    struct Context {
        var phase: DayPhase
        var hour: Int
        var completed: Set<String> = []
        /// Days kept in the last two weeks, by rite.
        var recent: [String: Int] = [:]
    }

    /// Rites per block, from a rough day (6) to a strong one (15).
    static func size(sleep: DayLevel, energy: DayLevel) -> [RiteSlot: Int] {
        switch sleep.rawValue + energy.rawValue {
        case 0: return [.morning: 2, .day: 2, .night: 2]
        case 1: return [.morning: 3, .day: 2, .night: 3]
        case 2: return [.morning: 3, .day: 4, .night: 3]
        case 3: return [.morning: 4, .day: 4, .night: 4]
        default: return [.morning: 5, .day: 5, .night: 5]
        }
    }

    static func suggest(sleep: DayLevel, energy: DayLevel, aim: Stat, context: Context) -> [String] {
        let sizes = size(sleep: sleep, energy: energy)
        var chosen = Set(RiteCatalog.rites.filter { !$0.negative && context.completed.contains($0.id) }.map(\.id))
        // A block that has passed is not planned after the fact.
        let open: [RiteSlot] = switch context.phase {
        case .morning: [.morning, .day, .night]
        case .day: [.day, .night]
        case .night: [.night]
        }
        for slot in open {
            let wanted = open.count == 1 ? max(DayPlan.minimumRites, sizes[slot] ?? 0) : sizes[slot] ?? 0
            for rite in ranked(slot, sleep: sleep, energy: energy, aim: aim, context: context) {
                if RiteCatalog.rites(slot: slot).filter({ chosen.contains($0.id) }).count >= wanted { break }
                if chosen.contains(rite.id) || clashes(rite, with: chosen) { continue }
                if rite.id == RiteCatalog.coffeeID && isLateForCaffeine(context.hour) { continue }
                chosen.insert(rite.id)
            }
        }
        return RiteCatalog.rites.map(\.id).filter(chosen.contains)
    }

    /// The best rites from the same block that are not planned or done yet.
    static func alternatives(to rite: Rite, plan: DayPlan, context: Context) -> [Rite] {
        let others = Set(plan.riteIds).union(context.completed).subtracting([rite.id])
        return ranked(rite.slot, sleep: plan.sleep, energy: plan.energy, aim: plan.aim, context: context).filter {
            $0.id != rite.id && !others.contains($0.id) && !clashes($0, with: others)
                && !($0.id == RiteCatalog.coffeeID && isLateForCaffeine(context.hour))
        }
    }

    static func isLateForCaffeine(_ hour: Int) -> Bool { hour >= 14 || hour < DateKeys.dayStartHour }

    /// One workout and one sit is plenty for a suggested day.
    private static func clashes(_ rite: Rite, with chosen: Set<String>) -> Bool {
        guard let kind = rite.guide.kind else { return false }
        return RiteCatalog.rites.contains { $0.id != rite.id && chosen.contains($0.id) && $0.guide.kind == kind }
    }

    private static func ranked(_ slot: RiteSlot, sleep: DayLevel, energy: DayLevel, aim: Stat, context: Context) -> [Rite] {
        let capacity = sleep.rawValue + energy.rawValue
        func score(_ rite: Rite) -> Double {
            func good(_ stat: Stat) -> Double { Double(stat.inverted ? -rite.effects[stat] : rite.effects[stat]) }
            var total = Stat.allCases.map(good).reduce(0, +) / 4 + good(aim) * 1.5
            total += Double(min(context.recent[rite.id] ?? 0, 14)) * 0.8
            if rite.guide.essential { total += 10 }
            switch rite.guide.effort {
            case .hard: total += capacity <= 1 ? -30 : (capacity >= 3 ? 6 : 0)
            case .medium: total += capacity <= 1 ? -8 : 0
            case .light: break
            }
            return total
        }
        return highestFirst(RiteCatalog.rites(slot: slot), by: score)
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
        case .night: [.night]
        }
        let weakest = weakestStat(log)
        return slots.flatMap { slot -> [Rite] in
            let open = plan.rites.filter { $0.slot == slot && !done.contains($0.id) && !aside.contains($0.id) }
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
