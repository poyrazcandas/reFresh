import SwiftUI

/// Figure geometry in body units: x runs from the midline, y from 0 (crown) to 100 (soles).
/// Everything is built once and only transformed when drawn.
enum Anatomy {
    typealias P = (CGFloat, CGFloat)

    struct Nerve {
        var stat: Stat
        var path: Path
        /// Evenly spaced points, for moving a signal along the nerve.
        var samples: [CGPoint]
        var width: CGFloat
        var carriesPulse: Bool
    }

    /// Nerves of one stat and width merged into a single path, which is far cheaper to stroke.
    struct Bundle {
        var stat: Stat
        var width: CGFloat
        var path: Path
    }

    static let heart = CGPoint(x: 1.5, y: 25.5)

    // MARK: Silhouette

    static let silhouette: Path = {
        let half: [P] = [
            (1.5, 0.28), (2.95, 1.2), (4.15, 3.0), (4.6, 5.4), (4.35, 7.8), (3.75, 9.9), (2.95, 11.6), (2.55, 13.2),
            (2.75, 14.9), (4.2, 16.4), (6.8, 17.5), (9.4, 18.5), (10.5, 20.6), (10.1, 24.0), (9.6, 27.0), (8.9, 30.5),
            (8.1, 34.0), (7.5, 37.2), (7.3, 39.8), (7.8, 43.0), (8.6, 46.4), (9.2, 50.0), (9.3, 54.0), (8.9, 59.0),
            (8.1, 64.5), (7.0, 69.4), (6.3, 72.6), (6.35, 75.2), (6.9, 78.6), (6.95, 82.0), (6.2, 86.6), (5.0, 91.4),
            (4.55, 94.6), (4.9, 96.6), (6.0, 98.4), (6.1, 99.5), (4.4, 100), (2.9, 99.5), (2.45, 97.0), (2.5, 93.6),
            (2.35, 89.0), (1.85, 83.6), (1.5, 79.2), (1.9, 75.2), (1.75, 71.6), (1.4, 66.5), (0.95, 60.5), (0.55, 56.2),
        ]
        var points = [CGPoint(x: 0, y: 0)]
        points += half.map { CGPoint(x: $0.0, y: $0.1) }
        points.append(CGPoint(x: 0, y: 53.6))
        points += half.reversed().map { CGPoint(x: -$0.0, y: $0.1) }

        let arm: [P] = [
            (8.2, 20.2), (9.7, 18.65), (12.1, 20.0), (13.6, 23.4), (13.8, 26.8), (14.0, 30.0), (14.7, 33.2), (15.9, 36.6),
            (16.9, 40.2), (17.3, 44.0), (17.4, 47.6), (18.6, 50.2), (19.3, 53.0), (19.1, 54.8), (17.4, 55.4), (15.4, 54.6),
            (15.0, 51.4), (15.3, 47.8), (14.5, 43.6), (13.0, 39.0), (12.0, 35.4), (11.2, 31.4), (10.2, 27.2), (8.4, 23.0),
        ]
        var body = smooth(points, closed: true)
        for side in [CGFloat(1), -1] {
            body = body.union(smooth(arm.map { CGPoint(x: side * $0.0, y: $0.1) }, closed: true))
            for finger in fingers {
                let line = smooth(finger.map { CGPoint(x: side * $0.0, y: $0.1) }, closed: false)
                body = body.union(line.strokedPath(StrokeStyle(lineWidth: 0.98, lineCap: .round, lineJoin: .round)))
            }
            body = body.union(Path(ellipseIn: CGRect(x: side * 4.65 - 0.55, y: 4.9, width: 1.1, height: 2.5)))
        }
        return body.settled
    }()

    /// Thumb first, then index to little finger. Palms face forward.
    private static let fingers: [[P]] = [
        [(18.2, 50.4), (19.9, 52.4), (20.8, 54.9)],
        [(18.7, 54.0), (19.4, 56.6), (19.9, 59.0)],
        [(17.7, 54.4), (18.2, 57.4), (18.6, 60.2)],
        [(16.7, 54.4), (16.95, 57.4), (17.15, 60.0)],
        [(15.8, 53.9), (15.8, 56.2), (15.85, 58.4)],
    ]

