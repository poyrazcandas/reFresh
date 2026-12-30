import SwiftUI

struct PursuitBadge: View {
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: "flag.fill")
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(AppTheme.cyan)
            .frame(width: size, height: size)
            .background(AppTheme.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// What a pursuit step is for, beside the day.
struct PursuitTaskDetail: View {
    @EnvironmentObject private var store: TrackerStore
    var task: PursuitTask
    var log: DailyLog
    var onToggle: (PursuitTask) -> Void

    var body: some View {
        let done = task.step.isDone(in: log)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                PursuitBadge(size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title).font(.display(15)).fixedSize(horizontal: false, vertical: true)
                    Text(task.pursuit.name).font(.system(size: 12)).foregroundStyle(AppTheme.mutedText)
                }
            }
            if !task.pursuit.why.isEmpty { section("Why it matters") { Text(task.pursuit.why) } }
            section("This week") {
                HStack {
                    Text("\(store.weekCount(task.step)) of \(task.step.perWeek)").monospacedDigit()
                    Spacer()
                    WeekDots(step: task.step)
                }
            }
            if let cue = task.step.cueText { section("When and where") { Text(cue) } }
            if let next = task.pursuit.nextGoal { section("Working toward") { Text(next.title) } }
            section("How did it go?") {
                PursuitAddField(prompt: "Add a note", multiline: true) { store.addNote($0, to: task.pursuit.id) }
                if let note = task.pursuit.notes.first {
                    Text("\(PursuitDate.short(note.date)): \(note.text)").foregroundStyle(AppTheme.mutedText).lineLimit(4)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                GuideButton(title: done ? "Undo" : "Done", symbol: done ? "arrow.uturn.left" : "checkmark") { onToggle(task) }
                GuideButton(title: "Open pursuit", symbol: "flag", role: .quiet) { store.openPursuit(task.pursuit.id) }
                if var plan = log.activePlan, plan.goalStepIds.contains(task.id), plan.size > DayPlan.minimumRites {
                    GuideButton(title: "Take out of plan", role: .quiet) {
                        plan.goalStepIds.removeAll { $0 == task.id }
                        plan.setAsideIds.removeAll { $0 == task.id }
                        store.setPlan(plan)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.system(size: 12, weight: .medium)).foregroundStyle(AppTheme.mutedText)
            content().fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 13))
    }
}

/// Every active pursuit step, for the full lists and for filling in an earlier day.
struct PursuitStepList: View {
    @EnvironmentObject private var store: TrackerStore
    var log: DailyLog
    var onToggle: (PursuitTask) -> Void

    var body: some View {
        let tasks = PursuitGuide.tasks(store.pursuits).filter { $0.step.riteId == nil && log.date >= PursuitGuide.weekStart($0.pursuit.createdOn) }
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                TierHeader(title: "Your pursuits") {}
                ForEach(tasks) { task in
                    let done = task.step.isDone(in: log)
                    Button { onToggle(task) } label: {
                        HStack(spacing: 9) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(done ? AppTheme.cyan : AppTheme.raised)
                                Image(systemName: done ? "checkmark" : "flag.fill")
                                    .font(.system(size: 10.5, weight: done ? .bold : .medium))
                                    .foregroundStyle(done ? AppTheme.background : AppTheme.mutedText)
                            }
                            .frame(width: 22, height: 22)
                            Text(task.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(done ? AppTheme.mutedText : AppTheme.text)
                                .lineLimit(1)
                                .layoutPriority(1)
                            Spacer(minLength: 4)
                            Text(task.pursuit.name).font(.system(size: 11)).foregroundStyle(AppTheme.mutedText).lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 32)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(done ? "Checked" : "Not checked")
                    .accessibilityAddTraits(.isToggle)
                }
            }
        }
    }
}
