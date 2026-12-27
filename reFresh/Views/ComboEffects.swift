import SwiftUI

/// The moment a combo lands.
struct ComboBurst: Equatable {
    var start: Date
    var kind: Combo.Kind
    var radiant: Bool
    static let duration = 3.4
}

extension Path {
    /// A plain copy. Merged paths are otherwise worked out again each time they are transformed.
    var settled: Path {
        Path { copy in
            forEach { element in
                switch element {
                case let .move(to: p): copy.move(to: p)
                case let .line(to: p): copy.addLine(to: p)
                case let .quadCurve(to: p, control: c): copy.addQuadCurve(to: p, control: c)
                case let .curve(to: p, control1: a, control2: b): copy.addCurve(to: p, control1: a, control2: b)
                case .closeSubpath: copy.closeSubpath()
                }
            }
        }
    }
}

/// Draws each combo on the body: a burst when it lands, then a quiet trace for the rest of the day.
/// Coordinates are the figure's own units. No blurs, so it stays cheap at 30 frames a second.
struct ComboPainter {
    var context: GraphicsContext
    var transform: CGAffineTransform
    var time: Double
    var active: [Combo.Kind]
    var burst: (kind: Combo.Kind, radiant: Bool, age: Double)?

    private let inside: GraphicsContext
    private let outside: GraphicsContext
    private let unit: CGFloat

    init(context: GraphicsContext, transform: CGAffineTransform, time: Double, active: [Combo.Kind], burst: (kind: Combo.Kind, radiant: Bool, age: Double)?) {
        self.context = context
        self.transform = transform
        self.time = time
        self.active = active
        self.burst = burst
        unit = transform.a
        let body = Anatomy.silhouette.applying(transform)
        var clipped = context
        clipped.clip(to: body)
        inside = clipped
        var around = context
        around.clip(to: body, options: .inverse)
        outside = around
    }

    func draw() {
        if active.count >= Combo.radiantCount { radiant(burst?.radiant == true ? power : 0) }
        // Several traces at once share the light, so the body stays readable.
        let quiet = 1 / Double(max(1, active.count)).squareRoot()
        for kind in Combo.Kind.allCases where active.contains(kind) {
            let own = burst?.kind == kind
            let b = own ? power : 0
            let a = min(1, quiet * 0.75 + b)
            let p = own ? progress : 1
            switch kind {
            case .sunrise: sunrise(a, b, p)
            case .clean: clean(a, b, p)
            case .fuelled: fuelled(a, b, p)
            case .clearHead: clearHead(a, b, p)
            case .zone: zone(a, b)
            case .power: powerhouse(a, b, p)
            case .circle: circle(a, b)
            case .maker: maker(a, b, p)
            case .landing: landing(a, b)
            }
        }
    }

    // MARK: Burst timing

    private var progress: Double { min(1, max(0, (burst?.age ?? 0) / ComboBurst.duration)) }
    /// Up fast, down slowly.
    private var power: Double {
        let p = progress
        return p < 0.12 ? p / 0.12 : pow(1 - (p - 0.12) / 0.88, 1.4)
    }

    // MARK: Effects

    /// A sun climbs behind the body and stays at the shoulders.
    private func sunrise(_ a: Double, _ b: Double, _ p: Double) {
        let rise = 1 - pow(1 - min(1, p * 1.5), 3)
        let centre = CGPoint(x: 0, y: 92 - 66 * rise)
        let r = 19.0 + sin(time * 0.6) * 0.4 + 3 * b
        glow(outside, centre, r * 1.45, AppTheme.magenta, 0.55 * a)
        glow(outside, centre, r * 0.95, AppTheme.magenta, 0.55 * a)
        glow(outside, centre, r * 0.6, AppTheme.ice, 0.45 * a)
        var rays = Path()
        for i in 0..<18 {
            let angle = Double(i) / 18 * 2 * .pi + time * 0.05
            let from = r * 1.06, to = r * (1.16 + 0.10 * sin(time * 1.3 + Double(i) * 2.1) + 0.35 * b)
            rays.move(to: at(centre.x + cos(angle) * from, centre.y + sin(angle) * from))
            rays.addLine(to: at(centre.x + cos(angle) * to, centre.y + sin(angle) * to))
        }
        outside.stroke(rays, with: .color(AppTheme.magenta.opacity(0.55 * a)), style: StrokeStyle(lineWidth: unit * 0.22, lineCap: .round))
    }