    /// Faint surface anatomy, so the body reads as a volume before any nerve is lit.
    static let contours: Path = {
        let sided: [[P]] = [
            [(4.2, 8.4), (3.2, 10.8), (1.3, 12.2), (0, 12.5)],                       // jaw
            [(3.0, 12.2), (1.8, 14.8), (0.6, 17.0)],                                 // neck
            [(0.7, 17.5), (3.6, 17.6), (6.6, 18.5), (9.2, 18.8)],                    // clavicle
            [(0.6, 18.4), (3.6, 18.6), (6.6, 19.5), (9.0, 19.7)],
            [(9.2, 18.9), (10.2, 22.0), (10.1, 25.0)],                               // deltoid
            [(9.9, 25.0), (7.6, 27.8), (4.2, 28.6), (0.8, 27.4)],                    // chest
            [(0.5, 19.0), (0.4, 24.0), (0.5, 29.6)],                                 // sternum
            [(0.8, 30.4), (3.6, 32.8), (5.9, 36.4), (6.4, 40.0)],                    // costal arch
            [(3.9, 34.0), (4.3, 39.0), (4.0, 44.0), (2.6, 49.0)],                    // rectus
            [(0.4, 35.4), (2.2, 35.0), (4.0, 35.6)], [(0.4, 38.6), (2.3, 38.2), (4.2, 38.8)],
            [(0.4, 42.0), (2.3, 41.8), (4.2, 42.2)],
            [(8.2, 44.6), (6.6, 47.6), (4.0, 50.6), (1.4, 52.8)],                    // groin
            [(12.9, 24.0), (13.0, 28.0), (13.2, 32.4)], [(10.9, 26.6), (12.1, 30.4), (12.9, 34.6)],  // upper arm
            [(12.7, 35.8), (13.8, 36.6), (15.2, 35.6)],                              // elbow
            [(14.6, 37.4), (15.6, 41.6), (16.3, 46.4)],                              // forearm
            [(15.5, 48.4), (16.4, 48.7), (17.3, 48.2)],                              // wrist
            [(18.3, 51.0), (17.3, 52.6), (16.9, 54.2)],                              // palm
            [(7.9, 51.0), (8.0, 58.0), (7.1, 65.0), (6.0, 70.0)],                    // thigh
            [(5.8, 51.6), (4.6, 58.0), (3.8, 64.0), (2.6, 69.6)],
            [(5.4, 62.0), (5.0, 67.0), (4.7, 70.4)],
            [(2.6, 73.0), (3.2, 71.2), (4.4, 70.9), (5.4, 71.8), (5.5, 73.8), (4.6, 75.4), (3.4, 75.2), (2.6, 73.0)], // knee
            [(4.0, 76.4), (4.1, 83.0), (3.8, 90.0), (3.6, 94.4)],                    // shin
            [(6.2, 76.8), (5.9, 82.0), (5.2, 87.6)], [(2.2, 77.6), (2.7, 82.6), (3.0, 87.0)],
            [(2.8, 95.6), (3.5, 96.4), (4.4, 95.4)],                                 // ankle
        ]
        var path = Path()
        for curve in sided {
            path.addPath(smooth(curve.map { CGPoint(x: $0.0, y: $0.1) }, closed: false))
            path.addPath(smooth(curve.map { CGPoint(x: -$0.0, y: $0.1) }, closed: false))
        }
        path.addEllipse(in: CGRect(x: -0.3, y: 40.0, width: 0.6, height: 0.8))
        return path
    }()

    static let heartShape: Path = {
        let outline: [P] = [(0.2, 23.4), (1.5, 22.9), (2.9, 23.6), (3.9, 25.4), (3.7, 27.2), (2.7, 28.6), (1.2, 27.7), (-0.1, 26.0), (-0.3, 24.5)]
        var path = smooth(outline.map { CGPoint(x: $0.0, y: $0.1) }, closed: true)
        let vessels: [[P]] = [
            [(0.7, 23.1), (0.6, 21.6), (1.4, 20.8), (2.3, 21.3), (2.4, 22.6)], [(1.5, 22.9), (1.4, 21.9), (1.7, 21.6)],
            [(0.9, 23.4), (1.8, 25.0), (2.6, 26.6), (2.8, 28.2)], [(1.8, 25.0), (3.0, 25.4)], [(1.3, 24.2), (0.8, 25.8), (1.4, 27.2)],
        ]
        for vessel in vessels { path.addPath(smooth(vessel.map { CGPoint(x: $0.0, y: $0.1) }, closed: false)) }
        return path
    }()

    static let lungs: Path = {
        let lung: [P] = [(1.6, 19.2), (3.6, 18.9), (5.6, 21.4), (6.8, 25.6), (7.1, 30.0), (6.2, 32.2), (3.8, 31.0), (2.6, 29.2), (3.2, 26.0), (1.9, 23.0)]
        var path = smooth(lung.map { CGPoint(x: -$0.0, y: $0.1) }, closed: true)
        path.addPath(smooth(lung.map { CGPoint(x: $0.0, y: $0.1) }, closed: true))
        return path
    }()

    // MARK: Nerves

    static let nerves: [Nerve] = brain + spine + chest + gut + arms + legs

    static let bundles: [Bundle] = {
        var result: [Bundle] = []
        for nerve in nerves {
            if let i = result.firstIndex(where: { $0.stat == nerve.stat && $0.width == nerve.width }) {
                result[i].path.addPath(nerve.path)
            } else {
                result.append(Bundle(stat: nerve.stat, width: nerve.width, path: nerve.path))
            }
        }
        return result
    }()

