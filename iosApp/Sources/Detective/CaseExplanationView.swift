import SwiftUI

/// Fechamento do caso: a verdade, as pistas que apontavam para ela e as que o jogador deixou passar.
struct CaseExplanationView: View {
    let answerTitle: String
    /// Símbolo do SF Symbols que representa o lugar (bandeira ou prédio). Nil quando não há. Nunca emoji.
    let answerSymbol: String?
    /// Pistas que o jogador viu. Todas apontavam para a resposta.
    let pointedClues: [String]
    /// Pistas que o jogador não mostrou.
    let missedClues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            CaseTruthCard(title: answerTitle, symbol: answerSymbol)
            CaseClueSection(
                title: "Pistas que apontavam para isso",
                symbol: "checkmark.seal.fill",
                tint: GeoTheme.verdictGreen,
                emptyText: "Nenhuma pista foi revelada.",
                clues: pointedClues
            )
            CaseClueSection(
                title: "O que você deixou passar",
                symbol: "eye.slash.fill",
                tint: GeoTheme.amberInk,
                emptyText: "Você viu todas as pistas. Nada ficou para trás.",
                clues: missedClues
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Ficha da verdade, com o carimbo CORRETO assentado embaixo do nome.
private struct CaseTruthCard: View {
    let title: String
    let symbol: String?

    var body: some View {
        VStack(spacing: 8) {
            Text("A verdade")
                .font(.system(.caption, design: .serif).weight(.black))
                .tracking(2)
                .foregroundStyle(GeoTheme.blueInk)
            if let symbol {
                Image(systemName: symbol)
                    .font(.title2.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(GeoTheme.inkSoft)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.system(.title2, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            GeoVerdictSeal(verdict: .correct)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .geoPaper(padding: 22)
    }
}

/// Lista de pistas de um tipo (apontavam para a verdade, ou foram perdidas), numa folha de papel.
private struct CaseClueSection: View {
    let title: String
    let symbol: String
    let tint: Color
    let emptyText: String
    let clues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .symbolRenderingMode(.hierarchical)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if clues.isEmpty {
                Text(emptyText)
                    .font(.subheadline)
                    .foregroundStyle(GeoTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(clues.enumerated()), id: \.offset) { item in
                    Text(item.element)
                        .font(.system(.subheadline, design: .serif))
                        .foregroundStyle(GeoTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
    }
}
