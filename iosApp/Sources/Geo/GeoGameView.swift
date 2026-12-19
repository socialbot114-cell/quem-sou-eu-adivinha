import SwiftUI
import UIKit

/// Onde Estou?: cada lugar é um caso de detetive. Examine as pistas, faça perguntas, confira o caderno e acuse com confiança.
struct GeoGameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(CaseProgressStore.storageKey) private var progressJSON = ""

    private enum Phase: Equatable {
        case list, investigating, closed
    }

    @State private var phase = Phase.list
    @State private var kind = GeoKind.country
    @State private var caseNumber = 1
    @State private var investigation: GeoInvestigation?
    @State private var stage = GeoStage.clues
    @State private var selectedSuspectID: String?
    @State private var searchText = ""
    @State private var feedback = ""
    /// Nome do caso liberado pela última vitória. Nil quando nada novo foi liberado.
    @State private var justUnlocked: String?
    /// Pistas reescritas pela IA, por índice. Vazio quando a IA está desligada.
    @State private var rephrasedClues: [Int: String] = [:]
    /// Muda a cada caso: uma resposta da IA que chega tarde não cai no caso seguinte.
    @State private var roundToken = 0
    @State private var showRules = false
    @State private var successCount = 0
    @State private var missCount = 0

    private var cases: [GeoPlace] {
        GeoCatalog.cases(kind: kind)
    }

    /// Chave do modo no progresso: cada tipo de lugar tem sua fila.
    private var modeKey: String {
        "onde-estou.\(kind.rawValue)"
    }

    private var unlocked: Int {
        min(CaseProgressStore.unlockedCount(in: progressJSON, mode: modeKey), max(cases.count, 1))
    }

    private var revealedCount: Int {
        investigation?.cluesShown ?? 0
    }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        content
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: phase)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: stage)
                    .sensoryFeedback(.success, trigger: successCount)
                    .sensoryFeedback(.error, trigger: missCount)
                    .sensoryFeedback(.selection, trigger: revealedCount)
                }
            }
            .navigationTitle(GameModeKind.geo.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(phase == .list ? "Sair" : "Casos") {
                        leave()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showRules = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Como jogar")
                }
            }
            .sheet(isPresented: $showRules) {
                GeoRulesSheet()
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .list:
            GeoCaseListView(
                kind: $kind,
                cases: cases,
                unlocked: unlocked,
                starsByCase: starsByCase,
                solvedHere: CaseProgressStore.solvedCount(in: progressJSON, mode: modeKey),
                rank: CaseProgressStore.rank(in: progressJSON),
                solvedTotal: CaseProgressStore.solvedCount(in: progressJSON),
                onOpen: openCase
            )
        case .investigating:
            investigationContent
        case .closed:
            closedContent
        }
    }

    private var starsByCase: [Int] {
        cases.indices.map { CaseProgressStore.stars(in: progressJSON, mode: modeKey, caseNumber: $0 + 1) }
    }

    // MARK: Caso aberto

    @ViewBuilder private var investigationContent: some View {
        if let current = investigation {
            CaseIntroCard(
                caseNumber: caseNumber,
                caseTitle: caseTitle(for: current.target),
                scene: GeoInvestigation.scene(for: current.target),
                question: GameModeKind.geo.subtitle
            )
            Picker("Etapa do caso", selection: $stage) {
                ForEach(GeoStage.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            feedbackView
            stageContent(current)
        }
    }

    @ViewBuilder private func stageContent(_ current: GeoInvestigation) -> some View {
        switch stage {
        case .clues:
            GeoCluesStage(investigation: current, rephrased: rephrasedClues, onReveal: revealClue)
        case .questions:
            GeoQuestionsStage(investigation: current, onAsk: ask)
        case .notebook:
            GeoNotebookStage(investigation: current)
        case .accuse:
            GeoAccuseStage(
                investigation: current,
                searchText: $searchText,
                selectedID: $selectedSuspectID,
                onAccuse: accuse
            )
        }
    }

    @ViewBuilder private var feedbackView: some View {
        if !feedback.isEmpty {
            Text(feedback)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    // MARK: Fechamento

    @ViewBuilder private var closedContent: some View {
        if let current = investigation, current.isSolved {
            if let photo = GeoPhotoStore.entry(for: current.target.id) {
                GeoPhotoSlot(placeID: current.target.id, cluesShown: 5)
                Text(photo.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            CaseExplanationView(
                answerTitle: current.target.name,
                answerBadge: current.target.flag.isEmpty ? nil : current.target.flag,
                pointedClues: current.revealedClues,
                missedClues: current.hiddenClues
            )
            DetectiveRewardView(
                stars: GeoRules.stars(misses: current.misses),
                points: current.finalPoints ?? 0,
                rank: CaseProgressStore.rank(in: progressJSON),
                solvedTotal: CaseProgressStore.solvedCount(in: progressJSON),
                nextCaseTitle: justUnlocked,
                queueFinished: caseNumber >= cases.count,
                continueTitle: caseNumber >= cases.count ? "Voltar aos casos" : "Próximo caso",
                onContinue: continueAfterCase
            )
        }
    }

    // MARK: Ações

    private func caseTitle(for place: GeoPlace) -> String {
        "\(kind.title) · \(GeoRules.tierTitle(level: place.level))"
    }

    private func caseLabel(number: Int) -> String {
        let place = cases[number - 1]
        return "Caso \(number) · \(GeoRules.tierTitle(level: place.level))"
    }

    private func leave() {
        if phase == .list {
            dismiss()
        } else {
            phase = .list
        }
    }

    private func openCase(_ number: Int) {
        let list = cases
        guard list.indices.contains(number - 1) else { return }
        let place = list[number - 1]
        caseNumber = number
        investigation = GeoInvestigation(
            target: place,
            suspects: GeoRules.suspects(for: place, pool: GeoCatalog.places(kind: kind))
        )
        stage = .clues
        selectedSuspectID = nil
        searchText = ""
        feedback = ""
        justUnlocked = nil
        rephrasedClues = [:]
        roundToken += 1
        phase = .investigating
        rephraseClue(at: 0, of: place)
    }

    private func revealClue() {
        guard var current = investigation else { return }
        guard current.revealClue() else { return }
        investigation = current
        let index = current.cluesShown - 1
        rephraseClue(at: index, of: current.target)
        announce("Pista \(current.cluesShown): \(current.target.clues[index])")
    }

    private func ask(_ attribute: GeoAttribute) {
        guard var current = investigation else { return }
        let outcome = current.ask(attribute)
        investigation = current
        feedback = feedbackText(for: outcome)
        announce(feedback)
    }

    private func feedbackText(for outcome: GeoQuestionOutcome) -> String {
        let answer = "«\(outcome.attribute.question)» \(outcome.answer.word)."
        let cost = "Custou \(GeoRules.pointsPerQuestion) pontos."
        guard !outcome.eliminated.isEmpty else {
            return "\(answer) Nenhum suspeito foi descartado. \(cost)"
        }
        let names = outcome.eliminated.map { $0.name }.joined(separator: ", ")
        return "\(answer) Descartados: \(names). \(cost)"
    }

    private func accuse(_ confidence: AccusationConfidence) {
        guard var current = investigation,
              let suspectID = selectedSuspectID,
              let suspect = current.suspects.first(where: { $0.id == suspectID }),
              !current.isEliminated(suspect) else { return }
        let outcome = current.accuse(suspect, confidence: confidence)
        investigation = current
        selectedSuspectID = nil
        if outcome.correct {
            finishCase(stars: GeoRules.stars(misses: current.misses))
        } else {
            missCount += 1
            feedback = wrongAccusationText(outcome)
            announce(feedback)
        }
    }

    private func wrongAccusationText(_ outcome: GeoAccusationOutcome) -> String {
        let penalty = -outcome.delta
        let certainty = outcome.confidence == .certain ? " Você tinha certeza, então a penalidade foi dobrada." : ""
        return "Não é \(outcome.suspect.name). Você perdeu \(penalty) pontos e \(outcome.suspect.name) foi descartado.\(certainty)"
    }

    /// Grava a vitória, libera o próximo caso e mostra o fechamento.
    private func finishCase(stars: Int) {
        let before = CaseProgressStore.unlockedCount(in: progressJSON, mode: modeKey)
        progressJSON = CaseProgressStore.recordWin(
            in: progressJSON,
            mode: modeKey,
            caseNumber: caseNumber,
            stars: stars,
            totalCases: cases.count
        )
        let after = CaseProgressStore.unlockedCount(in: progressJSON, mode: modeKey)
        let next = caseNumber + 1
        justUnlocked = (after > before && cases.indices.contains(next - 1)) ? caseLabel(number: next) : nil
        successCount += 1
        phase = .closed
        announce("Acusação certeira. Caso resolvido com \(stars) de 3 estrelas.")
    }

    private func continueAfterCase() {
        let next = caseNumber + 1
        if cases.indices.contains(next - 1) {
            openCase(next)
        } else {
            phase = .list
        }
    }

    /// Pede à IA uma versão mais animada da pista revelada. A original já aparece; a troca só acontece se a IA
    /// responder algo que não cite o lugar. A pista final ("Começa com a letra") nunca é reescrita.
    private func rephraseClue(at index: Int, of place: GeoPlace) {
        guard GameAI.shared.isAvailable, place.clues.indices.contains(index) else { return }
        let original = place.clues[index]
        guard !original.hasPrefix("Começa com a letra") else { return }
        let terms = forbiddenTerms(for: place)
        let token = roundToken
        Task { @MainActor in
            guard let rewritten = await GameAI.shared.rephrase(original, style: "narrador de quiz animado", forbidden: terms) else {
                return
            }
            let text = rewritten.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, !mentionsAny(text, of: terms) else { return }
            guard token == roundToken, investigation?.target.id == place.id else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                rephrasedClues[index] = text
            }
        }
    }

    /// Nome do lugar, apelidos e as palavras do nome com mais de 3 letras. Nada disso pode aparecer na pista reescrita.
    private func forbiddenTerms(for place: GeoPlace) -> [String] {
        let longWords = place.name.split(separator: " ").map { String($0) }.filter { $0.count > 3 }
        var terms: [String] = []
        for term in [place.name] + place.aliases + longWords where !terms.contains(term) {
            terms.append(term)
        }
        return terms
    }

    /// Confere, sem diferença de maiúsculas e acentos, se o texto cita algum termo (palavra inteira ou nome composto).
    private func mentionsAny(_ text: String, of terms: [String]) -> Bool {
        let folded = GeoCatalog.searchKey(text)
        let words = Set(folded.split { !$0.isLetter }.map { String($0) })
        return terms.contains { term in
            let key = GeoCatalog.searchKey(term)
            return key.contains(" ") ? folded.contains(key) : words.contains(key)
        }
    }

    /// Anúncio para VoiceOver quando algo muda no caso.
    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

// MARK: - Como jogar

private struct GeoRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Cada lugar secreto é um caso. Você recebe uma cena e descobre onde está com as pistas, as perguntas e o caderno.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                        ruleCard("magnifyingglass", "Pistas", [
                            "A primeira pista é um cartão-postal. Cada pista nova custa \(GeoRules.pointsPerExtraClue) pontos.",
                            "A foto do lugar fica mais nítida a cada pista."
                        ])
                        ruleCard("questionmark.bubble.fill", "Perguntas", [
                            "Pergunte se o lugar tem uma característica, como região ou idioma. A resposta vem das pistas.",
                            "Cada pergunta custa \(GeoRules.pointsPerQuestion) pontos e descarta os suspeitos que não combinam com a resposta."
                        ])
                        ruleCard("book.closed.fill", "Caderno", [
                            "O caderno anota pistas, contradições e suspeitos descartados, com o passo de cada anotação.",
                            "Os suspeitos descartados aparecem riscados na grade."
                        ])
                        ruleCard("checkmark.seal.fill", "Acusação", [
                            "Escolha um suspeito e diga se tem certeza. «Tenho certeza» soma \(DetectiveScoring.certainBonusPercent)% se acertar e perde o dobro se errar.",
                            "«Acho que é» vale o normal. Um erro custa \(GeoRules.pointsPerMiss) pontos e descarta o suspeito."
                        ])
                        ruleCard("star.fill", "Pontuação e estrelas", [
                            "Um caso começa com \(GeoRules.basePoints) pontos. Cada pista extra e cada pergunta tiram pontos. O mínimo é \(GeoRules.minimumPoints).",
                            "3 estrelas sem erro de acusação, 2 com um erro, 1 com dois ou mais. Cada caso resolvido libera o próximo."
                        ])
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Como jogar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
    }

    private func ruleCard(_ icon: String, _ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(DesignSystem.Palette.accent)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .dsCard()
    }
}
