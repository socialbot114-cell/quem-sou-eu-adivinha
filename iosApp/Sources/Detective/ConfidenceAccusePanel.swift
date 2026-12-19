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

/// Painel de acusação: mostra quem foi escolhido e oferece cada nível de certeza como um cartão colorido.
/// Vermelho é o palpite arriscado ("Tenho certeza"); âmbar é o palpite comum ("Acho que é").
struct ConfidenceAccusePanel: View {
    /// Suspeito escolhido na grade. Sem escolha, as duas opções ficam desativadas.
    let suspectName: String?
    /// Linha de pontos, por exemplo "Se acertar: 150 com certeza, 100 com palpite."
    var scoreLine: String?
    let onAccuse: (AccusationConfidence) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Acusar")
                .font(.system(.title2, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(selectionText)
                .font(.subheadline)
                .foregroundStyle(GeoTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            if let scoreLine {
                Text(scoreLine)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(GeoTheme.amberInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 12) {
                ConfidenceButton(confidence: .certain, isEnabled: suspectName != nil) {
                    onAccuse(.certain)
                }
                ConfidenceButton(confidence: .guess, isEnabled: suspectName != nil) {
                    onAccuse(.guess)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
    }

    private var selectionText: String {
        guard let suspectName else { return "Escolha um suspeito na grade." }
        return "Você acusa: \(suspectName)."
    }
}

private struct ConfidenceButton: View {
    let confidence: AccusationConfidence
    let isEnabled: Bool
    let action: () -> Void

    /// Cor do nível: "Tenho certeza" é vermelho (arrisca mais), "Acho que é" é âmbar (mais calmo).
    private var tint: Color {
        confidence == .certain ? GeoTheme.stamp : GeoTheme.amberInk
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
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
        .buttonStyle(GeoChoiceButtonStyle(tint: tint))
        .disabled(!isEnabled)
        .accessibilityLabel(confidence.title)
        .accessibilityHint(confidence.summary)
    }
}
