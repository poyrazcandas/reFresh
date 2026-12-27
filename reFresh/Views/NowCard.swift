import SwiftUI

/// The one thing to do next, or the session that is running.
struct NowCard: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    var step: DayGuide.Step
    @Binding var hovered: String?
    var onToggle: (Rite) -> Void
    var onFinishSession: () -> Void
    var onEditPlan: () -> Void

    @ViewBuilder
    var body: some View {
        if store.session != nil {
            SessionCard(onFinish: onFinishSession)
        } else {
            Group {
                switch step {
                case let .next(rite, reason): next(rite, reason)
                case let .waiting(phase):
                    message("You're done for now", "Your \(phase.title.lowercased()) rites open at 20:00. Until then, the time is yours.") {
                        GuideButton(title: "Start them early", symbol: phase.symbol) { store.phaseOverride = phase }
                        GuideButton(title: "Edit plan", role: .quiet, action: onEditPlan)
                    }
                case let .setAside(count):
                    message("Nothing left for now", count == 1 ? "One rite is set aside for today." : "\(count) rites are set aside for today.") {
                        GuideButton(title: "Bring back", symbol: "arrow.uturn.left") {
                            guard var plan = log.plan else { return }
                            plan.setAsideIds = []
                            store.setPlan(plan)
                        }
                    }
                case let .closed(count):
                    message("Tonight is done", count == 1 ? "One rite from earlier stays open, and that is fine." : "\(count) rites from earlier stay open, and that is fine.") {
                        GuideButton(title: "Edit plan", role: .quiet, action: onEditPlan)
                    }
                case .complete:
                    message("Plan complete", "All \(log.activePlan?.rites.count ?? 0) planned rites are kept. Anything more is extra.") {
                        GuideButton(title: "Add to plan", symbol: "plus", action: onEditPlan)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .glassPanel(padding: 16)
        }
    }

    private func next(_ rite: Rite, _ reason: String) -> some View {
        let guide = rite.guide
        let gentle = log.activePlan?.gentle == true
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                RiteBadge(rite: rite)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(rite.title).font(.display(18)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer()
                        Text(GuideFormat.minutes(log.activePlan?.minutes(rite) ?? guide.minutes))
                            .font(.system(size: 13).monospacedDigit())
                            .foregroundStyle(AppTheme.mutedText)
                    }
                    Text(gentle ? "Easy version today: \(guide.easy)" : reason)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.mutedText)
                        .lineLimit(2, reservesSpace: true)
                }
            }
            HStack(spacing: 8) {
                if guide.timed {
                    GuideButton(title: gentle ? "Start easy" : "Start", symbol: "play.fill", role: .primary) {
                        store.startSession(rite, easy: gentle)
                    }
                    GuideButton(title: "Done", symbol: "checkmark") { onToggle(rite) }
                } else {
                    GuideButton(title: "Mark done", symbol: "checkmark", role: .primary) { onToggle(rite) }
                }
                Spacer(minLength: 0)
                swapMenu(rite)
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

    private func swapMenu(_ rite: Rite) -> some View {
        let options = log.activePlan.map { PlanMaker.alternatives(to: rite, plan: $0, context: store.planContext(for: log.date)) } ?? []
        return Menu {
            ForEach(options.prefix(5)) { option in
                Button("\(option.title), \(GuideFormat.minutes(log.activePlan?.minutes(option) ?? option.guide.minutes))") {
                    guard var plan = log.plan else { return }
                    plan.riteIds = plan.riteIds.map { $0 == rite.id ? option.id : $0 }
                    plan.setAsideIds.removeAll { $0 == option.id }
                    store.setPlan(plan)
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
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = max(timeline.date, session.runningSince ?? .distantPast)
            let finished = session.remaining(at: now) <= 0
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(rite.title).font(.display(18)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(cue(now, finished))
                            .font(.system(size: 14))
                            .foregroundStyle(finished ? AppTheme.cyan : AppTheme.text)
                            .lineLimit(2, reservesSpace: true)
                    }
                    Spacer(minLength: 0)
                    Text(GuideFormat.clock(session.remaining(at: now)))
                        .font(.display(30, weight: .bold).monospacedDigit())
                        .foregroundStyle(session.isPaused && !finished ? AppTheme.mutedText : AppTheme.text)
                        .accessibilityLabel("Time left")
                }
                Capsule().fill(AppTheme.raised).frame(height: 4)
                    .overlay(alignment: .leading) {
                        GeometryReader { geo in
                            Capsule().fill(AppTheme.cyan)
                                .frame(width: geo.size.width * CGFloat(session.elapsed(at: now) / max(1, session.duration)))
                        }
                    }
                    .accessibilityHidden(true)
                HStack(spacing: 8) {
                    GuideButton(title: finished ? "Keep it" : "Done early", symbol: "checkmark", role: finished ? .primary : .secondary, action: onFinish)
                    if !finished {
                        GuideButton(title: session.isPaused ? "Resume" : "Pause", symbol: session.isPaused ? "play.fill" : "pause.fill") {
                            store.toggleSessionPause()
                        }
                    }
                    Spacer()
                    GuideButton(title: "Stop", role: .quiet) { store.endSession() }
                        .help("End the timer without marking the rite as done")
                }
            }
        }
    }

    private func cue(_ now: Date, _ finished: Bool) -> String {
        if finished { return "That's the time. Finish up when you're ready." }
        if session.easy { return rite.guide.easy }
        return rite.guide.step(at: session.elapsed(at: now) / 60)?.text ?? rite.detail
    }
}