    /// Water runs down, bubbles rise, and the skin sparkles.
    private func clean(_ a: Double, _ b: Double, _ p: Double) {
        // A band of light wipes the body clean from the top.
        let sweep = b > 0 ? p * 2.2 : cycle(7)
        if sweep < 1 {
            let y = -12 + 124 * sweep
            var band = Path()
            band.addLines([at(-24, y + 5), at(24, y - 5), at(24, y + 4), at(-24, y + 14)])
            band.closeSubpath()
            inside.fill(band, with: .linearGradient(
                Gradient(colors: [.white.opacity(0), .white.opacity(0.20 * a + 0.35 * b), .white.opacity(0)]),
                startPoint: at(0, y - 3), endPoint: at(0, y + 11)))
        }
        if b > 0 {
            var streaks = Path(), drops = Path()
            for i in 0..<34 {
                let x = -19 + 38 * noise(i, 1)
                let y = fraction(noise(i, 2) + time * (0.45 + 0.4 * noise(i, 3))) * 112 - 6
                streaks.move(to: at(x, y - 5))
                streaks.addLine(to: at(x, y))
                drops.addEllipse(in: box(x, y, 0.42))
            }
            inside.stroke(streaks, with: .color(AppTheme.ice.opacity(0.75 * b)), style: StrokeStyle(lineWidth: unit * 0.26, lineCap: .round))
            inside.fill(drops, with: .color(AppTheme.ice.opacity(0.9 * b)))
        }
        // The outline itself comes up polished, and water ripples away from the feet.
        inside.stroke(Anatomy.silhouette.applying(transform), with: .color(AppTheme.ice.opacity(0.22 * a + 0.55 * b)), lineWidth: unit * (0.5 + 0.9 * b))
        for i in 0..<3 {
            let wave = fraction(time * (0.16 + 0.2 * b) + Double(i) / 3)
            outside.stroke(ring(CGPoint(x: 0, y: 99), 5 + 18 * wave, (5 + 18 * wave) * 0.18), with: .color(AppTheme.ice.opacity(0.6 * a * (1 - wave))), lineWidth: max(0.6, unit * 0.16))
        }
        for i in 0..<(b > 0 ? 34 : 12) {
            let life = fraction(noise(i, 4) + time * (0.055 + 0.05 * noise(i, 5)) * (1 + 1.2 * b))
            let side: Double = i.isMultiple(of: 2) ? 1 : -1
            let x = side * (9 + 13 * noise(i, 6)) + sin(time * 0.9 + Double(i)) * 1.1
            let y = 97 - 88 * life
            let r = 0.5 + 1.1 * noise(i, 7)
            let fade = sin(life * .pi) * a
            outside.stroke(Path(ellipseIn: box(x, y, r)), with: .color(AppTheme.cyan.opacity(0.75 * fade)), lineWidth: max(0.6, unit * 0.13))
            outside.fill(Path(ellipseIn: box(x - r * 0.35, y - r * 0.35, r * 0.24)), with: .color(.white.opacity(0.9 * fade)))
        }
        let spots: [(Double, Double)] = [(4.3, 3), (-4.4, 7.5), (9.8, 19), (-10.2, 21), (13.8, 28), (-14.4, 33), (8.6, 46), (-9.1, 52), (18.6, 57), (-6.8, 78), (6.8, 82), (-2.2, 13)]
        for (i, spot) in spots.enumerated() {
            let blink = pow(max(0, sin(time * (0.7 + 0.5 * noise(i, 8)) + Double(i) * 1.9)), 10)
            star(context, spot.0, spot.1, (1.4 + 1.3 * b) * (0.5 + blink), .white.opacity(min(1, blink * a * 1.4 + 0.5 * b * blink)))
        }
    }

