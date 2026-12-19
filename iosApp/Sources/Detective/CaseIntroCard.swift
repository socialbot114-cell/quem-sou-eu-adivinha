import SwiftUI

/// Abertura do caso: número, título neutro (sem revelar a resposta), cena curta e a pergunta do modo.
struct CaseIntroCard: View {
    let caseNumber: Int
    /// Título neutro, como "Países · Fácil". Não pode citar o lugar secreto.
    let caseTitle: String
    let scene: String
    /// Pergunta do modo, como "Qual é o país ou cidade?".
    let question: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Caso \(caseNumber)")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text(caseTitle)
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(scene)
                .font(.body)
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Label(question, systemImage: "questionmark.bubble.fill")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.accent)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
        .accessibilityElement(children: .contain)
    }
}