    private static let brain: [Nerve] = {
        let center = CGPoint(x: 0.18, y: 4.75)
        // Folds: wavy arcs from the top of each hemisphere round to the base.
        var folds: [[P]] = []
        for (ring, f) in [CGFloat(1.0), 0.78, 0.56, 0.33].enumerated() {
            let count = [22, 18, 14, 8][ring]
            folds.append((0...count).map { n in
                let angle = (-88 + 170 * CGFloat(n) / CGFloat(count)) * .pi / 180
                let wave = ring == 0 ? 0.025 : 0.085
                let radius = f + wave * sin(CGFloat(n) * 2.1 + CGFloat(ring) * 1.7)
                return (center.x + 3.75 * radius * cos(angle), center.y + 3.75 * radius * sin(angle))
            })
        }
        let links: [[P]] = (0..<7).map { n in
            let angle = (-70 + 24 * CGFloat(n)) * .pi / 180
            return [CGFloat(0.98), 0.80, 0.60, 0.36].enumerated().map { k, f in
                let a = angle + (k.isMultiple(of: 2) ? 0.07 : -0.07)
                return (center.x + 3.75 * f * cos(a), center.y + 3.75 * f * sin(a))
            }
        }
        return both(folds, .focus, width: 0.13)
            + both(links, .focus, width: 0.10, pulse: false)
            + both([ // cerebellum
                [(0.2, 8.5), (1.1, 8.3), (2.1, 8.7)], [(0.2, 8.9), (1.1, 8.8), (1.9, 9.2)], [(0.2, 9.3), (0.9, 9.3), (1.5, 9.6)],
            ], .focus, width: 0.10, pulse: false)
            + both([ // facial branches
                [(1.2, 9.4), (2.8, 8.8), (3.9, 7.4), (4.1, 5.6)],
                [(2.8, 8.8), (3.1, 9.8), (2.6, 11.0), (1.5, 11.9)],
                [(2.8, 8.8), (2.4, 9.9), (1.4, 10.6), (0.6, 10.8)],
            ], .focus, width: 0.10)
    }()

    private static let spine: [Nerve] = {
        var result = [
            nerve([(0, 8.6), (0, 18), (0.2, 28), (0, 38), (0, 51.6)], .discipline, width: 0.36),
        ] + both([[(0.9, 12.6), (1.25, 20), (1.35, 30), (1.25, 40), (0.5, 50.8)]], .discipline, width: 0.12)
        for i in 0..<25 {
            let y = 12.8 + CGFloat(i) * 1.56
            let w: CGFloat = 0.75 + CGFloat(i) * 0.02
            result.append(nerve([(-w, y + 0.5), (-w * 0.45, y - 0.1), (0, y + 0.1), (w * 0.45, y - 0.1), (w, y + 0.5)], .discipline, width: 0.14, pulse: false))
        }
        return result
    }()

    private static let chest: [Nerve] = {
        let widths: [CGFloat] = [4.2, 5.7, 6.7, 7.3, 7.7, 7.8, 7.7, 7.4, 6.9, 6.1, 5.0]
        let ribs: [[P]] = widths.enumerated().map { i, w in
            let y = 18.7 + CGFloat(i) * 1.5
            return [(0.5, y), (w * 0.55, y - 0.4), (w, y + 1.6), (w * 0.84, y + 3.1), (w * 0.45, y + 3.9)]
        }
        let slips: [[P]] = widths.enumerated().map { i, w in
            let y = 18.7 + CGFloat(i) * 1.5
            return [(w * 0.5, y - 0.35), (w * 0.80, y + 0.9), (w * 0.88, y + 2.3), (w * 0.66, y + 3.0)]
        }
        return both(ribs, .energy, width: 0.14)
            + both(slips, .energy, width: 0.07, pulse: false)
            + both([ // phrenic nerve to the diaphragm
                [(0.8, 13.6), (2.2, 18.5), (3.0, 25.0), (3.4, 31.4)],
                [(0.3, 33.0), (2.4, 31.6), (4.6, 31.8), (7.2, 34.2)],
            ], .energy, width: 0.12)
            + [ // cardiac plexus
                nerve([(0.4, 20.4), (0.2, 23.4), (-0.6, 25.8), (0.4, 28.2), (2.0, 28.8)], .energy, width: 0.11),
                nerve([(0.6, 20.4), (2.2, 22.4), (3.9, 24.6), (3.6, 27.4), (2.2, 28.8)], .energy, width: 0.11),
                nerve([(0.8, 21.2), (1.4, 23.4), (2.4, 25.6), (2.6, 28.2)], .energy, width: 0.09),
                nerve([(-0.4, 25.2), (1.2, 24.4), (3.2, 25.2)], .energy, width: 0.09),
            ]
    }()

    private static let gut: [Nerve] = {
        // Small intestine: loose, uneven loops.
        let coil: [P] = [
            (0.3, 37.6), (2.4, 38.2), (3.0, 39.6), (1.0, 40.2), (-1.8, 39.7), (-3.2, 40.9), (-1.9, 42.2), (0.6, 41.7),
            (2.8, 42.2), (2.9, 43.7), (0.9, 44.0), (-1.4, 43.6), (-2.9, 44.6), (-1.7, 46.0), (0.5, 45.6), (1.9, 46.6), (0.6, 47.9),
        ]
        return both([
            [(0.6, 10.5), (1.7, 15.5), (2.2, 22.5), (1.8, 29.5), (0.5, 35.4)], // vagus
        ], .calm, width: 0.22)
            + both([ // solar plexus
                [(0.2, 35.6), (1.7, 33.9), (3.6, 34.0), (5.2, 35.8)],
                [(0.2, 35.8), (2.2, 35.6), (4.4, 36.9), (5.6, 39.4)],
                [(0.2, 36.0), (1.8, 37.0), (3.4, 39.2), (4.2, 42.2)],
                [(0.2, 36.2), (1.0, 38.6), (1.7, 41.8), (1.6, 45.4)],
                [(5.2, 35.8), (5.9, 39.6), (5.6, 43.4), (4.0, 46.8), (1.4, 48.6)],
            ], .calm, width: 0.15)
            + both([
                [(3.6, 34.0), (3.4, 36.6), (3.4, 39.2)], [(4.4, 36.9), (4.9, 40.0), (4.2, 42.2), (4.0, 46.8)],
                [(1.6, 45.4), (2.6, 46.8), (4.0, 46.8)],
            ], .calm, width: 0.10, pulse: false)
            + [nerve(coil, .calm, width: 0.12)]
    }()