    /// The body fills up like a glass, with a warm core where the meal went.
    private func fuelled(_ a: Double, _ b: Double, _ p: Double) {
        let fill = b > 0 ? 100 - 78 * (1 - pow(1 - min(1, p * 1.6), 3)) + max(0, p - 0.62) / 0.38 * 14 : 36
        var water = Path(), surface = Path()
        for step in 0...24 {
            let x = -22 + 44 * Double(step) / 24
            let y = fill + sin(x * 0.42 + time * 1.7) * (0.55 + 1.3 * b) + sin(x * 0.23 - time * 1.1) * 0.4
            if step == 0 { water.move(to: at(x, y)); surface.move(to: at(x, y)) } else { water.addLine(to: at(x, y)); surface.addLine(to: at(x, y)) }
        }
        water.addLine(to: at(22, 104))
        water.addLine(to: at(-22, 104))
        water.closeSubpath()
        inside.fill(water, with: .linearGradient(
            Gradient(colors: [AppTheme.cyan.opacity(0.34 * a), AppTheme.cyan.opacity(0.10 * a)]), startPoint: at(0, fill), endPoint: at(0, 100)))
        inside.stroke(surface, with: .color(AppTheme.ice.opacity(0.8 * a)), lineWidth: max(0.8, unit * 0.2))
        var bubbles = Path()
        for i in 0..<12 {
            let life = fraction(noise(i, 11) + time * (0.09 + 0.08 * noise(i, 12)))
            let x = (i.isMultiple(of: 2) ? 4.2 : -4.2) + (noise(i, 13) - 0.5) * 5
            bubbles.addEllipse(in: box(x, 98 - (98 - fill) * life, 0.2 + 0.28 * noise(i, 14)))
        }
        inside.fill(bubbles, with: .color(AppTheme.ice.opacity(0.65 * a)))
        glow(inside, CGPoint(x: 0, y: 36), 6 + 0.6 * sin(time * 1.4) + 7 * b, AppTheme.magenta, 0.5 * a)
    }

    /// Rings of calm turn around the head.
    private func clearHead(_ a: Double, _ b: Double, _ p: Double) {
        let head = CGPoint(x: 0, y: 5.6)
        glow(outside, head, 11 + 5 * b, AppTheme.mint, 0.30 * a)
        for i in 0..<2 {
            let tilt = i == 0 ? 0.20 : -0.26
            let rx = 8.6 + Double(i) * 1.9, ry = 2.0 + Double(i) * 0.5
            func orbit(_ angle: Double) -> CGPoint {
                let x = cos(angle) * rx, y = sin(angle) * ry
                return at(head.x + x * cos(tilt) - y * sin(tilt), head.y + x * sin(tilt) + y * cos(tilt))
            }
            func arc(_ from: Double, _ to: Double) -> Path {
                var path = Path()
                path.addLines((0...24).map { orbit(from + (to - from) * Double($0) / 24) })
                return path
            }
            // The far half passes behind the head.
            outside.stroke(arc(.pi, 2 * .pi), with: .color(AppTheme.mint.opacity(0.35 * a)), lineWidth: max(0.7, unit * 0.13))
            context.stroke(arc(0, .pi), with: .color(AppTheme.mint.opacity(0.75 * a)), lineWidth: max(0.8, unit * 0.17))
            let spot = time * (i == 0 ? 0.8 : -0.6) + Double(i) * 2
            let layer = sin(spot) > 0 ? context : outside
            let bead = orbit(spot), r = unit * 0.55
            layer.fill(Path(ellipseIn: CGRect(x: bead.x - r, y: bead.y - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.95 * a)))
        }
        guard b > 0 else { return }
        for i in 0..<4 {
            let wave = p * 1.9 - Double(i) * 0.22
            guard wave > 0, wave < 1 else { continue }
            context.stroke(ring(head, 5 + 23 * wave, 5 + 23 * wave), with: .color(AppTheme.mint.opacity(0.8 * (1 - wave))), lineWidth: unit * 0.5 * (1 - wave) + 0.5)
        }
    }

