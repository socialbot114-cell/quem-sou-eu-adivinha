import SwiftUI

/// Com que certeza o jogador acusa. "Tenho certeza" rende mais se acertar e custa o dobro se errar.
enum AccusationConfidence: String, CaseIterable, Identifiable {
    case certain
    case guess

    var id: String { rawValue }

    var title: String {
        switch self {
        case .certain: return "Tenho certeza"
        case .guess: return "Acho que é"
        }
    }

    var symbol: String {
        switch self {
        case .certain: return "checkmark.seal.fill"
        case .guess: return "questionmark.circle.fill"
        }
    }

    var summary: String {
        switch self {
        case .certain:
            return "Se acertar, soma \(DetectiveScoring.certainBonusPercent)% do valor do caso. Se errar, perde o dobro."
        case .guess:
            return "Se acertar, vale o valor normal. Se errar, perde a penalidade normal."
        }
    }
}

/// Pontuação das acusações. Funções puras, sem tela, para poderem ser testadas.
enum DetectiveScoring {
    /// Bônus de "Tenho certeza" sobre o valor do caso, em porcentagem.
    static let certainBonusPercent = 50
    /// Multiplicador da penalidade de erro em "Tenho certeza".
    static let certainPenaltyMultiplier = 2

    /// Variação de pontos de uma acusação. Acerto com certeza soma o bônus; erro subtrai a penalidade.
    static func accusationDelta(confidence: AccusationConfidence, correct: Bool, caseValue: Int, missPenalty: Int) -> Int {
        switch (confidence, correct) {
        case (.certain, true): return caseValue * certainBonusPercent / 100
        case (.guess, true): return 0
        case (.certain, false): return -missPenalty * certainPenaltyMultiplier
        case (.guess, false): return -missPenalty
        }
    }
}

/// Painel de acusação em três passos, na mesma folha, logo abaixo da grade de lugares:
/// (1) o lugar, escolhido tocando numa ficha (tocar só seleciona, não acusa);
/// (2) a certeza, que aparece só depois do lugar;
/// (3) o botão "Confirmar acusação", que aparece só depois da certeza e só então chama `onAccuse`.
/// Vermelho é o palpite arriscado ("Tenho certeza"); âmbar é o palpite comum ("Acho que é").
struct ConfidenceAccusePanel: View {
    /// Lugar escolhido na grade (passo 1). Sem escolha, os passos 2 e 3 ficam escondidos.
    let suspectName: String?
    /// Linha de pontos, por exemplo "Se acertar: 150 com certeza, 100 com palpite."
    var scoreLine: String?
    /// Chamado só na confirmação (passo 3), com a certeza escolhida.
    let onAccuse: (AccusationConfidence) -> Void

    /// Certeza escolhida no passo 2. Some quando o lugar muda ou depois da confirmação.
    @State private var confidence: AccusationConfidence?
    /// Conta as confirmações, para o retorno tátil.
    @State private var confirmations = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(suspectName: String?, scoreLine: String? = nil, onAccuse: @escaping (AccusationConfidence) -> Void) {
        self.suspectName = suspectName
        self.scoreLine = scoreLine
        self.onAccuse = onAccuse
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Acusar")
                .font(.system(.title2, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .accessibilityAddTraits(.isHeader)

            AccuseStepRow(number: 1, isDone: suspectName != nil, text: placeText)

            if let suspectName {
                VStack(alignment: .leading, spacing: 12) {
                    AccuseStepRow(number: 2, isDone: confidence != nil, text: "Qual é a sua certeza?")
                    if let scoreLine {
                        Text(scoreLine)
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(GeoTheme.amberInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(AccusationConfidence.allCases) { level in
                        ConfidenceButton(confidence: level, isChosen: confidence == level) {
                            confidence = level
                        }
                    }
                }
                .transition(.opacity)

                if confidence != nil {
                    VStack(alignment: .leading, spacing: 12) {
                        AccuseStepRow(number: 3, isDone: false, text: "Você acusa \(suspectName). Confira e confirme.")
                        Button {
                            confirmAccusation()
                        } label: {
                            Label("Confirmar acusação", systemImage: "checkmark.seal.fill")
                        }
                        .buttonStyle(DetectiveConfirmButtonStyle())
                    }
                    .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
        .animation(reduceMotion ? nil : GeoMotion.micro, value: confidence)
        .animation(reduceMotion ? nil : GeoMotion.micro, value: suspectName)
        .onChange(of: suspectName) { _, _ in
            confidence = nil
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: confirmations)
    }

    private var placeText: String {
        guard let suspectName else { return "Escolha um lugar na grade acima." }
        return "Lugar escolhido: \(suspectName)."
    }

    private func confirmAccusation() {
        guard let chosen = confidence else { return }
        confirmations += 1
        // Zera antes de avisar a tela: um toque não dispara a mesma acusação duas vezes.
        confidence = nil
        onAccuse(chosen)
    }
}

/// Cabeçalho de um passo: número, ou visto quando o passo está feito. VoiceOver lê o passo inteiro de uma vez.
private struct AccuseStepRow: View {
    let number: Int
    let isDone: Bool
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "\(number).circle.fill")
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isDone ? GeoTheme.verdictGreen : GeoTheme.blueInk)
                .accessibilityHidden(true)
            Text(text)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Passo \(number) de 3\(isDone ? ", feito" : ""). \(text)")
    }
}

/// Cartão de certeza. Escolhido ganha fundo mais forte, contorno grosso e um visto; não dispara a acusação.
private struct ConfidenceButton: View {
    let confidence: AccusationConfidence
    let isChosen: Bool
    let action: () -> Void

    /// Cor do nível: "Tenho certeza" é vermelho (arrisca mais), "Acho que é" é âmbar (mais calmo).
    private var tint: Color {
        confidence == .certain ? GeoTheme.stamp : GeoTheme.amberInk
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: confidence.symbol)
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(confidence.title)
                        .font(.system(.subheadline, design: .serif).weight(.bold))
                        .foregroundStyle(GeoTheme.ink)
                    Text(confidence.summary)
                        .font(.caption)
                        .foregroundStyle(GeoTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if isChosen {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(tint.opacity(isChosen ? 0.14 : 0.08), in: shape)
            .overlay {
                shape.stroke(tint.opacity(isChosen ? 1 : 0.6), lineWidth: isChosen ? 2.5 : 1.5)
            }
            .contentShape(shape)
        }
        .buttonStyle(DetectiveChoicePressStyle())
        .accessibilityLabel(confidence.title)
        .accessibilityValue(isChosen ? "Selecionado" : "")
        .accessibilityHint(confidence.summary)
    }
}

/// Toque nos cartões de certeza: leve queda de opacidade e escala 0,98, sem Reduzir Movimento.
private struct DetectiveChoicePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
    }
}

/// Botão de confirmação da acusação: carimbo vermelho com texto de papel (contraste de 5,7:1). Altura de 50 pt.
private struct DetectiveConfirmButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return configuration.label
            .symbolRenderingMode(.hierarchical)
            .font(.system(.subheadline, design: .serif).weight(.bold))
            .foregroundStyle(GeoTheme.paper)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 18)
            .background(GeoTheme.stamp, in: shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(shape)
    }
}
