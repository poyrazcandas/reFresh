import SwiftUI

/// The body is the readout: each stat is labelled at the part of the nervous system it lights.
struct FigureView: View {
    var stats: PlayerStatsSnapshot
    /// What the hovered rite would change, or what the last one just did.
    var deltas: [Stat: Int]
    var surge: Surge?
    var caption: String
    var completed: Set<String> = []
    var burst: ComboBurst?
    var onReplay: (Combo) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.controlActiveState) private var activeState

    private struct Anchor {
        var stat: Stat
        var point: CGPoint
        var left: Bool
    }

    private static let anchors = [
        Anchor(stat: .focus, point: CGPoint(x: -3.2, y: 5), left: true),
        Anchor(stat: .energy, point: CGPoint(x: -5.8, y: 25), left: true),
        Anchor(stat: .calm, point: CGPoint(x: -4.4, y: 41), left: true),
        Anchor(stat: .body, point: CGPoint(x: -6.6, y: 60), left: true),
        Anchor(stat: .fog, point: CGPoint(x: 5.6, y: 5), left: false),
        Anchor(stat: .discipline, point: CGPoint(x: 0.9, y: 29), left: false),
        Anchor(stat: .social, point: CGPoint(x: 16.6, y: 47), left: false),
    ]

    private let calloutWidth: CGFloat = 108
    private let footer: CGFloat = 116

    var body: some View {
        GeometryReader { geo in
            let unit = max(2, min((geo.size.height - footer - 24) / 100, (geo.size.width - calloutWidth * 2 - 24) / 40))
            let top = max(24, (geo.size.height - footer - unit * 100) / 2)
            let transform = CGAffineTransform(a: unit, b: 0, c: 0, d: unit, tx: geo.size.width / 2, ty: top)

            ZStack(alignment: .topLeading) {
                platform(transform)
                NervousSystemCanvas(levels: NerveLevels(stats: stats, highlighted: Set(deltas.keys)), transform: transform)
                    .animation(.easeOut(duration: 0.45), value: stats)
                    .animation(.easeOut(duration: 0.18), value: deltas)
                // Only the area around the figure animates, so each frame repaints as little as possible.
                NerveSignalLayer(
                    stats: stats,
                    surge: reduceMotion ? nil : surge,
                    combos: stats.rest ? [] : Combo.active(completed).map(\.kind),
                    burst: reduceMotion ? nil : burst,
                    transform: CGAffineTransform(a: unit, b: 0, c: 0, d: unit, tx: unit * 30, ty: min(24, top)),
                    paused: reduceMotion || (activeState == .inactive && surge == nil && burst == nil)
                )
                .frame(width: unit * 60, height: unit * 106 + min(24, top))
                .offset(x: geo.size.width / 2 - unit * 30, y: top - min(24, top))
                leaders(transform, width: geo.size.width)
                ForEach(Self.anchors, id: \.stat) { anchor in
                    StatCallout(stat: anchor.stat, stats: stats, delta: deltas[anchor.stat], dimmed: !deltas.isEmpty && deltas[anchor.stat] == nil)
                        .frame(width: calloutWidth, alignment: .leading)
                        .position(
                            x: anchor.left ? calloutWidth / 2 : geo.size.width - calloutWidth / 2,
                            y: labelY(anchor, transform)
                        )
                }
                VStack(spacing: 8) {
                    readiness
                    if !stats.rest { ComboRow(completed: completed, onReplay: onReplay) }
                }
                .frame(width: geo.size.width)
                .position(x: geo.size.width / 2, y: top + unit * 100 + footer / 2 + 8)
            }
        }
    }

    /// Labels sit level with their anchor, pushed down just enough not to touch in a small window.
    private func labelY(_ anchor: Anchor, _ transform: CGAffineTransform) -> CGFloat {
        var y: CGFloat = -.infinity
        for other in Self.anchors where other.left == anchor.left {
            y = max(36, y + 78, other.point.applying(transform).y)
            if other.stat == anchor.stat { break }
        }
        return y
    }

    private func leaders(_ transform: CGAffineTransform, width: CGFloat) -> some View {
        Canvas { context, _ in
            for anchor in Self.anchors {
                let end = anchor.point.applying(transform)
                let active = deltas[anchor.stat] != nil
                let y = labelY(anchor, transform)
                let start = CGPoint(x: anchor.left ? calloutWidth + 4 : width - calloutWidth - 10, y: y)
                var line = Path()
                line.move(to: start)
                line.addLine(to: end)
                let color = AppTheme.stat(anchor.stat)
                context.stroke(line, with: .linearGradient(
                    Gradient(colors: [color.opacity(active ? 0.5 : 0.10), color.opacity(active ? 0.95 : 0.45)]),
                    startPoint: start, endPoint: end), lineWidth: 1)
                context.fill(Path(ellipseIn: CGRect(x: end.x - 2.5, y: end.y - 2.5, width: 5, height: 5)), with: .color(color.opacity(active ? 1 : 0.8)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func platform(_ transform: CGAffineTransform) -> some View {
        let center = CGPoint(x: 0, y: 99).applying(transform)
        let width = transform.a * 40
        return ZStack {
            Ellipse().fill(RadialGradient(colors: [AppTheme.cyan.opacity(0.20), .clear], center: .center, startRadius: 0, endRadius: width / 2))
            Ellipse().stroke(AppTheme.hairline, lineWidth: 3)
            // Starts at the front of the platform so progress is visible from the first rite.
            Ellipse()
                .rotation(.degrees(180))
                .trim(from: 0, to: CGFloat(stats.readiness) / 100)
                .stroke(AppTheme.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .shadow(color: AppTheme.cyan.opacity(0.8), radius: 6)
                .animation(.spring(response: 0.6, dampingFraction: 0.85), value: stats.readiness)
        }
        .frame(width: width, height: width * 0.18)
        .position(center)
        .accessibilityHidden(true)
    }

    private var readiness: some View {
        VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(stats.readiness)%")
                    .font(.display(34, weight: .bold).monospacedDigit())
                    .contentTransition(.numericText(value: Double(stats.readiness)))
                    .animation(.snappy, value: stats.readiness)
                Text("Day Readiness")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.mutedText)
            }
            Text(caption)
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.mutedText)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct StatCallout: View {
    var stat: Stat
    var stats: PlayerStatsSnapshot
    var delta: Int?
    var dimmed: Bool

    var body: some View {
        let value = stats[stat]
        let color = AppTheme.stat(stat)
        VStack(alignment: .leading, spacing: 3) {
            Text(stat.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.mutedText)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(value)")
                    .font(.display(22).monospacedDigit())
                    .contentTransition(.numericText(value: Double(value)))
                if let delta {
                    Text(delta.signed)
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                        .foregroundStyle(stat.isGood(delta) ? AppTheme.cyan : AppTheme.magenta)
                        .transition(.opacity)
                }
            }
            Capsule().fill(AppTheme.raised)
                .overlay(alignment: .leading) {
                    GeometryReader { geo in
                        Capsule().fill(color).frame(width: geo.size.width * CGFloat(value) / 100)
                    }
                }
                .frame(width: 92, height: 3)
            Text(stats.hint(stat))
                .font(.system(size: 11))
                .foregroundStyle(AppTheme.mutedText)
        }
        .opacity(dimmed ? 0.4 : 1)
        .animation(.snappy, value: value)
        .animation(.easeOut(duration: 0.15), value: delta)
        .animation(.easeOut(duration: 0.15), value: dimmed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stat.name)
        .accessibilityValue("\(value) percent, \(stats.hint(stat))")
    }
}