    private static let arms: [Nerve] = {
        // Five roots leave the neck, merge at the collarbone, then split into the arm's four nerves.
        let roots: [[P]] = (0..<5).map { i in
            let n = CGFloat(i)
            return [(0.5, 12.8 + n * 1.0), (3.2, 15.2 + n * 0.75), (6.4, 17.6 + n * 0.45), (9.4, 19.8 + n * 0.25)]
        }
        let digital: [[P]] = fingers.map { finger in
            [(16.6, 50.2), ((16.6 + finger[0].0) / 2, (50.4 + finger[0].1) / 2)] + finger
        }
        return both(roots, .social, width: 0.16)
            + both([
                [(9.4, 20.0), (11.6, 23.4), (12.4, 28.5), (13.4, 34.4), (14.9, 40.6), (16.0, 46.6), (16.6, 50.2)],
                [(9.4, 20.6), (10.9, 24.8), (11.7, 30.0), (12.7, 35.8), (14.1, 41.4), (15.5, 47.0), (16.0, 50.8), (15.8, 53.9)],
                [(9.4, 19.8), (12.4, 22.4), (13.2, 27.2), (13.6, 32.0), (15.3, 37.4), (16.5, 43.0), (17.2, 48.6), (18.2, 50.4)],
            ], .social, width: 0.22)
            + both([
                [(10.6, 21.8), (12.0, 26.0), (12.9, 31.0), (14.3, 36.0), (15.7, 42.0), (16.6, 47.6)],
                [(13.6, 32.0), (14.3, 34.6), (14.2, 38.0), (15.1, 43.0), (16.0, 46.6)],
            ], .social, width: 0.13)
            + both(digital, .social, width: 0.12, pulse: false)
    }()

    private static let legs: [Nerve] = {
        let lumbar: [[P]] = (0..<4).map { i in
            let n = CGFloat(i)
            return [(0.4, 40.6 + n * 1.7), (2.6, 43.8 + n * 1.2), (4.8, 47.4 + n * 0.6), (6.2, 51.4)]
        }
        let sacral: [[P]] = (0..<4).map { i in
            let n = CGFloat(i)
            return [(0.3, 47.6 + n * 1.0), (1.6, 49.6 + n * 0.7), (3.0, 52.0 + n * 0.3), (4.0, 55.6)]
        }
        let toes: [[P]] = (0..<4).map { i in
            let n = CGFloat(i)
            return [(3.7, 95.4), (3.4 + n * 0.45, 97.2), (3.2 + n * 0.75, 99.0)]
        }
        return both(lumbar, .body, width: 0.15)
            + both(sacral, .body, width: 0.15)
            + both([
                [(4.0, 55.6), (4.5, 61), (4.2, 67), (3.9, 72.4)],                                          // sciatic
                [(3.9, 72.4), (3.6, 78), (3.9, 84), (3.6, 90), (3.7, 95.4)],                               // tibial
                [(3.9, 72.4), (5.6, 75.6), (5.9, 80.4), (5.2, 86.4), (4.3, 91.8), (4.4, 95.6), (5.3, 98.4)], // peroneal
                [(6.2, 51.4), (6.4, 57), (5.9, 63), (5.3, 69), (5.0, 73.6)],                               // femoral
            ], .body, width: 0.22)
            + both([
                [(6.2, 51.4), (7.9, 55), (7.9, 61), (7.0, 67), (6.0, 71.4)],                               // lateral cutaneous
                [(6.2, 51.4), (4.0, 57), (2.8, 63), (2.4, 69), (2.3, 75), (2.6, 82), (3.0, 89), (2.9, 96)], // saphenous
                [(1.0, 51.4), (2.0, 55), (2.2, 60), (1.9, 65)],                                            // obturator
                [(3.6, 78), (2.6, 80.6), (2.6, 85.4), (3.0, 89.6)],
            ], .body, width: 0.13)
            + both(toes, .body, width: 0.10, pulse: false)
    }()

    // MARK: Fine network

    struct Network {
        var web: [Stat: Path] = [:]
        /// Ganglia and branch points.
        var nodes: [Stat: Path] = [:]
    }

