import SwiftUI

/// Barra inferior fixa dos sub-jogos. Segue o estilo de `GeoBottomBar`: material translúcido e filete de 0,5 pt.
/// Um CTA principal por tela (`DSPrimaryButtonStyle`); ações secundárias com `DSGhostButtonStyle`.
struct SubGameBottomBar<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            content
        }
        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DS.Space.l)
        .padding(.top, DS.Space.m)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(DS.Color.textPrimaryDark.opacity(0.12))
                .frame(height: 0.5)
        }
        .environment(\.colorScheme, .dark)
    }
}
