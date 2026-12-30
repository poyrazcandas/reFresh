import SwiftUI

/// The one thing to do next, or the session that is running.
struct NowCard: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    var step: DayGuide.Step
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    var onToggleGoal: (GoalTask) -> Void
    var onFinishSession: () -> Void
    var onEditPlan: () -> Void
    var onShow: (Rite) -> Void

    @ViewBuilder
    var body: some View {
        if store.session != nil {
            SessionCard(onFinish: onFinishSession)
        } else {
            Group {
                switch step {
                case let .next(rite, reason): next(rite, reason)
                case let .goal(task): goal(task)
                case let .waiting(phase):
                    message("You're done for now", "Your \(phase.title.lowercased()) rites open at 20:00. Until then, the time is yours.") {
                        GuideButton(title: "Start them early", symbol: phase.symbol) { store.phaseOverride = phase }
                        extraButton
                        GuideButton(title: "Edit plan", role: .quiet, action: onEditPlan)
                    }
                case let .setAside(count):
                    message("Nothing left for now", count == 1 ? "One thing is set aside for today." : "\(count) things are set aside for today.") {
                        GuideButton(title: "Bring back", symbol: "arrow.uturn.left") {
                            guard var plan = log.plan else { return }
                            plan.setAsideIds = []
                            store.setPlan(plan)
                        }
                    }
                case let .closed(count):
                    message("Tonight is done", count == 1 ? "One thing from earlier stays open, and that is fine." : "\(count) things from earlier stay open, and that is fine.") {
                        GuideButton(title: "Edit plan", role: .quiet, action: onEditPlan)
                    }
                case .complete:
                    message("That's the day", "Everything you planned is done. Anything more is a bonus.") {
                        extraButton
                        GuideButton(title: "Edit plan", role: .quiet, action: onEditPlan)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .glassPanel(padding: 16)
        }
    }

    private func goal(_ task: GoalTask) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                GoalBadge()
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(task.title).font(.display(18)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer()
                        Text("For your goal").font(.system(size: 12)).foregroundStyle(AppTheme.cyan).fixedSize()
                    }
                    Text("\(task.goal.name). \(store.weekLine(task.step))")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.mutedText)
                        .lineLimit(2, reservesSpace: true)
                }
            }
            HStack(spacing: 8) {
                GuideButton(title: "Mark done", symbol: "checkmark", role: .primary) { onToggleGoal(task) }
                Spacer(minLength: 0)
                GuideButton(title: "Open goal", role: .quiet) { store.openGoal(task.goal.id) }
                GuideButton(title: "Not today", role: .quiet) {
                    guard var plan = log.plan else { return }
                    plan.setAsideIds.append(task.id)
                    store.setPlan(plan)
                }
                .help("Stop suggesting it today. It stays in the plan as open.")
            }
        }
    }

    private func next(_ rite: Rite, _ reason: String) -> some View {
        let guide = rite.guide
        let gentle = log.activePlan?.gentle == true
        let basic = store.essentials.contains(rite.id)
        let served = store.activeTask(forRite: rite.id)
        let reason = served.map { "For \($0.goal.name). \(store.weekLine($0.step))" } ?? reason
        let combo = Combo.finished(by: rite.id, Set(log.completedHabitIds))
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                RiteBadge(rite: rite)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(rite.title).font(.display(18)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer()
                        Text(basic ? "Daily basic" : (served == nil ? "Priority" : "For your goal"))
                            .font(.system(size: 12))
                            .foregroundStyle(basic || served != nil ? AppTheme.cyan : AppTheme.mutedText)
                            .fixedSize()
                    }
                    Text(gentle ? "Easy version today: \(guide.easy)" : (combo.map { "This finishes the \($0.title) combo. \(rite.detail)" } ?? reason))
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.mutedText)
                        .lineLimit(2, reservesSpace: true)
                }
            }
            HStack(spacing: 8) {
                // On a light day the easy version is a single step, so there is nothing to walk through.
                if guide.guided && !gentle {
                    GuideButton(title: "Start", symbol: "play.fill", role: .primary) { store.startSession(rite) }
                    GuideButton(title: "Done", symbol: "checkmark") { onToggle(rite) }
                } else {
                    GuideButton(title: "Mark done", symbol: "checkmark", role: .primary) { onToggle(rite) }
                }
                Spacer(minLength: 0)
                if !basic { swapMenu(rite) }
                GuideButton(title: "Not today", role: .quiet) {
                    guard var plan = log.plan else { return }
                    plan.setAsideIds.append(rite.id)
                    store.setPlan(plan)
                }
                .help("Stop suggesting it today. It stays in the plan as open.")
            }
        }
        .contentShape(Rectangle())
        .onHover { hovered = $0 ? rite.id : nil }
    }

    @ViewBuilder
    private var extraButton: some View {
        if let rite = DayGuide.bonus(log: log, hour: store.planContext(for: log.date).hour) {
            GuideButton(title: rite.title, symbol: "plus") { onShow(rite) }
                .help("Something extra, if you have time")
        }
    }

    private func swapMenu(_ rite: Rite) -> some View {
        let options = log.activePlan.map { PlanMaker.alternatives(to: rite, plan: $0, context: store.planContext(for: log.date)) } ?? []
        return Menu {
            ForEach(RiteCatalog.grouped(Array(options.prefix(12))), id: \.category) { group in
                Section(group.category.title) {
                    ForEach(group.rites) { option in
                        Button(option.title) {
                            guard var plan = log.plan else { return }
                            plan.riteIds = plan.riteIds.map { $0 == rite.id ? option.id : $0 }
                            plan.bonusIds.removeAll { $0 == option.id }
                            plan.setAsideIds.removeAll { $0 == option.id }
                            store.setPlan(plan)
                        }
                    }
                }
            }
        } label: {
            GuideButtonLabel(title: "Swap", role: .quiet)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .disabled(options.isEmpty)
        .help("Trade it for another one from the same part of the day")
    }

    private func message<Actions: View>(_ title: String, _ detail: String, @ViewBuilder actions: () -> Actions) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.display(18))
                Text(detail).font(.system(size: 13)).foregroundStyle(AppTheme.mutedText)
            }
            HStack(spacing: 8, content: actions)
        }
    }
}

