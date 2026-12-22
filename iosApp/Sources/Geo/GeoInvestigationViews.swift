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

/// Abas da investigação, na barra inferior. É um controle segmentado de verdade, com um ponto de novidade por aba.
/// Em texto grande de acessibilidade vira menu, porque os nomes das etapas não cabem nos segmentos.
struct GeoStageTabs: View {
    @Binding var selection: GeoStage
    let unseenClue: Bool
    let unseenAnswer: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(selection: Binding<GeoStage>, unseenClue: Bool, unseenAnswer: Bool) {
        self._selection = selection
        self.unseenClue = unseenClue
        self.unseenAnswer = unseenAnswer
    }

    var body: some View {
        tabs
            .tint(GeoTheme.blueInk)
            .padding(4)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(GeoTheme.brass.opacity(0.45), lineWidth: 1)
            }
    }

    @ViewBuilder private var tabs: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Etapa do caso", selection: $selection) {
                stageRows
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel("Etapa do caso")
            .accessibilityValue(noveltyText)
        } else {
            Picker("Etapa do caso", selection: $selection) {
                stageRows
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Etapa do caso")
            .accessibilityValue(noveltyText)
            .overlay {
                novelties
            }
        }
    }

    private var stageRows: some View {
        ForEach(GeoStage.allCases, id: \.self) { stage in
            Text(stage.title).tag(stage)
        }
    }

    /// Pontos de novidade: um sobre Pistas e outro sobre Perguntas, quando há algo que o jogador ainda não viu.
    private var novelties: some View {
        GeometryReader { proxy in
            let segment = proxy.size.width / CGFloat(GeoStage.allCases.count)
            ZStack(alignment: .topLeading) {
                if unseenClue {
                    noveltyDot(index: stageIndex(.clues), segment: segment)
                }
                if unseenAnswer {
                    noveltyDot(index: stageIndex(.questions), segment: segment)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stageIndex(_ stage: GeoStage) -> Int {
        GeoStage.allCases.firstIndex(of: stage) ?? 0
    }

    /// Ponto no canto de cima e à direita do segmento, longe do rótulo.
    private func noveltyDot(index: Int, segment: CGFloat) -> some View {
        Circle()
            .fill(GeoTheme.brass)
            .overlay {
                Circle().stroke(GeoTheme.navyTop, lineWidth: 1.5)
            }
            .frame(width: 8, height: 8)
            .offset(x: segment * CGFloat(index + 1) - 14, y: 4)
    }

    /// Texto para VoiceOver: o ponto não é lido sozinho, então a novidade vai no valor do controle.
    private var noveltyText: String {
        var parts: [String] = []
        if unseenClue { parts.append("pista nova") }
        if unseenAnswer { parts.append("resposta nova") }
        return parts.isEmpty ? "" : "Novidade: \(parts.joined(separator: ", "))"
    }
}

// MARK: - Foto

/// Foto do lugar como polaroid: borrada e desbotada até as pistas revelarem o suficiente, depois nítida.
struct GeoPhotoSlot: View {
    /// Id do lugar (ex.: "country-Brasil"). A foto e o crédito vêm do `GeoPhotoStore`.
    let placeID: String
    let cluesShown: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Pistas necessárias para a foto ficar nítida.
    private static let sharpClues = 5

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
        CGFloat(max(0, 6 * (sharpClues - cluesShown)))
    }

    /// Cor volta aos poucos, como uma revelação fotográfica.
    private var saturation: Double {
        min(1, 0.35 + 0.16 * Double(cluesShown))
    }

    private var caption: String {
        cluesShown >= Self.sharpClues ? "Foto nítida" : "Revelando… pista \(cluesShown) de \(Self.sharpClues)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            polaroid
            if let creditLine {
                Text(creditLine)
                    .font(.caption)
                    .foregroundStyle(GeoTheme.onNavySoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// Diz se a foto ainda está embaçada, para quem usa VoiceOver. Sem foto, avisa que ela não existe.
    private var accessibilityText: String {
        guard let creditLine else { return "Foto do lugar ainda não disponível." }
        if cluesShown >= Self.sharpClues {
            return "Foto do lugar, nítida. \(creditLine)"
        }
        return "Foto do lugar, ainda embaçada. Fica mais nítida a cada pista. \(creditLine)"
    }

    private var polaroid: some View {
        VStack(spacing: 10) {
            // A área tem tamanho fixo e a imagem fica em overlay: assim a foto natural não estica o layout.
            Color.clear
                .frame(maxWidth: .infinity, minHeight: 200)
                .background(Color(red: 0.90, green: 0.88, blue: 0.84))
                .overlay {
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                            .blur(radius: Self.blurRadius(cluesShown: cluesShown))
                            .saturation(saturation)
                            // A revelação é animada na própria imagem: o desfoque e a cor voltam juntos, em ~1 s.
                            .animation(reduceMotion ? nil : .easeInOut(duration: 1.1), value: cluesShown)
                    } else {
                        placeholder
                    }
                }
                .clipped()

            if photo != nil {
                Text(caption)
                    .font(.system(.caption, design: .serif).italic())
                    .monospacedDigit()
                    .foregroundStyle(GeoTheme.ink)
                    .frame(maxWidth: .infinity)
            }
        }
        .environment(\.colorScheme, .light)
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(Color(red: 0.99, green: 0.99, blue: 0.98), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 12, y: 8)
        .rotationEffect(.degrees(-1.5))
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private var placeholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo.fill")
                .font(.largeTitle)
                .foregroundStyle(Color(red: 0.45, green: 0.42, blue: 0.38))
            Text("Foto do lugar em breve")
                .font(.system(.caption, design: .serif).italic())
                .foregroundStyle(GeoTheme.inkSoft)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .background(Color(red: 0.90, green: 0.88, blue: 0.84))
    }
}

// MARK: - Pistas

/// Etapa de pistas: foto e cartões das pistas reveladas. O botão "Mostrar próxima pista" fica na barra inferior.
struct GeoCluesStage: View {
    let investigation: GeoInvestigation
    let rephrased: [Int: String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GeoPhotoSlot(placeID: investigation.target.id, cluesShown: investigation.cluesShown)
            GeoClueCards(investigation: investigation, rephrased: rephrased)
        }
    }
}

/// Pistas reveladas, como anotações numeradas. A nova pista desliza para dentro.
private struct GeoClueCards: View {
    let investigation: GeoInvestigation
    let rephrased: [Int: String]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(investigation.revealedClues.enumerated()), id: \.offset) { item in
                DetectiveClueCard(
                    number: item.offset + 1,
                    kind: GeoInvestigation.clueKind(index: item.offset, text: item.element),
                    text: rephrased[item.offset] ?? item.element
                )
                .id(GeoScrollAnchor.clue(item.offset + 1))
                .transition(appearance)
            }
        }
        .animation(reduceMotion ? nil : GeoMotion.transition, value: investigation.cluesShown)
    }

    /// Entrada de cada pista: desliza de baixo, ou só aparece quando Reduzir Movimento está ligado.
    private var appearance: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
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
                .foregroundStyle(GeoTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            if questions.isEmpty {
                Text("Não há mais perguntas que separem os suspeitos restantes. Mostre outra pista ou acuse.")
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(GeoTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(questions, id: \.self) { attribute in
                    Button {
                        onAsk(attribute)
                    } label: {
                        Label(attribute.question, systemImage: "questionmark.bubble")
                            .labelStyle(GeoPaperLabelStyle())
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(GeoPaperRowStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
    }
}

// MARK: - Caderno

/// Etapa do caderno: anotações automáticas e a grade de suspeitos, com os descartados riscados.
struct GeoNotebookStage: View {
    let investigation: GeoInvestigation

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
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
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .accessibilityAddTraits(.isHeader)
            Text("\(investigation.remainingSuspects.count) de \(investigation.suspects.count) ainda estão de pé.")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(GeoTheme.inkSoft)
            DetectiveSuspectGrid(suspects: investigation.suspectTiles(investigation.suspects))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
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
        VStack(alignment: .leading, spacing: 16) {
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
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if places.isEmpty {
                Text("Nenhum suspeito encontrado.")
                    .font(.subheadline)
                    .foregroundStyle(GeoTheme.inkSoft)
            } else {
                DetectiveSuspectGrid(
                    suspects: investigation.suspectTiles(places),
                    selectedID: selectedID,
                    onSelect: onSelect
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
    }
}

private struct GeoSearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(GeoTheme.inkSoft)
                .accessibilityHidden(true)
            TextField("Buscar suspeito", text: $text)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(GeoTheme.ink)
                .tint(GeoTheme.blueInk)
                .accessibilityLabel("Buscar suspeito")
        }
        .padding(12)
        .background(GeoTheme.paper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .environment(\.colorScheme, .light)
    }
}
