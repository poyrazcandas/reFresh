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