struct RiteBadge: View {
    var rite: Rite
    var size: CGFloat = 40

    var body: some View {
        let tone = rite.negative ? AppTheme.magenta : AppTheme.cyan
        Image(systemName: rite.icon)
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(tone)
            .frame(width: size, height: size)
            .background(tone.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct SessionCard: View {
    @EnvironmentObject private var store: TrackerStore
    var onFinish: () -> Void

    var body: some View {
        if let session = store.session, let rite = RiteCatalog.rite(id: session.riteId) {
            SessionPanel(session: session, rite: rite, onFinish: onFinish)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                .glassPanel(padding: 16)
        }
    }
}

private struct SessionPanel: View {
    @EnvironmentObject private var store: TrackerStore
    var session: RiteSession
    var rite: Rite
    var onFinish: () -> Void

    var body: some View {
        let steps = rite.guide.steps
        let last = session.step >= steps.count - 1
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(rite.title).font(.system(size: 13, weight: .medium)).foregroundStyle(AppTheme.mutedText)
                    Spacer()
                    Text("Step \(session.step + 1) of \(steps.count)")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(AppTheme.mutedText)
                }
                Text(steps.indices.contains(session.step) ? steps[session.step] : rite.detail)
                    .font(.system(size: 16, weight: .medium))
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.85)
            }
            HStack(spacing: 4) {
                ForEach(steps.indices, id: \.self) { index in
                    Capsule().fill(index <= session.step ? AppTheme.cyan : AppTheme.raised).frame(height: 4)
                }
            }
            .animation(.easeOut(duration: 0.2), value: session.step)
            .accessibilityHidden(true)
            HStack(spacing: 8) {
                if last {
                    GuideButton(title: "Finish", symbol: "checkmark", role: .primary, action: onFinish)
                } else {
                    GuideButton(title: "Next step", symbol: "arrow.right", role: .primary) { store.moveSession(by: 1) }
                }
                if session.step > 0 {
                    GuideButton(title: "Back") { store.moveSession(by: -1) }
                }
                Spacer()
                if !last { GuideButton(title: "Mark done", role: .quiet, action: onFinish) }
                GuideButton(title: "Stop", role: .quiet) { store.endSession() }
                    .help("Leave without marking the rite as done")
            }
        }
    }
}
