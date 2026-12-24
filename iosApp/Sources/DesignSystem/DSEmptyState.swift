import SwiftUI

/// Estado vazio no padrão 2.0: símbolo em disco roxo, título, mensagem opcional e uma ação secundária (ghost).
/// Cartão claro. Use dentro de telas claras (`DSLightCanvas`).
struct DSEmptyState: View {
    let symbol: String
    let title: String
    let message: String?
    let actionTitle: String?
    let action: (() -> Void)?

    init(
        symbol: String,
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.symbol = symbol
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: DS.Space.m) {
            Image(systemName: symbol)
                .dsSymbolStyle(.title)
                .foregroundStyle(DS.Color.brandPurple)
                .frame(width: 64, height: 64)
                .background(DS.Color.brandPurple.opacity(0.12), in: Circle())
                .accessibilityHidden(true)

            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Palette.lightInk)
                .accessibilityAddTraits(.isHeader)

            if let message {
                Text(message)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(DSGhostButtonStyle(dark: false))
                    .padding(.top, DS.Space.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: false, padding: DS.Space.xl)
    }
}
