import SwiftUI

/// Marca de certo ou errado: o símbolo e o disco preenchido dão a forma, a cor só reforça.
/// Glifo escuro sobre disco lime ou coral, para ter contraste nos dois fundos.
struct DSAccessibleMark: View {
    let correct: Bool

    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 28
    @Environment(\.dsHighContrast) private var highContrast

    var body: some View {
        ZStack {
            Circle()
                .fill(correct ? DS.Color.lime(highContrast) : DS.Color.coral(highContrast))
            Image(systemName: correct ? "checkmark" : "xmark")
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(DS.Color.textOnLime)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(correct ? "Correto" : "Errado")
    }
}