    /// Fine branches grown from the main nerves. Seeded, so the body is the same on every launch.
    static let network: Network = {
        var random = Seeded(state: 0x5EED_2026)
        var result = Network()
        let skin = silhouette

        func add(_ points: [CGPoint], _ stat: Stat) {
            result.web[stat, default: Path()].addPath(smooth(points, closed: false))
            result.web[stat, default: Path()].addPath(smooth(points.map { CGPoint(x: -$0.x, y: $0.y) }, closed: false))
        }
        func node(_ p: CGPoint, _ r: CGFloat, _ stat: Stat) {
            for x in p.x == 0 ? [0] : [p.x, -p.x] {
                result.nodes[stat, default: Path()].addEllipse(in: CGRect(x: x - r, y: p.y - r, width: r * 2, height: r * 2))
            }
        }
        func grow(from start: CGPoint, angle: CGFloat, length: CGFloat, depth: Int, _ stat: Stat) {
            var points = [start]
            var heading = angle
            let bend = random.next(-0.28, 0.28)
            for _ in 0..<4 {
                heading += bend + random.next(-0.16, 0.16)
                let last = points[points.count - 1]
                let next = CGPoint(x: last.x + cos(heading) * length / 4, y: last.y + sin(heading) * length / 4)
                // Stay under the skin and on this side of the body.
                guard next.x > 0.25, skin.contains(next), skin.contains(CGPoint(x: next.x + cos(heading) * 0.35, y: next.y + sin(heading) * 0.35)) else { break }
                points.append(next)
            }
            guard points.count > 2 else { return }
            add(points, stat)
            guard depth > 0 else { return }
            for side in [CGFloat(1), -1] where random.next(0, 1) < 0.72 {
                grow(from: points[random.next(0, 1) < 0.5 ? 2 : points.count - 1], angle: heading + side * random.next(0.35, 0.85),
                     length: length * random.next(0.5, 0.78), depth: depth - 1, stat)
            }
        }

        let spacing: [Stat: Int] = [.body: 4, .social: 5, .energy: 11, .calm: 10, .focus: 12]
        for nerve in nerves where nerve.carriesPulse {
            // Mirrored nerves grow together, so only walk the right-hand ones.
            // Plexus roots run too close together to branch.
            guard ![0.15, 0.16].contains(nerve.width), let step = spacing[nerve.stat], nerve.samples.map(\.x).max() ?? 0 > 0.5, nerve.samples[24].x > 0 else { continue }
            for i in stride(from: 5, to: 46, by: step) {
                let a = nerve.samples[i], b = nerve.samples[i + 1]
                let heading = atan2(b.y - a.y, b.x - a.x)
                let side: CGFloat = random.next(0, 1) < 0.5 ? 1 : -1
                let reach: CGFloat = nerve.stat == .focus ? 0.7 : (nerve.stat == .body ? 3.4 : 2.4)
                grow(from: a, angle: heading + side * random.next(0.4, 1.0), length: reach * random.next(0.7, 1.2), depth: nerve.stat == .focus ? 0 : 2, nerve.stat)
                if nerve.width >= 0.2, i.isMultiple(of: 3) { node(a, 0.16, nerve.stat) }
            }
        }
        for i in 0..<25 {
            let y = 13.4 + CGFloat(i) * 1.5
            node(CGPoint(x: 1.0 + 0.35 * sin(CGFloat(i) / 24 * .pi), y: y), 0.17, .discipline)
        }
        node(CGPoint(x: 0, y: 35.8), 0.5, .calm)
        for p in [CGPoint(x: 5.2, y: 35.8), CGPoint(x: 3.4, y: 39.2), CGPoint(x: 4.0, y: 46.8), CGPoint(x: 1.6, y: 45.4)] { node(p, 0.2, .calm) }
        for p in [CGPoint(x: 9.4, y: 20.2), CGPoint(x: 13.6, y: 32), CGPoint(x: 16.6, y: 50.2)] { node(p, 0.28, .social) }
        for p in [CGPoint(x: 6.2, y: 51.4), CGPoint(x: 4.0, y: 55.6), CGPoint(x: 3.9, y: 72.4), CGPoint(x: 3.7, y: 95.4)] { node(p, 0.32, .body) }
        return result
    }()

    private struct Seeded {
        var state: UInt64
        mutating func next(_ low: CGFloat, _ high: CGFloat) -> CGFloat {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return low + (high - low) * CGFloat((state >> 33) & 0xFFFFFF) / CGFloat(0xFFFFFF)
        }
    }

    // MARK: Building blocks

    private static func nerve(_ points: [(CGFloat, CGFloat)], _ stat: Stat, width: CGFloat, pulse: Bool = true) -> Nerve {
        let points = points.map { CGPoint(x: $0.0, y: $0.1) }
        return Nerve(stat: stat, path: smooth(points, closed: false), samples: resample(points, count: 48), width: width, carriesPulse: pulse)
    }

    private static func both(_ curves: [[(CGFloat, CGFloat)]], _ stat: Stat, width: CGFloat, pulse: Bool = true) -> [Nerve] {
        curves.flatMap { curve in
            [nerve(curve, stat, width: width, pulse: pulse),
             nerve(curve.map { (-$0.0, $0.1) }, stat, width: width, pulse: pulse)]
        }
    }

