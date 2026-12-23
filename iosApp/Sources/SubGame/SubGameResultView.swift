import SwiftUI

/// Tela de fim de rodada ou de partida dos sub-jogos, sobre o fundo escuro do DS.
/// `headline` diz o que aconteceu; `detail` traz a resposta e o que fazer em seguida.
/// Um CTA lime ("Próxima") e um ghost ("Voltar"). Com Reduzir movimento, aparece sem animação.
struct SubGameResultView: View {
    private let title: String
    private let score: Int
    private let maxScore: Int
    private let headline: String
    private let detail: String
    private let onNext: () -> Void
    private let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    init(
        title: String,
        score: Int,
        maxScore: Int,
        headline: String,
        detail: String,
        onNext: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.title = title
        self.score = score
        self.maxScore = maxScore
        self.headline = headline
        self.detail = detail
        self.onNext = onNext
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            DS.Color.bgImmersive.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.xl) {
                    scoreHeader

                    VStack(alignment: .leading, spacing: DS.Space.m) {
                        Text(headline)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(DS.Color.textPrimaryDark)
                        Text(detail)
                            .font(.body)
                            .foregroundStyle(DS.Color.textSecondaryDark)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .dsCard(dark: true)
                    .accessibilityElement(children: .combine)
                }
                .frame(maxWidth: DesignSystem.Metric.contentMaxWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(DS.Space.xl)
                .opacity(revealed ? 1 : 0)
                .offset(y: revealed || reduceMotion ? 0 : 12)
                .animation(reduceMotion ? nil : DS.Motion.reveal, value: revealed)
            }
            .safeAreaInset(edge: .bottom) {
                SubGameBottomBar {
                    Button(action: onNext) {
                        Text("Próxima")
                    }
                    .buttonStyle(DSPrimaryButtonStyle())
                    .accessibilityIdentifier("subgame.result.next")

                    Button(action: onClose) {
                        Text("Voltar")
                    }
                    .buttonStyle(DSGhostButtonStyle(dark: true))
                    .accessibilityIdentifier("subgame.result.close")
                }
            }
        }
        .onAppear {
            revealed = true
        }
    }

    private var scoreHeader: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel(title)
            Text("\(score)")
                .font(.largeTitle.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(DS.Color.textPrimaryDark)
            Text("de \(maxScore) pontos")
                .font(.subheadline)
                .foregroundStyle(DS.Color.textSecondaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