    /// Charge runs down the spine and out along the arms.
    private func zone(_ a: Double, _ b: Double) {
        let charge = b > 0 ? 1 : 0.35 + 0.65 * pow(max(0, sin(time * 1.1)), 6)
        let frame = Int(time * 9)
        for strand in 0..<(b > 0 ? 3 : 1) {
            var bolt = Path()
            for step in 0...22 {
                let y = 7 + 45 * Double(step) / 22
                let jitter = step == 0 || step == 22 ? 0 : (noise(step + strand * 40, frame % 97) - 0.5) * (2.0 + 2.4 * b)
                if step == 0 { bolt.move(to: at(jitter, y)) } else { bolt.addLine(to: at(jitter, y)) }
            }
            inside.stroke(bolt, with: .color(AppTheme.violet.opacity(0.5 * a * charge)), style: StrokeStyle(lineWidth: unit * 0.8, lineJoin: .round))
            inside.stroke(bolt, with: .color(.white.opacity(0.85 * a * charge)), style: StrokeStyle(lineWidth: unit * 0.17, lineJoin: .round))
        }
        glow(inside, CGPoint(x: 0, y: 5), 6 + 3 * b, AppTheme.violet, (0.55 + 0.2 * sin(time * 2)) * a)
        var sparks = Path()
        for i in 0..<(b > 0 ? 30 : 16) {
            let travel = fraction(noise(i, 21) + time * (0.35 + 0.3 * noise(i, 22)))
            let side: Double = i.isMultiple(of: 2) ? 1 : -1
            let point = along([(0, 13), (5, 18), (10.4, 21), (12.6, 30), (14.4, 38), (16.4, 47), (18, 55)], travel)
            let r = 0.5 * sin(travel * .pi) + 0.12
            sparks.addEllipse(in: box(side * point.x, point.y, r))
        }
        inside.fill(sparks, with: .color(AppTheme.ice.opacity(min(1, a * 1.2))))
    }

    /// Rings of force climb the body while its outline beats.
    private func powerhouse(_ a: Double, _ b: Double, _ p: Double) {
        let count = b > 0 ? 6 : 2
        for i in 0..<count {
            let wave = b > 0 ? p * 2 - Double(i) * 0.16 : fraction(time * 0.13 + Double(i) / Double(count))
            guard wave > 0, wave < 1 else { continue }
            let y = 98 - 96 * wave
            let rx = 21 - 6 * wave + 6 * b, ry = rx * 0.17
            let fade = sin(wave * .pi) * a
            outside.stroke(ring(CGPoint(x: 0, y: y), rx, ry), with: .color(AppTheme.cyan.opacity(0.35 * fade)), lineWidth: unit * (0.2 + 0.5 * b))
            var front = Path()
            front.addLines((0...24).map { step in
                let angle = Double(step) / 24 * .pi
                return at(cos(angle) * rx, y + sin(angle) * ry)
            })
            context.stroke(front, with: .color(AppTheme.cyan.opacity(0.8 * fade)), style: StrokeStyle(lineWidth: unit * (0.25 + 0.5 * b), lineCap: .round))
        }
        let beat = exp(-fraction(time * 1.1) * 4)
        let body = Anatomy.silhouette.applying(transform)
        inside.stroke(body, with: .color(AppTheme.cyan.opacity((0.12 + 0.30 * beat) * a)), lineWidth: unit * (1.6 + 1.6 * beat + 1.5 * b))
    }

