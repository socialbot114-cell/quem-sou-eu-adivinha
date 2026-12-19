import SwiftUI
import UIKit

enum DesignSystem {
    enum Palette {
        static let violet = Color(red: 0.39, green: 0.12, blue: 0.94)
        /// Violet for text and icons: the brand violet on light backgrounds, a lighter tint on dark ones
        /// (the brand violet reaches only about 2.6:1 on the dark canvas).
        static let accent = Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.72, green: 0.55, blue: 1.00, alpha: 1)
                : UIColor(red: 0.39, green: 0.12, blue: 0.94, alpha: 1)
        })
        /// Streak and points colours for text on the grouped canvas, at least 4.5:1 in both appearances.
        static let amber = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.62, blue: 0.04, alpha: 1)
            : UIColor(red: 0.62, green: 0.31, blue: 0.00, alpha: 1) })
        static let azure = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: 0.40, green: 0.69, blue: 1.00, alpha: 1)
            : UIColor(red: 0.00, green: 0.38, blue: 0.82, alpha: 1) })
        static let violetLight = Color(red: 0.64, green: 0.37, blue: 1.00)
        static let lime = Color(red: 0.68, green: 0.96, blue: 0.16)
        static let gold = Color(red: 1.00, green: 0.72, blue: 0.08)
        static let coral = Color(red: 1.00, green: 0.25, blue: 0.43)
        static let ink = Color(uiColor: .label)
        /// Text and icons placed on a lime or gold fill. They stay dark in both appearances.
        static let onBright = Color(red: 0.09, green: 0.07, blue: 0.16)
        static let canvas = Color(uiColor: .systemGroupedBackground)
        static let surface = Color(uiColor: .secondarySystemBackground)
        static let hairline = Color.primary.opacity(0.10)
        /// Texto escuro fixo para cartões e fundos claros do design 2.0 (não muda com o modo escuro do sistema).
        static let lightInk = Color(red: 0.08, green: 0.06, blue: 0.15)
        /// Texto secundário fixo sobre cartão branco e canvasLight (cerca de 6:1).
        static let lightInkMuted = Color(red: 0.36, green: 0.33, blue: 0.44)
    }

    enum Gradient {
        static let primary = LinearGradient(
            colors: [Color(red: 0.49, green: 0.23, blue: 0.93), Palette.violet],  // white text reaches 5.6:1 on the start colour
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let celebration = LinearGradient(
            colors: [Palette.gold, Palette.lime],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let background = LinearGradient(
            colors: [Palette.canvas, Palette.violet.opacity(0.09)],
            startPoint: .top,
            endPoint: .bottomTrailing
        )
    }

    enum Metric {
        static let spacingXS: CGFloat = 6
        static let spacingS: CGFloat = 10
        static let spacingM: CGFloat = 16
        static let spacingL: CGFloat = 24
        static let spacingXL: CGFloat = 32
        static let cornerRadius: CGFloat = 22
        static let controlHeight: CGFloat = 52
        static let contentMaxWidth: CGFloat = 720
    }

    enum Asset: String {
        case mascotPrincess = "mascot_princess"
        case feedbackSuccess = "feedback_success"
        case feedbackError = "feedback_error"
        case hintIdea = "hint_idea"
        case achievementTrophy = "achievement_trophy"
        case streakFlame = "streak_flame"
    }
}

/// Legacy card. Same 2.0 geometry (radius 24, 1pt low-opacity border, two soft shadows); colours stay adaptive
/// for the screens that still rely on them. New code uses `.dsCard(dark:padding:)` from DSTokens.swift.
struct DSCardModifier: ViewModifier {
    var padding: CGFloat = DesignSystem.Metric.spacingM

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
        return content
            .padding(padding)
            .background(DesignSystem.Palette.surface, in: shape)
            .overlay { shape.strokeBorder(DesignSystem.Palette.hairline, lineWidth: 1) }
            .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
            .shadow(color: .black.opacity(0.10), radius: 20, y: 10)
    }
}