    /// Catmull–Rom control points, so curves pass through every listed point.
    private static func controls(_ p: [CGPoint], _ i: Int, closed: Bool) -> (CGPoint, CGPoint, CGPoint, CGPoint) {
        func at(_ index: Int) -> CGPoint {
            closed ? p[(index + p.count) % p.count] : p[min(max(index, 0), p.count - 1)]
        }
        let a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2)
        return (b, CGPoint(x: b.x + (c.x - a.x) / 6, y: b.y + (c.y - a.y) / 6),
                CGPoint(x: c.x - (d.x - b.x) / 6, y: c.y - (d.y - b.y) / 6), c)
    }

    private static func smooth(_ points: [CGPoint], closed: Bool) -> Path {
        var path = Path()
        path.move(to: points[0])
        for i in 0..<(closed ? points.count : points.count - 1) {
            let c = controls(points, i, closed: closed)
            path.addCurve(to: c.3, control1: c.1, control2: c.2)
        }
        if closed { path.closeSubpath() }
        return path
    }

    private static func resample(_ points: [CGPoint], count: Int) -> [CGPoint] {
        var dense: [CGPoint] = []
        for i in 0..<(points.count - 1) {
            let c = controls(points, i, closed: false)
            for step in 0..<12 {
                let t = CGFloat(step) / 12, u = 1 - t
                let w = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
                dense.append(CGPoint(x: c.0.x * w.0 + c.1.x * w.1 + c.2.x * w.2 + c.3.x * w.3,
                                     y: c.0.y * w.0 + c.1.y * w.1 + c.2.y * w.2 + c.3.y * w.3))
            }
        }
        dense.append(points[points.count - 1])
        var lengths: [CGFloat] = [0]
        for i in 1..<dense.count { lengths.append(lengths[i - 1] + hypot(dense[i].x - dense[i - 1].x, dense[i].y - dense[i - 1].y)) }
        let total = lengths.last ?? 1
        var cursor = 0
        return (0..<count).map { n in
            let goal = total * CGFloat(n) / CGFloat(count - 1)
            while cursor < dense.count - 2 && lengths[cursor + 1] < goal { cursor += 1 }
            let span = max(lengths[cursor + 1] - lengths[cursor], 0.0001)
            let t = min(1, max(0, (goal - lengths[cursor]) / span))
            return CGPoint(x: dense[cursor].x + (dense[cursor + 1].x - dense[cursor].x) * t,
                           y: dense[cursor].y + (dense[cursor + 1].y - dense[cursor].y) * t)
        }
    }
}

/// Animatable bundle of everything that changes how the nerves glow.
struct NerveLevels: VectorArithmetic {
    /// One 0...1 level per stat, then one 0...1 emphasis per stat.
    var values: [Double]

    init(values: [Double]) { self.values = values }

    init(stats: PlayerStatsSnapshot, highlighted: Set<Stat>) {
        values = Stat.allCases.map { Double(stats[$0]) / 100 }
            + Stat.allCases.map { highlighted.isEmpty ? 0.5 : (highlighted.contains($0) ? 1 : 0) }
    }

    func level(_ stat: Stat) -> Double { value(Self.index[stat] ?? 0) }
    func emphasis(_ stat: Stat) -> Double { value((Self.index[stat] ?? 0) + Stat.allCases.count) }
    private func value(_ i: Int) -> Double { i < values.count ? values[i] : 0 }
    private static let index = Dictionary(uniqueKeysWithValues: Stat.allCases.enumerated().map { ($1, $0) })

    static var zero: NerveLevels { NerveLevels(values: Array(repeating: 0, count: Stat.allCases.count * 2)) }
    static func + (a: Self, b: Self) -> Self { combine(a, b, +) }
    static func - (a: Self, b: Self) -> Self { combine(a, b, -) }
    mutating func scale(by rhs: Double) { values = values.map { $0 * rhs } }
    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

    private static func combine(_ a: Self, _ b: Self, _ op: (Double, Double) -> Double) -> Self {
        NerveLevels(values: (0..<max(a.values.count, b.values.count)).map { op(a.value($0), b.value($0)) })
    }
}

/// The body and its nerves. Only redraws when a stat or the highlight changes.
struct NervousSystemCanvas: View, Animatable {
    var levels: NerveLevels
    var transform: CGAffineTransform

