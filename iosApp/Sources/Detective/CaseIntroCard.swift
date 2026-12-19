import SwiftUI

/// Abertura do caso, como a capa de um dossiê: número, carimbo CONFIDENCIAL, título neutro (sem revelar a resposta),
/// cena curta e a pergunta do modo.
struct CaseIntroCard: View {
    let caseNumber: Int
    /// Título neutro, como "Países · Fácil". Não pode citar o lugar secreto.
    let caseTitle: String
    let scene: String
    /// Pergunta do modo, como "Qual é o país ou cidade?".
    let question: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text("Caso \(caseNumber)")
                    .font(.system(.caption, design: .monospaced).weight(.bold))
                    .monospacedDigit()
                    .tracking(1.5)
                    .foregroundStyle(GeoTheme.inkSoft)
                Spacer(minLength: 8)
                GeoStamp(text: "CONFIDENCIAL", tint: GeoTheme.inkSoft, rotation: -6)
            }
            Text(caseTitle)
                .font(GeoTheme.headingFont)
                .foregroundStyle(GeoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(scene)
                .font(.system(.subheadline, design: .serif))
                .foregroundStyle(GeoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            GeoDashedRule()
            Label(question, systemImage: "questionmark.bubble.fill")
                .symbolRenderingMode(.hierarchical)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.blueInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .geoPaper(padding: 20)
        .accessibilityElement(children: .contain)
    }
}

/// Linha tracejada, como o picote de um bilhete.
struct GeoDashedRule: View {
    var body: some View {
        GeometryReader { proxy in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: proxy.size.width, y: 0.5))
            }
            .stroke(GeoTheme.paperEdge, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
        .frame(height: 1)
        .accessibilityHidden(true)
    }
}