/// The question and result cards are white on the violet game screen in both appearances,
/// so their content is drawn with the light palette; otherwise `.label` turns white on white in dark mode.
struct DSGameCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
        return content
            .environment(\.colorScheme, .light)
            .padding(24)
            .background(DS.Color.surfaceLight, in: shape)
            .overlay { shape.strokeBorder(Color.black.opacity(0.06), lineWidth: 1) }
            .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
            .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
    }
}

extension View {
    func dsCard(padding: CGFloat = DesignSystem.Metric.spacingM) -> some View {
        modifier(DSCardModifier(padding: padding))
    }

    func dsGameCard() -> some View {
        modifier(DSGameCardModifier())
    }

    /// SF Symbol of the 2.0 design: semibold weight and hierarchical rendering.
    func dsSymbolStyle(_ font: Font = .headline) -> some View {
        self
            .font(font.weight(.semibold))
            .symbolRenderingMode(.hierarchical)
    }
}

/// Answer tiles and cards press in to 0.98 unless Reduce Motion is on.
struct AnswerButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : DS.Motion.fast, value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: DesignSystem.Metric.controlHeight)
            .padding(.horizontal, DesignSystem.Metric.spacingL)
            .foregroundStyle(.white)
            .background(DesignSystem.Gradient.primary, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.86 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: DesignSystem.Metric.controlHeight)
            .padding(.horizontal, DesignSystem.Metric.spacingL)
            .foregroundStyle(DesignSystem.Palette.accent)
            .background(DesignSystem.Palette.surface, in: Capsule())
            .overlay { Capsule().stroke(DesignSystem.Palette.accent.opacity(0.55), lineWidth: 1.5) }
            .opacity(isEnabled ? (configuration.isPressed ? 0.76 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

struct DSStatChip: View {
    let asset: DesignSystem.Asset
    let value: String
    let label: String

    @ScaledMetric(relativeTo: .body) private var iconSize = 34.0

    var body: some View {
        HStack(spacing: DesignSystem.Metric.spacingS) {
            Image(asset.rawValue)
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, DesignSystem.Metric.spacingM)
        .padding(.vertical, DesignSystem.Metric.spacingS)
        .background(DS.Color.surfaceLight, in: Capsule())
        .overlay { Capsule().strokeBorder(Color.black.opacity(0.06), lineWidth: 1) }
        .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct DSDecorativeBackground<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            DesignSystem.Gradient.background
                .ignoresSafeArea()

            GeometryReader { proxy in
                Circle()
                    .fill(DesignSystem.Palette.lime.opacity(0.18))
                    .frame(width: proxy.size.width * 0.75)
                    .blur(radius: 48)
                    .offset(x: proxy.size.width * 0.48, y: -proxy.size.height * 0.08)

                Circle()
                    .fill(DesignSystem.Palette.violet.opacity(0.13))
                    .frame(width: proxy.size.width * 0.9)
                    .blur(radius: 64)
                    .offset(x: -proxy.size.width * 0.35, y: proxy.size.height * 0.68)
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)

            content
        }
    }
}

/// Fundo claro lilás do design 2.0 (DS.Color.canvasLight) para Início, Jogar, Coleção e Perfil.
/// Os textos dessas telas usam Palette.lightInk / lightInkMuted, então o modo escuro do sistema não os afeta.
struct DSLightCanvas<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            DS.Color.canvasLight
                .ignoresSafeArea()

            content
        }
    }
}

struct DSMascotView: View {
    var size: CGFloat = 220
    var accessibilityLabel = "Princesa investigadora, mascote do jogo"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isFloating = false

    var body: some View {
        Image(DesignSystem.Asset.mascotPrincess.rawValue)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .offset(y: isFloating && !reduceMotion ? -6 : 0)
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 2.2).repeatForever(autoreverses: true),
                value: isFloating
            )
            .accessibilityLabel(accessibilityLabel)
            .onAppear { isFloating = !reduceMotion }
            .onChange(of: reduceMotion) { _, newValue in
                isFloating = !newValue
            }
    }
}
