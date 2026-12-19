import SwiftUI

/// Fechamento do caso: a verdade, as pistas que apontavam para ela e as que o jogador deixou passar.
struct CaseExplanationView: View {
    let answerTitle: String
    /// Símbolo do lugar (bandeira), se houver.
    let answerBadge: String?
    /// Pistas que o jogador viu. Todas apontavam para a resposta.
    let pointedClues: [String]
    /// Pistas que o jogador não mostrou.
    let missedClues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            CaseTruthCard(title: answerTitle, badge: answerBadge)
            CaseClueSection(
                title: "Pistas que apontavam para isso",
                symbol: "checkmark.seal.fill",
                tint: DesignSystem.Palette.accent,
                emptyText: "Nenhuma pista foi revelada.",
                clues: pointedClues
            )
            CaseClueSection(
                title: "O que você deixou passar",
                symbol: "eye.slash.fill",
                tint: DesignSystem.Palette.amber,
                emptyText: "Você viu todas as pistas. Nada ficou para trás.",
                clues: missedClues
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CaseTruthCard: View {
    let title: String
    let badge: String?

    var body: some View {
        VStack(spacing: 8) {
            Text("A verdade")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            if let badge {
                Text(badge)
                    .font(.largeTitle)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.system(.title, design: .rounded, weight: .black))
                .foregroundStyle(DesignSystem.Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity)
        .dsCard(padding: 20)
    }
}

private struct CaseClueSection: View {
    let title: String
    let symbol: String
    let tint: Color
    let emptyText: String
    let clues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if clues.isEmpty {
                Text(emptyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(clues.enumerated()), id: \.offset) { item in
                    Text(item.element)
                        .font(.body)
                        .foregroundStyle(DesignSystem.Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}
