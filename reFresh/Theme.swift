import SwiftUI

extension Font {
    static func stoic(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    /// Wide numerals and titles. Everything else stays in the regular width.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight).width(.expanded)
    }
}

/// Cyan is anything live or gained, magenta is anything it costs you. Everything else is quiet.
enum AppTheme {
    static let background = Color(red: 0.020, green: 0.027, blue: 0.055)
    static let text = Color(red: 0.92, green: 0.95, blue: 1.00)
    static let mutedText = Color(red: 0.58, green: 0.64, blue: 0.76)

    static let cyan = Color(red: 0.30, green: 0.90, blue: 1.00)
    static let magenta = Color(red: 1.00, green: 0.36, blue: 0.74)
    static let violet = Color(red: 0.66, green: 0.56, blue: 1.00)
    static let mint = Color(red: 0.36, green: 0.98, blue: 0.80)
    static let ice = Color(red: 0.80, green: 0.93, blue: 1.00)
    static let haze = Color(red: 0.70, green: 0.68, blue: 0.86)

    static let surface = Color.white.opacity(0.035)
    static let raised = Color.white.opacity(0.075)
    static let hairline = Color.white.opacity(0.085)

    static let card = Color(red: 0.045, green: 0.058, blue: 0.105)
    static let secondary = Color(red: 0.08, green: 0.10, blue: 0.17)
    static let muted = Color(red: 0.12, green: 0.15, blue: 0.24)
    static let border = Color(red: 0.24, green: 0.30, blue: 0.42)
    static let primary = cyan
    static let destructive = magenta

    static func stat(_ stat: Stat) -> Color {
        switch stat {
        case .fog: return haze
        case .focus: return violet
        case .calm: return mint
        case .discipline: return ice
        case .energy, .body, .social: return cyan
        }
    }

    static func palette(_ color: PaletteColor) -> Color {
        switch color {
        case .violet: return violet
        case .sky: return Color(red: 0.40, green: 0.70, blue: 1.00)
        case .emerald: return mint
        case .amber: return Color(red: 1.00, green: 0.80, blue: 0.40)
        case .rose: return Color(red: 1.00, green: 0.45, blue: 0.55)
        case .cyan: return cyan
        case .orange: return Color(red: 1.00, green: 0.60, blue: 0.32)
        case .fuchsia: return magenta
        }
    }

    static func scopeAccent(_ scope: TodoScope) -> Color {
        switch scope {
        case .timed: return violet
        case .day: return mint
        case .week: return cyan
        case .month: return ice
        }
    }
}

extension View {
    @ViewBuilder
    func optionalGesture<G: Gesture>(_ gesture: G?) -> some View {
        if let gesture { self.gesture(gesture) } else { self }
    }

    func glassPanel(padding: CGFloat = 14) -> some View {
        self.padding(padding)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(AppTheme.hairline))
    }

    func chromeCard() -> some View { glassPanel(padding: 16) }
}

extension Int {
    /// "+8" or "−8", with a real minus sign.
    var signed: String { self > 0 ? "+\(self)" : (self < 0 ? "−\(-self)" : "0") }
}

/// Deep field behind every tab. Static on purpose: the figure is the only thing that moves.
struct BackdropView: View {
    var phase: DayPhase

    private var glow: Color {
        switch phase {
        case .morning: return Color(red: 0.10, green: 0.38, blue: 0.52)
        case .day: return Color(red: 0.06, green: 0.30, blue: 0.42)
        case .night: return Color(red: 0.28, green: 0.14, blue: 0.46)
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppTheme.background
                RadialGradient(
                    colors: [glow.opacity(0.42), glow.opacity(0.12), .clear],
                    center: UnitPoint(x: 0.5, y: 0.42),
                    startRadius: 0,
                    endRadius: max(geo.size.width, geo.size.height) * 0.52
                )
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: phase)
    }
}
