import SwiftUI
import UIKit

/// As etapas do caso na tela, entre a abertura e o fechamento.
enum GeoStage: String, CaseIterable, Identifiable {
    case clues
    case questions
    case notebook
    case accuse

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clues: return "Pistas"
        case .questions: return "Perguntas"
        case .notebook: return "Caderno"
        case .accuse: return "Acusar"
        }
    }
}

// MARK: - Foto

/// Foto do lugar, borrada até as pistas revelarem o suficiente. Com a foto, mostra a linha de crédito embaixo.
struct GeoPhotoSlot: View {
    /// Id do lugar (ex.: "country-Brasil"). A foto e o crédito vêm do `GeoPhotoStore`.
    let placeID: String
    let cluesShown: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var photo: UIImage? {
        GeoPhotoStore.image(for: placeID)
    }

    /// Autor, licença e origem da foto. Não traz o título nem a descrição, porque o nome do lugar pode aparecer neles.
    private var creditLine: String? {
        guard photo != nil, let entry = GeoPhotoStore.entry(for: placeID) else { return nil }
        return "Foto: \(entry.authorForCase) · \(entry.license) · Wikimedia Commons"
    }

    /// Raio do desfoque: 24 com uma pista, 18 com duas, e 0 a partir de cinco.
    static func blurRadius(cluesShown: Int) -> CGFloat {
        CGFloat(max(0, 6 * (5 - cluesShown)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .clipped()
                        .blur(radius: Self.blurRadius(cluesShown: cluesShown))
                } else {
                    placeholder
                }
            }
            .frame(maxWidth: .infinity, minHeight: 160)
            .background(DesignSystem.Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: cluesShown)

            if let creditLine {
                Text(creditLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let creditLine else { return "Foto do lugar ainda não disponível." }
        return "Foto do lugar. Fica mais nítida a cada pista. \(creditLine)"
    }

    private var placeholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo.fill")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Foto do lugar em breve")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 160)
    }
}

// MARK: - Pistas

/// Etapa de pistas: foto, cartões das pistas reveladas e o botão para mostrar a próxima.
struct GeoCluesStage: View {
    let investigation: GeoInvestigation
    let rephrased: [Int: String]
    let onReveal: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GeoPhotoSlot(placeID: investigation.target.id, cluesShown: investigation.cluesShown)
            Text("Pistas \(investigation.cluesShown) de \(investigation.target.clues.count)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(DesignSystem.Palette.accent)
            GeoClueCards(investigation: investigation, rephrased: rephrased)
            Button(action: onReveal) {
                Label("Mostrar próxima pista", systemImage: "plus.circle.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(!investigation.canRevealClue)
            .accessibilityHint("Custa \(GeoRules.pointsPerExtraClue) pontos.")
        }
    }
}

private struct GeoClueCards: View {
    let investigation: GeoInvestigation
    let rephrased: [Int: String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(investigation.revealedClues.enumerated()), id: \.offset) { item in
                DetectiveClueCard(
                    number: item.offset + 1,
                    kind: GeoInvestigation.clueKind(index: item.offset, text: item.element),
                    text: rephrased[item.offset] ?? item.element
                )
            }
        }
    }
}

// MARK: - Perguntas

/// Etapa de perguntas: só aparecem perguntas que separam os suspeitos que ainda estão de pé.
struct GeoQuestionsStage: View {
    let investigation: GeoInvestigation
    let onAsk: (GeoAttribute) -> Void

    private var questions: [GeoAttribute] {
        investigation.availableQuestions()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Faça uma pergunta de sim ou não. Cada uma custa \(GeoRules.pointsPerQuestion) pontos e descarta os suspeitos que não combinam com a resposta.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if questions.isEmpty {
                Text("Não há mais perguntas que separem os suspeitos restantes. Mostre outra pista ou acuse.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignSystem.Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(questions, id: \.self) { attribute in
                    Button {
                        onAsk(attribute)
                    } label: {
                        Label(attribute.question, systemImage: "questionmark.bubble")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

// MARK: - Caderno

/// Etapa do caderno: anotações automáticas e a grade de suspeitos, com os descartados riscados.
struct GeoNotebookStage: View {
    let investigation: GeoInvestigation

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            DetectiveNotebookView(entries: investigation.notebook.entries)
            GeoSuspectsCard(investigation: investigation)
        }
    }
}

private struct GeoSuspectsCard: View {
    let investigation: GeoInvestigation

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suspeitos")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text("\(investigation.remainingSuspects.count) de \(investigation.suspects.count) ainda estão de pé.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            DetectiveSuspectGrid(suspects: investigation.suspectTiles(investigation.suspects))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

// MARK: - Acusação

/// Etapa de acusação: escolha um suspeito na grade e diga com que certeza acusa.
struct GeoAccuseStage: View {
    let investigation: GeoInvestigation
    @Binding var searchText: String
    @Binding var selectedID: String?
    let onAccuse: (AccusationConfidence) -> Void

    private var visibleSuspects: [GeoPlace] {
        GeoInvestigation.matching(investigation.suspects, query: searchText)
    }

    private var selectedName: String? {
        investigation.suspects.first(where: { $0.id == selectedID })?.name
    }

    private var scoreLine: String {
        "Se acertar: \(investigation.projectedPoints(.certain)) pontos com certeza, \(investigation.projectedPoints(.guess)) com palpite."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if investigation.suspects.count > 6 {
                GeoSearchField(text: $searchText)
            }
            GeoSuspectPicker(
                investigation: investigation,
                places: visibleSuspects,
                selectedID: selectedID,
                onSelect: { suspect in selectedID = suspect.id }
            )
            ConfidenceAccusePanel(suspectName: selectedName, scoreLine: scoreLine, onAccuse: onAccuse)
        }
    }
}

private struct GeoSuspectPicker: View {
    let investigation: GeoInvestigation
    let places: [GeoPlace]
    let selectedID: String?
    let onSelect: (DetectiveSuspect) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(investigation.target.kind.question)
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if places.isEmpty {
                Text("Nenhum suspeito encontrado.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                DetectiveSuspectGrid(
                    suspects: investigation.suspectTiles(places),
                    selectedID: selectedID,
                    onSelect: onSelect
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

private struct GeoSearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Buscar suspeito", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("Buscar suspeito")
        }
        .padding(12)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
