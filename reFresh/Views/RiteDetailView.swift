import SwiftUI

/// Why a rite matters, how to do it, the easy version, and how it has gone for you.
struct RiteDetailView: View {
    @EnvironmentObject private var store: TrackerStore
    var rite: Rite
    var log: DailyLog
    /// Sessions and plan changes only make sense for today.
    var isToday: Bool
    var onToggle: (Rite) -> Void
    var onStart: () -> Void = {}

    var body: some View {
        let guide = rite.guide
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                RiteBadge(rite: rite, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(rite.title).font(.display(15)).fixedSize(horizontal: false, vertical: true)
                    if !rite.negative {
                        Text("\(rite.slot.title), \(rite.category.title.lowercased())").font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                    }
                }
            }
            Text(guide.why).font(.system(size: 13)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            effects
            if let task = store.activeTask(forRite: rite.id) {
                section("Counts for") {
                    HStack {
                        Text("\(task.pursuit.name), \(store.weekLine(task.step))").fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        WeekDots(step: task.step)
                    }
                }
            }
            section(rite.negative ? "How to recover" : "How to do it") {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(AppTheme.cyan)
                            .frame(width: 10, alignment: .trailing)
                        Text(step).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                }
            }
            section(rite.negative ? "If that is too much" : "On a bad day") {
                Text(guide.easy).fixedSize(horizontal: false, vertical: true)
            }
            section("Your history") { history }
            if let evidence = RiteEvidence.about(rite.id) {
                section(evidence.weight.rawValue) {
                    Text(evidence.text).fixedSize(horizontal: false, vertical: true)
                    if let url = URL(string: evidence.link) { Link(evidence.source, destination: url).font(.system(size: 12, weight: .medium)).tint(AppTheme.cyan) }
                }
            }
            actions(guide)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.system(size: 12, weight: .medium)).foregroundStyle(AppTheme.mutedText)
            content()
        }
        .font(.system(size: 13))
    }

    private var effects: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chips(rite.effects.nonZero) }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) { chips(Array(rite.effects.nonZero.prefix(2))) }
                HStack(spacing: 6) { chips(Array(rite.effects.nonZero.dropFirst(2).prefix(2))) }
                HStack(spacing: 6) { chips(Array(rite.effects.nonZero.dropFirst(4))) }
            }
        }
    }

    private func chips(_ effects: [(stat: Stat, value: Int)]) -> some View {
        ForEach(effects, id: \.stat) { effect in
            let tone = effect.stat.isGood(effect.value) ? AppTheme.cyan : AppTheme.magenta
            Text("\(effect.value.signed) \(effect.stat.shortName)")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(tone)
                .fixedSize()
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(tone.opacity(0.10), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
    }

    @ViewBuilder
    private var history: some View {
        let days = (0..<14).reversed().map { DateKeys.addDays(store.todayKey, -$0) }
        let total = store.logs.values.filter { $0.completedHabitIds.contains(rite.id) }.count
        HStack(spacing: 4) {
            ForEach(days, id: \.self) { key in
                let kept = store.logs[key]?.completedHabitIds.contains(rite.id) == true
                RoundedRectangle(cornerRadius: 3)
                    .fill(kept ? (rite.negative ? AppTheme.magenta : AppTheme.cyan) : AppTheme.raised)
                    .frame(height: 12)
            }
        }
        .accessibilityHidden(true)
        if !rite.negative, let strength = store.strengths[rite.id] {
            HStack(spacing: 10) {
                StrengthBar(value: strength.value).frame(height: 5)
                Text(strength.word).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
            }
        }
        Text(summary(total, recent: days.filter { store.logs[$0]?.completedHabitIds.contains(rite.id) == true }.count))
            .fixedSize(horizontal: false, vertical: true)
        if let impact = Insights.impact(rite, store.logs.values.filter { $0.hasRating && !$0.rest }) {
            Text(String(format: "You rated days with it %.1f on average, and days without it %.1f.", impact.ratingWhenDone, impact.ratingWhenMissed))
                .foregroundStyle(AppTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func summary(_ total: Int, recent: Int) -> String {
        if total == 0 { return rite.negative ? "Never marked." : "Not kept yet. Today could be the first." }
        let verb = rite.negative ? "Marked" : "Kept"
        return "\(verb) \(recent) of the last 14 days, \(total) day\(total == 1 ? "" : "s") in total."
    }

    @ViewBuilder
    private func actions(_ guide: RiteGuide) -> some View {
        let done = log.completedHabitIds.contains(rite.id)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if isToday && guide.guided && !done && store.session == nil {
                    GuideButton(title: "Start", symbol: "play.fill", role: .primary) { store.startSession(rite); onStart() }
                }
                GuideButton(title: done ? "Undo" : (rite.negative ? "Mark" : "Done"), symbol: done ? "arrow.uturn.left" : "checkmark") { onToggle(rite) }
            }
            planAction
            if !rite.negative {
                let basic = store.essentials.contains(rite.id)
                GuideButton(title: basic ? "Remove from my routines" : "Add to my routines", symbol: basic ? "star.slash" : "star", role: .quiet) {
                    store.setEssential(rite.id, !basic)
                }
            }
        }
    }

    @ViewBuilder
    private var planAction: some View {
        if isToday, !rite.negative, !log.rest, var plan = log.activePlan {
            if plan.riteIds.contains(rite.id) {
                if !store.essentials.contains(rite.id), plan.rites.count > DayPlan.minimumRites {
                    GuideButton(title: "Take out of today", role: .quiet) {
                        plan.riteIds.removeAll { $0 == rite.id }
                        plan.setAsideIds.removeAll { $0 == rite.id }
                        store.setPlan(plan)
                    }
                }
            } else {
                GuideButton(title: "Add to today", symbol: "plus", role: .quiet) {
                    plan.bonusIds.removeAll { $0 == rite.id }
                    plan.riteIds.append(rite.id)
                    store.setPlan(plan)
                }
            }
        }
    }
}

struct RiteDetailPopover: View {
    @EnvironmentObject private var store: TrackerStore
    @Environment(\.dismiss) private var dismiss
    var rite: Rite
    var dateKey: String
    var onToggle: (Rite) -> Void

    var body: some View {
        ScrollView {
            RiteDetailView(rite: rite, log: store.displayLog(for: dateKey), isToday: dateKey == store.todayKey, onToggle: onToggle) { dismiss() }
                .padding(18)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 330, height: 520)
        .background(AppTheme.card)
        .foregroundStyle(AppTheme.text)
        .preferredColorScheme(.dark)
    }
}
