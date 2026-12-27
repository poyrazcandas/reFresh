import Foundation

enum Stat: String, Codable, CaseIterable, Identifiable, Hashable {
    case fog, energy, focus, body, calm, social, discipline

    var id: String { rawValue }

    var name: String {
        switch self {
        case .fog: return "Brain Fog"
        case .energy: return "Energy"
        case .focus: return "Focus"
        case .body: return "Body"
        case .calm: return "Calm"
        case .social: return "Social"
        case .discipline: return "Discipline"
        }
    }

    var shortName: String { self == .fog ? "Fog" : name }

    /// Lower is better only for fog.
    var inverted: Bool { self == .fog }

    func isGood(_ delta: Int) -> Bool { inverted ? delta < 0 : delta > 0 }
}

extension StatDelta {
    subscript(_ stat: Stat) -> Int {
        switch stat {
        case .fog: return fog
        case .energy: return energy
        case .focus: return focus
        case .body: return body
        case .calm: return calm
        case .social: return social
        case .discipline: return discipline
        }
    }

    var nonZero: [(stat: Stat, value: Int)] {
        Stat.allCases.compactMap { self[$0] == 0 ? nil : ($0, self[$0]) }
    }

    /// The effect worth showing when there is only room for one.
    var strongest: (stat: Stat, value: Int)? {
        nonZero.max { abs($0.value) < abs($1.value) }
    }
}

struct PlayerStatsSnapshot: Equatable {
    var rest: Bool
    var readiness: Int
    var values: [Stat: Int]
    var countedRites: Int
    /// How many rites make this day full.
    var targetRites: Int
    var planned: Bool
    var completedCount: Int

    subscript(_ stat: Stat) -> Int { values[stat] ?? 0 }
    var brainFog: Int { self[.fog] }

    var readinessHint: String {
        if rest { return "Rest is the rite" }
        if readiness >= 100 { return "Full day" }
        if readiness >= 75 { return "Fully online" }
        if readiness >= 45 { return "Systems rising" }
        if readiness >= 15 { return "Warming up" }
        return "Cold start"
    }

    func hint(_ stat: Stat) -> String {
        let value = self[stat]
        func pick(_ high: Int, _ mid: Int, _ words: (String, String, String)) -> String {
            value >= high ? words.0 : (value >= mid ? words.1 : words.2)
        }
        switch stat {
        case .fog:
            if value >= 65 { return "Thick" }
            if value >= 40 { return "Hazy" }
            return value >= 25 ? "Clearing" : "Sharp air"
        case .energy: return pick(80, 50, ("Charged", "Moving", "Low battery"))
        case .focus: return pick(75, 45, ("Dialed", "Coming online", "Scattered"))
        case .body: return pick(75, 45, ("Trained", "Warmed", "Idle"))
        case .calm: return pick(75, 45, ("Still water", "Settling", "Restless"))
        case .social: return pick(70, 40, ("Open", "Warmed up", "Closed"))
        case .discipline: return pick(75, 45, ("Kept", "Holding", "Loose"))
        }
    }
}

enum PlayerStats {
    static let baseline: [Stat: Int] = [
        .fog: 78, .energy: 26, .focus: 24, .body: 28, .calm: 30, .social: 22, .discipline: 24,
    ]
    static let resting: [Stat: Int] = [
        .fog: 16, .energy: 74, .focus: 66, .body: 72, .calm: 80, .social: 50, .discipline: 60,
    ]

    static func compute(log: DailyLog) -> PlayerStatsSnapshot {
        let completed = Set(log.completedHabitIds)
        let done = RiteCatalog.rites.filter { completed.contains($0.id) }
        let counted = DailyProgress.countedRites(log)
        let target = DailyProgress.target(log)
        let planned = log.activePlan != nil
        let kept = done.filter { !$0.negative }.count

        if log.rest {
            return PlayerStatsSnapshot(
                rest: true, readiness: 100, values: resting, countedRites: counted,
                targetRites: target, planned: planned, completedCount: kept
            )
        }

        var values = baseline
        for rite in done {
            for effect in rite.effects.nonZero { values[effect.stat, default: 0] += effect.value }
        }
        let fog = min(96, max(6, values[.fog] ?? 0))
        values[.fog] = fog
        // Thick fog drags focus down even when the focus rites are kept.
        values[.focus, default: 0] -= max(0, fog - 42) / 5
        for stat in Stat.allCases where stat != .fog {
            values[stat] = min(100, max(8, values[stat] ?? 0))
        }

        return PlayerStatsSnapshot(
            rest: false,
            readiness: DailyProgress.readiness(log),
            values: values,
            countedRites: counted,
            targetRites: target,
            planned: planned,
            completedCount: kept
        )
    }

    /// The real change toggling a rite would make, after clamping.
    static func preview(toggling riteId: String, in log: DailyLog) -> [Stat: Int] {
        guard !log.rest else { return [:] }
        var next = log
        if next.completedHabitIds.contains(riteId) {
            next.completedHabitIds.removeAll { $0 == riteId }
        } else {
            next.completedHabitIds.append(riteId)
        }
        let before = compute(log: log), after = compute(log: next)
        return Dictionary(uniqueKeysWithValues: Stat.allCases.compactMap { stat in
            let delta = after[stat] - before[stat]
            return delta == 0 ? nil : (stat, delta)
        })
    }
}