    /// Threads of light leave the hands and find others.
    private func circle(_ a: Double, _ b: Double) {
        for side in [1.0, -1.0] {
            for i in 0..<4 {
                let sway = sin(time * 0.5 + Double(i) * 1.7 + side) * 0.9
                let hand = CGPoint(x: 18 * side, y: 56)
                let friend = CGPoint(x: side * (22.6 + 1.6 * noise(i, 31)) + sway * 0.5, y: 26 + Double(i) * 17 + sway)
                let bend = CGPoint(x: side * 23.5, y: (hand.y + friend.y) / 2 + (friend.y < 56 ? 7 : -5))
                var thread = Path()
                thread.move(to: at(hand.x, hand.y))
                thread.addQuadCurve(to: at(friend.x, friend.y), control: at(bend.x, bend.y))
                context.stroke(thread, with: .color(AppTheme.magenta.opacity(0.45 * a)), lineWidth: max(0.7, unit * (0.14 + 0.2 * b)))
                let t = fraction(time * (0.28 + 0.25 * b) + Double(i) * 0.27)
                let x = (1 - t) * (1 - t) * hand.x + 2 * (1 - t) * t * bend.x + t * t * friend.x
                let y = (1 - t) * (1 - t) * hand.y + 2 * (1 - t) * t * bend.y + t * t * friend.y
                context.fill(Path(ellipseIn: box(x, y, 0.4 + 0.3 * b)), with: .color(.white.opacity(0.95 * a)))
                glow(context, friend, 2.6 + 0.5 * sin(time * 1.6 + Double(i)) + 2.2 * b, AppTheme.magenta, 0.75 * a)
                context.fill(Path(ellipseIn: box(friend.x, friend.y, 0.55)), with: .color(.white.opacity(0.9 * a)))
            }
        }
        glow(inside, Anatomy.heart, 8 + 9 * b, AppTheme.magenta, 0.4 * a)
    }

    /// Ribbons of colour wind around the body, passing behind it and in front.
    private func maker(_ a: Double, _ b: Double, _ p: Double) {
        let colors = [AppTheme.magenta, AppTheme.violet, AppTheme.mint]
        let reach = b > 0 ? min(1, p * 1.8) : 1
        for (i, color) in colors.enumerated() {
            var front = Path(), back = Path()
            var last: (point: CGPoint, near: Bool)?
            let steps = 70
            for step in 0...Int(Double(steps) * reach) {
                let y = 96 - 92 * Double(step) / Double(steps)
                let angle = y * 0.125 + time * 0.7 + Double(i) * 2 * .pi / 3
                let width = 15 + 4 * sin(y * 0.05 + time * 0.3) + 3 * b
                let point = at(cos(angle) * width, y + sin(angle) * 2.4)
                let near = sin(angle) > 0
                if let last, last.near == near {
                    if near { front.addLine(to: point) } else { back.addLine(to: point) }
                } else {
                    // Start at the previous point, so front and back meet without a gap.
                    if near { front.move(to: last?.point ?? point); front.addLine(to: point) } else { back.move(to: last?.point ?? point); back.addLine(to: point) }
                }
                last = (point, near)
            }
            let style = StrokeStyle(lineWidth: unit * (0.75 + 0.9 * b), lineCap: .round, lineJoin: .round)
            outside.stroke(back, with: .color(color.opacity(0.28 * a)), style: style)
            context.stroke(front, with: .color(color.opacity(0.42 * a)), style: style)
            context.stroke(front, with: .color(.white.opacity(0.55 * a)), lineWidth: max(0.5, unit * 0.12))
        }
    }

    private static let crescent = Path(ellipseIn: CGRect(x: 12.5, y: 3.5, width: 5, height: 5))
        .subtracting(Path(ellipseIn: CGRect(x: 14.1, y: 3.1, width: 4.4, height: 4.4)))
        .settled

