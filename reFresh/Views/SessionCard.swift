import SwiftUI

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
