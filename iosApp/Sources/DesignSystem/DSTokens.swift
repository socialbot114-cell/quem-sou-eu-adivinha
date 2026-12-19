import SwiftUI

/// Design 2.0 tokens and components. Values come from docs/DESIGN_2.0.md.
enum DS {
    enum Color {
        /// #0F0A1C. Background of immersive secret and result screens.
        static let bgImmersive = SwiftUI.Color(red: 15.0 / 255, green: 10.0 / 255, blue: 28.0 / 255)
        /// #1B1330. Cards on dark backgrounds.
        static let surfaceDark = SwiftUI.Color(red: 27.0 / 255, green: 19.0 / 255, blue: 48.0 / 255)
        /// #24173F. Revealed impostor card.
        static let surfaceSpy = SwiftUI.Color(red: 36.0 / 255, green: 23.0 / 255, blue: 63.0 / 255)
        /// #FFFFFF. Light card.
        static let surfaceLight = SwiftUI.Color(red: 1, green: 1, blue: 1)
        /// #F6F4FB. Light lilac canvas.
        static let canvasLight = SwiftUI.Color(red: 246.0 / 255, green: 244.0 / 255, blue: 251.0 / 255)
        /// #6C3BF4. Secondary action and brand identity.
        static let brandPurple = SwiftUI.Color(red: 108.0 / 255, green: 59.0 / 255, blue: 244.0 / 255)
        /// #2A1566. Glow, gradients and the back of the secret card.
        static let brandPurpleDeep = SwiftUI.Color(red: 42.0 / 255, green: 21.0 / 255, blue: 102.0 / 255)
        /// #C8F169. Main CTA, success, agent.
        static let accentLime = SwiftUI.Color(red: 200.0 / 255, green: 241.0 / 255, blue: 105.0 / 255)
        /// #FF6B6B. Impostor, alert, error.
        static let accentCoral = SwiftUI.Color(red: 1, green: 107.0 / 255, blue: 107.0 / 255)
        /// #141026. Text on lime. Never white.
        static let textOnLime = SwiftUI.Color(red: 20.0 / 255, green: 16.0 / 255, blue: 38.0 / 255)
        /// #F7F5FF. Primary text on dark backgrounds.
        static let textPrimaryDark = SwiftUI.Color(red: 247.0 / 255, green: 245.0 / 255, blue: 255.0 / 255)
        /// #A59EC0. Secondary text on dark backgrounds.
        static let textSecondaryDark = SwiftUI.Color(red: 165.0 / 255, green: 158.0 / 255, blue: 192.0 / 255)
        /// White at 8%. Border of dark cards.
        static let borderSubtle = SwiftUI.Color.white.opacity(0.08)
    }

    enum Radius {
        static let card: CGFloat = 24
        static let cardLarge: CGFloat = 28
        static let button: CGFloat = 16
    }

    enum Motion {
        static let fast: Animation = .easeOut(duration: 0.14)
        static let screen: Animation = .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.28)
        static let reveal: Animation = .easeOut(duration: 0.5)
    }

    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }
}

// MARK: - Buttons

/// Primary CTA: lime fill, dark text, full width, 56pt high. Use one per screen.
struct DSPrimaryButtonStyle: ButtonStyle {
    init() {}

    func makeBody(configuration: Configuration) -> some View {
        DSPrimaryButtonBody(configuration: configuration)
    }
}

private struct DSPrimaryButtonBody: View {
    let configuration: ButtonStyleConfiguration

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
    }

    var body: some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(DS.Color.textOnLime)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(DS.Color.accentLime, in: shape)
            .shadow(color: isEnabled ? DS.Color.accentLime.opacity(0.3) : SwiftUI.Color.clear, radius: 16, y: 6)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .animation(reduceMotion ? nil : DS.Motion.fast, value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Secondary action: transparent, 1pt border, 48pt high.
struct DSGhostButtonStyle: ButtonStyle {
    let dark: Bool

    init(dark: Bool = true) {
        self.dark = dark
    }

    func makeBody(configuration: Configuration) -> some View {
        DSGhostButtonBody(configuration: configuration, dark: dark)
    }
}

private struct DSGhostButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let dark: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var tint: SwiftUI.Color {
        dark ? DS.Color.textPrimaryDark : DS.Color.brandPurple
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
    }

    var body: some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 48)
            .overlay { shape.strokeBorder(tint.opacity(0.4), lineWidth: 1) }
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .animation(reduceMotion ? nil : DS.Motion.fast, value: configuration.isPressed)
            .contentShape(shape)
    }
}

// MARK: - Card

private struct DSSurfaceCardModifier: ViewModifier {
    let dark: Bool
    let padding: CGFloat

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(dark ? DS.Color.surfaceDark : DS.Color.surfaceLight, in: shape)
            .overlay {
                shape.strokeBorder(dark ? DS.Color.borderSubtle : SwiftUI.Color.black.opacity(0.06), lineWidth: 1)
            }
            .shadow(color: SwiftUI.Color.black.opacity(dark ? 0.25 : 0.06), radius: 2, y: 1)
            .shadow(color: SwiftUI.Color.black.opacity(dark ? 0.35 : 0.10), radius: 20, y: 10)
    }
}

extension View {
    /// Card surface: radius 24 continuous, 1pt border, two soft shadows. `dark` selects the dark or light surface.
    func dsCard(dark: Bool, padding: CGFloat = DS.Space.xl) -> some View {
        modifier(DSSurfaceCardModifier(dark: dark, padding: padding))
    }
}

// MARK: - Labels and chips

/// Micro-label: 12pt semibold, uppercase, tracking 0.4.
struct DSMicroLabel: View {
    private let text: String
    private let color: SwiftUI.Color

    init(_ text: String, color: SwiftUI.Color = DS.Color.textSecondaryDark) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.4)
            .foregroundStyle(color)
    }
}

/// Capsule chip with an optional SF Symbol.
struct DSChip: View {
    private let text: String
    private let systemImage: String?
    private let tint: SwiftUI.Color

    init(_ text: String, systemImage: String? = nil, tint: SwiftUI.Color = DS.Color.textSecondaryDark) {
        self.text = text
        self.systemImage = systemImage
        self.tint = tint
    }

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            if let systemImage = systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(tint)
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, 6)
        .background(tint.opacity(0.12), in: Capsule())
        .overlay { Capsule().strokeBorder(tint.opacity(0.3), lineWidth: 1) }
    }
}

/// "Tela protegida" chip, shown on screens whose content is hidden from screenshots and the app switcher.
struct DSProtectedChip: View {
    init() {}

    var body: some View {
        DSChip("Tela protegida", systemImage: "eye.slash")
    }
}

// MARK: - Privacy

/// Covers the app whenever it leaves the active state, so the app switcher snapshot shows no content.
struct PrivacyShield: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .overlay {
                if scenePhase != .active {
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial)
                        DS.Color.bgImmersive.opacity(0.85)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(DS.Color.textPrimaryDark)
                    }
                    .ignoresSafeArea()
                }
            }
    }
}

extension View {
    /// Hides the content while the scene is not active (app switcher, background).
    func privacyShield() -> some View {
        modifier(PrivacyShield())
    }
}