    var animatableData: NerveLevels {
        get { levels }
        set { levels = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            let unit = transform.a
            let body = Anatomy.silhouette.applying(transform)

            var halo = context
            halo.addFilter(.blur(radius: unit * 3))
            halo.fill(body, with: .color(AppTheme.cyan.opacity(0.13)))

            context.fill(body, with: .linearGradient(
                Gradient(colors: [Color(red: 0.045, green: 0.105, blue: 0.18), Color(red: 0.025, green: 0.055, blue: 0.11)]),
                startPoint: CGPoint(x: 0, y: transform.ty), endPoint: CGPoint(x: 0, y: transform.ty + unit * 100)
            ))

            var inner = context
            inner.clip(to: body)

            // Light catching the edge from inside is what makes it read as glass, not an outline.
            var wide = inner
            wide.addFilter(.blur(radius: unit * 1.1))
            wide.stroke(body, with: .color(AppTheme.cyan.opacity(0.34)), lineWidth: unit * 2.2)
            var tight = inner
            tight.addFilter(.blur(radius: unit * 0.3))
            tight.stroke(body, with: .color(AppTheme.cyan.opacity(0.55)), lineWidth: unit * 0.6)

            let lungs = Anatomy.lungs.applying(transform)
            inner.fill(lungs, with: .color(AppTheme.cyan.opacity(0.03 + 0.05 * levels.level(.energy))))
            inner.stroke(lungs, with: .color(AppTheme.cyan.opacity(0.16)), lineWidth: max(0.5, unit * 0.09))
            inner.stroke(Anatomy.contours.applying(transform), with: .color(AppTheme.ice.opacity(0.24)),
                         style: StrokeStyle(lineWidth: max(0.5, unit * 0.11), lineCap: .round))

            let heart = Anatomy.heart.applying(transform)
            let r = unit * (3.5 + 4 * levels.level(.energy))
            inner.fill(Path(ellipseIn: CGRect(x: heart.x - r, y: heart.y - r, width: r * 2, height: r * 2)), with: .radialGradient(
                Gradient(colors: [AppTheme.magenta.opacity(0.25 + 0.45 * levels.level(.energy)), .clear]),
                center: heart, startRadius: 0, endRadius: r
            ))

            let clarity = 1 - 0.35 * levels.level(.fog)
            for (stat, web) in Anatomy.network.web {
                inner.stroke(web.applying(transform), with: .color(AppTheme.stat(stat).opacity(0.13 + 0.50 * strength(stat) * clarity)),
                             style: StrokeStyle(lineWidth: max(0.45, unit * 0.075), lineCap: .round))
            }
            var glow = inner
            glow.addFilter(.blur(radius: unit * 0.5))
            for bundle in Anatomy.bundles {
                let power = strength(bundle.stat) * clarity
                glow.stroke(bundle.path.applying(transform), with: .color(AppTheme.stat(bundle.stat).opacity(0.75 * power)),
                            style: StrokeStyle(lineWidth: bundle.width * unit * (1.2 + 2.4 * power), lineCap: .round))
            }
            for bundle in Anatomy.bundles {
                let power = strength(bundle.stat) * clarity
                let style = StrokeStyle(lineWidth: max(0.6, bundle.width * unit * (0.7 + 0.4 * power)), lineCap: .round)
                let path = bundle.path.applying(transform)
                inner.stroke(path, with: .color(AppTheme.stat(bundle.stat).opacity(0.26 + 0.74 * power)), style: style)
                // A hot core on the thick nerves keeps them distinct from the network around them.
                if bundle.width >= 0.2 {
                    inner.stroke(path, with: .color(.white.opacity(0.65 * power * power)), style: StrokeStyle(lineWidth: style.lineWidth * 0.4, lineCap: .round))
                }
            }
            for (stat, nodes) in Anatomy.network.nodes {
                let power = strength(stat) * clarity
                let path = nodes.applying(transform)
                glow.fill(path, with: .color(AppTheme.stat(stat).opacity(power)))
                inner.fill(path, with: .color(AppTheme.ice.opacity(0.25 + 0.7 * power)))
            }
            inner.stroke(Anatomy.heartShape.applying(transform), with: .color(AppTheme.magenta.opacity(0.45 + 0.5 * levels.level(.energy))),
                         style: StrokeStyle(lineWidth: max(0.6, unit * 0.13), lineCap: .round))
            context.stroke(body, with: .color(AppTheme.ice.opacity(0.38)), lineWidth: 0.8)
        }
        .accessibilityHidden(true)
    }

    private func strength(_ stat: Stat) -> Double {
        let level = levels.level(stat)
        let base = 0.08 + 0.85 * level * level.squareRoot()
        let emphasis = levels.emphasis(stat)
        return emphasis > 0.5
            ? min(1, base + (emphasis - 0.5) * 1.1)
            : max(0, base * (0.35 + 1.3 * emphasis))
    }
}

struct Surge: Equatable {
    var start: Date
    var stats: Set<Stat>
    var negative: Bool
    static let duration = 1.3
}