    /// The body breathes slowly under a small moon.
    private func landing(_ a: Double, _ b: Double) {
        let breath = 0.5 + 0.5 * sin(time * 0.9)
        glow(inside, CGPoint(x: 0, y: 27), 13 + 8 * breath + 6 * b, AppTheme.violet, (0.22 + 0.28 * breath) * a)
        let moon = CGPoint(x: 15, y: 6)
        glow(outside, moon, 7 + 3 * b, AppTheme.ice, 0.30 * a)
        outside.fill(Self.crescent.applying(transform), with: .color(AppTheme.ice.opacity(0.95 * a)))
        for i in 0..<(b > 0 ? 34 : 14) {
            let side: Double = i.isMultiple(of: 2) ? 1 : -1
            let fall = fraction(noise(i, 41) + time * (0.012 + 0.012 * noise(i, 42) + 0.05 * b))
            let x = side * (9 + 18 * noise(i, 43)) + sin(time * 0.4 + Double(i)) * 0.8
            let blink = 0.55 + 0.45 * sin(time * (0.8 + noise(i, 44)) + Double(i) * 2.3)
            star(outside, x, -2 + 92 * fall, 0.6 + 0.8 * noise(i, 45) + 0.5 * b, AppTheme.ice.opacity(sin(fall * .pi) * blink * a))
        }
    }

    /// Three combos on one day: slow beams from behind the whole body.
    private func radiant(_ b: Double) {
        let centre = CGPoint(x: 0, y: 40)
        for i in 0..<18 {
            let angle = Double(i) / 18 * 2 * .pi + time * 0.09
            let spread = 0.04 + 0.018 * sin(time * 0.7 + Double(i))
            var beam = Path()
            beam.move(to: at(centre.x, centre.y))
            beam.addLine(to: at(centre.x + cos(angle - spread) * 70, centre.y + sin(angle - spread) * 70))
            beam.addLine(to: at(centre.x + cos(angle + spread) * 70, centre.y + sin(angle + spread) * 70))
            beam.closeSubpath()
            // Fades out before the edge of the drawing area.
            outside.fill(beam, with: .radialGradient(
                Gradient(colors: [AppTheme.ice.opacity(0.20 + 0.45 * b), AppTheme.cyan.opacity(0.07 + 0.15 * b), .clear]), center: at(centre.x, centre.y), startRadius: unit * 8, endRadius: unit * 30))
        }
    }

    // MARK: Drawing helpers

    private func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y).applying(transform) }
    private func box(_ x: Double, _ y: Double, _ r: Double) -> CGRect {
        let c = at(x, y), s = unit * r
        return CGRect(x: c.x - s, y: c.y - s, width: s * 2, height: s * 2)
    }
    private func ring(_ c: CGPoint, _ rx: Double, _ ry: Double) -> Path {
        let p = at(c.x, c.y)
        return Path(ellipseIn: CGRect(x: p.x - unit * rx, y: p.y - unit * ry, width: unit * rx * 2, height: unit * ry * 2))
    }
    private func glow(_ layer: GraphicsContext, _ c: CGPoint, _ r: Double, _ color: Color, _ opacity: Double) {
        layer.fill(Path(ellipseIn: box(c.x, c.y, r)), with: .radialGradient(
            Gradient(colors: [color.opacity(min(1, opacity)), color.opacity(min(1, opacity) * 0.35), .clear]), center: at(c.x, c.y), startRadius: 0, endRadius: unit * r))
    }
    private func star(_ layer: GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ color: Color) {
        var path = Path()
        path.addLines((0..<8).map { i in
            let angle = Double(i) * .pi / 4, reach = i.isMultiple(of: 2) ? r : r * 0.22
            return at(x + cos(angle) * reach, y + sin(angle) * reach)
        })
        path.closeSubpath()
        layer.fill(path, with: .color(color))
    }
    private func along(_ points: [(Double, Double)], _ t: Double) -> CGPoint {
        let place = t * Double(points.count - 1), i = min(points.count - 2, Int(place)), f = place - Double(i)
        return CGPoint(x: points[i].0 + (points[i + 1].0 - points[i].0) * f, y: points[i].1 + (points[i + 1].1 - points[i].1) * f)
    }
    private func cycle(_ seconds: Double) -> Double { fraction(time / seconds) * 2.2 }
    private func fraction(_ v: Double) -> Double { v - v.rounded(.down) }
    /// Steady pseudo-random 0...1, so particles keep their place between frames.
    private func noise(_ i: Int, _ salt: Int) -> Double {
        fraction(abs(sin(Double(i) * 12.9898 + Double(salt) * 78.233) * 43758.5453))
    }
}