/// Everything that moves: signals in the nerves, the heartbeat, the fog, and a surge when a rite lands.
struct NerveSignalLayer: View {
    var stats: PlayerStatsSnapshot
    var surge: Surge?
    var combos: [Combo.Kind]
    var burst: ComboBurst?
    var transform: CGAffineTransform
    var paused: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: paused)) { timeline in
            Canvas(rendersAsynchronously: true) { context, _ in
                let time = timeline.date.timeIntervalSinceReferenceDate
                if !combos.isEmpty {
                    let age = burst.map { timeline.date.timeIntervalSince($0.start) } ?? 0
                    let playing = burst.flatMap { age >= 0 && age < ComboBurst.duration ? (kind: $0.kind, radiant: $0.radiant, age: age) : nil }
                    ComboPainter(context: context, transform: transform, time: time, active: combos, burst: playing).draw()
                }
                drawHeart(context, time)
                drawPulses(context, time)
                if let surge { drawSurge(context, surge, timeline.date.timeIntervalSince(surge.start)) }
                drawFog(context, time)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func drawHeart(_ context: GraphicsContext, _ time: Double) {
        let rate = stats.rest ? 0.8 : 0.95 + Double(stats[.energy]) / 250
        let phase = (time * rate).truncatingRemainder(dividingBy: 1)
        let beat = exp(-phase * 9) + 0.6 * exp(-abs(phase - 0.22) * 16)
        let center = Anatomy.heart.applying(transform)
        let r = transform.a * (1.5 + 0.7 * beat)
        context.fill(circle(center, r * 2), with: .radialGradient(
            Gradient(colors: [AppTheme.magenta.opacity(0.5 + 0.4 * beat), .clear]), center: center, startRadius: 0, endRadius: r * 2))
        context.fill(circle(center, r * 0.45), with: .color(.white.opacity(0.75)))
    }

    /// Signals fade by shrinking, so every dot of one stat and trail step shares a single fill.
    private func drawPulses(_ context: GraphicsContext, _ time: Double) {
        let trail = 3
        var heads = Path()
        var tails: [Stat: [Path]] = [:]
        for (index, nerve) in Anatomy.nerves.enumerated() where nerve.carriesPulse {
            let level = Double(stats[nerve.stat]) / 100
            let travel = (time * (0.10 + 0.32 * level) + Double(index) * 0.381).truncatingRemainder(dividingBy: 1)
            let size = transform.a * (0.14 + 0.28 * level) * sin(travel * .pi).squareRoot()
            for step in 0..<trail {
                let position = travel - Double(step) * 0.022
                guard position >= 0 else { continue }
                let r = size * (1 - CGFloat(step) * 0.22)
                let point = sample(nerve, position)
                let rect = CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
                if step == 0 {
                    heads.addEllipse(in: rect)
                } else {
                    tails[nerve.stat, default: Array(repeating: Path(), count: trail - 1)][step - 1].addEllipse(in: rect)
                }
            }
        }
        for (stat, steps) in tails {
            for (step, path) in steps.enumerated() {
                context.fill(path, with: .color(AppTheme.stat(stat).opacity(0.6 - 0.25 * Double(step))))
            }
        }
        context.fill(heads, with: .color(.white.opacity(0.85)))
    }

    private func drawSurge(_ context: GraphicsContext, _ surge: Surge, _ age: Double) {
        guard age >= 0, age < Surge.duration else { return }
        let progress = age / Surge.duration
        let head = min(1, progress * 1.7)
        let fade = 1 - max(0, progress - 0.45) / 0.55
        let color = surge.negative ? AppTheme.magenta : Color.white
        for nerve in Anatomy.nerves where surge.stats.contains(nerve.stat) {
            let path = nerve.path.trimmedPath(from: max(0, head - 0.75), to: head).applying(transform)
            context.stroke(path, with: .color(color.opacity(0.28 * fade)), style: StrokeStyle(lineWidth: transform.a * nerve.width * 4, lineCap: .round))
            context.stroke(path, with: .color(color.opacity(0.95 * fade)), style: StrokeStyle(lineWidth: max(1, transform.a * nerve.width), lineCap: .round))
        }
        for stat in surge.stats {
            guard let web = Anatomy.network.web[stat] else { continue }
            context.stroke(web.applying(transform), with: .color(color.opacity(0.55 * sin(min(1, progress * 1.25) * .pi))), lineWidth: max(0.5, transform.a * 0.09))
        }
        // The burst leaves through the platform under the feet.
        let spread = transform.a * (20 + 9 * progress)
        let center = CGPoint(x: 0, y: 99).applying(transform)
        let ring = CGRect(x: center.x - spread, y: center.y - spread * 0.18, width: spread * 2, height: spread * 0.36)
        context.stroke(Path(ellipseIn: ring), with: .color((surge.negative ? AppTheme.magenta : AppTheme.cyan).opacity(0.7 * (1 - progress))), lineWidth: 2 * (1 - progress) + 0.5)
    }

    private func drawFog(_ context: GraphicsContext, _ time: Double) {
        let density = max(0, Double(stats.brainFog) - 14) / 82
        guard density > 0 else { return }
        for i in 0..<9 {
            let seed = Double(i) * 2.399
            let reach = 2.0 + 4.6 * (Double(i) / 9)
            let center = CGPoint(
                x: cos(seed + time * 0.10) * reach + sin(time * 0.23 + seed) * 0.8,
                y: 5.2 + sin(seed + time * 0.08) * reach * 0.75 + cos(time * 0.19 + seed) * 0.6
            ).applying(transform)
            let r = transform.a * (4.2 + 2.6 * density + 0.6 * sin(time * 0.3 + seed))
            context.fill(circle(center, r), with: .radialGradient(
                Gradient(colors: [AppTheme.haze.opacity(0.24 * density), AppTheme.haze.opacity(0.09 * density), .clear]),
                center: center, startRadius: 0, endRadius: r))
        }
    }

    private func sample(_ nerve: Anatomy.Nerve, _ t: Double) -> CGPoint {
        let index = min(nerve.samples.count - 1, max(0, Int(t * Double(nerve.samples.count - 1))))
        let next = min(nerve.samples.count - 1, index + 1)
        let f = CGFloat(t * Double(nerve.samples.count - 1)) - CGFloat(index)
        let a = nerve.samples[index], b = nerve.samples[next]
        return CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f).applying(transform)
    }

    private func circle(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }
}
