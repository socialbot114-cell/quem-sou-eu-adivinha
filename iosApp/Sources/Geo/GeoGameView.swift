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
    /// Resultado da última acusação errada, para carimbar "ERRADO" junto da resposta. Nil nas outras situações.
    @State private var verdict: GeoVerdict?
    /// Nome do caso liberado pela última vitória. Nil quando nada novo foi liberado.
    @State private var justUnlocked: String?
    /// Pistas reescritas pela IA, por índice. Vazio quando a IA está desligada.
    @State private var rephrasedClues: [Int: String] = [:]
    /// Muda a cada caso: uma resposta da IA que chega tarde não cai no caso seguinte.
    @State private var roundToken = 0
    @State private var showRules = false
    @State private var successCount = 0
    @State private var missCount = 0
    @State private var accusationCount = 0
    /// Conta cada pista revelada pelo jogador. Dispara a rolagem até a pista nova e a vibração.
    @State private var clueCount = 0
    @State private var showLeaveDialog = false
    /// Pista nova que o jogador ainda não viu na aba Pistas (revelada fora dela). Vira o ponto de novidade da aba.
    @State private var unseenClue = false
    /// Resposta nova que o jogador ainda não viu na aba Perguntas (respondida fora dela).
    @State private var unseenAnswer = false
    /// Último instante em que um toque virou ação. Toques dentro de 0,3 s depois dele são ignorados.
    @State private var lastActionAt = Date.distantPast
    /// Conta cada toque em ação principal ou pergunta. Dispara a vibração leve de toque.
    @State private var tapCount = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Intervalo mínimo entre dois toques que viram ação (anti duplo toque).
    private static let actionDebounce: TimeInterval = 0.3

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

    /// Caso que "Abrir caso" abre: o próximo liberado, nunca abaixo do 1.
    private var openNumber: Int {
        min(max(unlocked, 1), max(cases.count, 1))
    }

    private var isLastCase: Bool {
        caseNumber >= cases.count
    }

    var body: some View {
        NavigationStack {
            GeoBackground {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            content
                        }
                        .id(GeoScrollAnchor.top)
                        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        // Folga extra embaixo: o último bloco rola até acima da barra inferior e nunca fica coberto por ela.
                        .padding(.bottom, 36)
                        .frame(maxWidth: .infinity)
                        .animation(motion, value: phase)
                        .animation(motion, value: stage)
                        .animation(motion, value: feedback)
                        .sensoryFeedback(.success, trigger: successCount)
                        .sensoryFeedback(.error, trigger: missCount)
                        .sensoryFeedback(.impact(weight: .medium), trigger: accusationCount)
                        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
                    }
                    .safeAreaInset(edge: .top, spacing: 0) {
                        progressHeader.animation(motion, value: phase)
                    }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        bottomBar(proxy).animation(motion, value: phase)
                    }
                    .onChange(of: clueCount) { _, _ in
                        scrollToLatestClue(proxy)
                    }
                    .onChange(of: phase) { _, _ in
                        proxy.scrollTo(GeoScrollAnchor.top, anchor: .top)
                    }
                }
            }
            .navigationTitle(GameModeKind.geo.title)
            .navigationBarTitleDisplayMode(.inline)
            .geoNavigationChrome()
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
            .confirmationDialog(
                "Sair do caso?",
                isPresented: $showLeaveDialog,
                titleVisibility: .visible
            ) {
                Button("Sair do caso", role: .destructive) {
                    phase = .list
                }
                Button("Continuar investigando", role: .cancel) {}
            } message: {
                Text("As pistas, perguntas e anotações deste caso serão descartadas. Você pode abrir o caso de novo depois.")
            }
        }
        .tint(GeoTheme.brass)
    }

    /// Troca de fase, de etapa e de estado: 280 ms, no ritmo do app. Com Reduzir Movimento, a troca é imediata.
    private var motion: Animation? {
        reduceMotion ? nil : GeoMotion.transition
    }

    /// Entrada e saída de cada fase: desliza pela direita e aparece. Com Reduzir Movimento, só aparece.
    private var phaseTransition: AnyTransition {
        reduceMotion ? AnyTransition.opacity : AnyTransition.opacity.combined(with: .move(edge: .trailing))
    }

    /// Cabeçalho fixo do caso: pistas e pontos em jogo. Só aparece durante a investigação.
    @ViewBuilder private var progressHeader: some View {
        if phase == .investigating, let current = investigation {
            GeoCaseProgressHeader(
                shown: current.cluesShown,
                total: current.target.clues.count,
                points: current.baseValue
            )
            .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .top).combined(with: .opacity))
        }
    }

    /// Barra inferior fixa: a ação principal da etapa e, na investigação, as abas. Some quando não há nada a mostrar.
    @ViewBuilder private func bottomBar(_ proxy: ScrollViewProxy) -> some View {
        switch phase {
        case .list:
            GeoBottomBar {
                listAction
            }
        case .investigating:
            if let current = investigation {
                GeoBottomBar {
                    investigationActions(current, proxy: proxy)
                }
            }
        case .closed:
            if let current = investigation, current.isSolved {
                GeoBottomBar {
                    closedActions
                }
            }
        }
    }

    /// Lista: um só CTA, "Abrir caso N". Sem casos disponíveis, fica desativado com o motivo embaixo.
    private var listAction: some View {
        GeoCallToAction(
            "Abrir caso \(openNumber)",
            systemImage: "folder.fill",
            isEnabled: !cases.isEmpty,
            reason: "Não há casos disponíveis para este tipo de lugar."
        ) {
            debounced { openCase(openNumber) }
        }
    }

    /// Investigação: o CTA fica acima das abas, que ficam no pé da tela como uma barra de abas.
    /// Em texto grande de acessibilidade, as abas empilham acima do CTA.
    @ViewBuilder private func investigationActions(_ current: GeoInvestigation, proxy: ScrollViewProxy) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            stageTabs(proxy)
            primaryAction(for: current, proxy: proxy)
        } else {
            primaryAction(for: current, proxy: proxy)
            stageTabs(proxy)
        }
    }

    /// O único CTA da investigação. Em Pistas: mostrar a próxima pista, ou acusar quando não há mais pistas.
    /// Perguntas, Caderno e Acusar não têm CTA: as perguntas são linhas tocáveis e a acusação tem o próprio botão.
    @ViewBuilder private func primaryAction(for current: GeoInvestigation, proxy: ScrollViewProxy) -> some View {
        if stage == .clues {
            if current.canRevealClue {
                GeoCallToAction("Mostrar próxima pista · −\(GeoRules.pointsPerExtraClue) pts", systemImage: "plus.circle.fill") {
                    debounced {
                        tapCount += 1
                        revealClue()
                    }
                }
            } else {
                GeoCallToAction("Acusar", systemImage: "checkmark.seal.fill") {
                    debounced {
                        tapCount += 1
                        selectStage(.accuse, proxy)
                    }
                }
            }
        }
    }

    /// Abas da investigação. Trocar de aba leva a rolagem ao início da etapa.
    private func stageTabs(_ proxy: ScrollViewProxy) -> some View {
        GeoStageTabs(
            selection: Binding(
                get: { stage },
                set: { selectStage($0, proxy) }
            ),
            unseenClue: unseenClue,
            unseenAnswer: unseenAnswer
        )
    }

    /// Fechamento: "Próximo caso" (ou "Voltar aos casos" no último caso). Com caso seguinte, "Voltar aos casos" fica secundário.
    @ViewBuilder private var closedActions: some View {
        GeoCallToAction(
            isLastCase ? "Voltar aos casos" : "Próximo caso",
            systemImage: isLastCase ? "folder.fill" : "arrow.right.circle.fill"
        ) {
            debounced {
                if isLastCase {
                    backToList()
                } else {
                    continueAfterCase()
                }
            }
        }
        if !isLastCase {
            Button {
                debounced { backToList() }
            } label: {
                Label("Voltar aos casos", systemImage: "folder.fill")
            }
            .buttonStyle(GeoStampButtonStyle(prominent: false))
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
                onOpen: { number in
                    debounced { openCase(number) }
                }
            )
            .transition(phaseTransition)
        case .investigating:
            VStack(alignment: .leading, spacing: 18) {
                investigationContent
            }
            .transition(phaseTransition)
        case .closed:
            VStack(alignment: .leading, spacing: 18) {
                closedContent
            }
            .transition(phaseTransition)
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
            .geoEntrance(0)
            // Início da etapa: a rolagem de troca de aba vai para cá. As abas ficam na barra inferior.
            VStack(alignment: .leading, spacing: 16) {
                feedbackView
                stageContent(current)
            }
            .id(GeoScrollAnchor.stage)
        }
    }

    /// Conteúdo da etapa atual. O caderno fica sempre montado: as estrelas das pistas são estado da própria view,
    /// e uma view desmontada perderia isso a cada troca de aba. Fora da aba do caderno ele some (altura 0, sem
    /// toque e sem VoiceOver), sem ocupar espaço no layout.
    @ViewBuilder private func stageContent(_ current: GeoInvestigation) -> some View {
        ZStack(alignment: .topLeading) {
            switch stage {
            case .clues:
                GeoCluesStage(investigation: current, rephrased: rephrasedClues)
                    .geoEntrance(2)
                    .transition(.opacity)
            case .questions:
                GeoQuestionsStage(
                    investigation: current,
                    onAsk: { attribute in
                        debounced {
                            tapCount += 1
                            ask(attribute)
                        }
                    }
                )
                .geoEntrance(2)
                .transition(.opacity)
            case .notebook:
                EmptyView()
            case .accuse:
                GeoAccuseStage(
                    investigation: current,
                    searchText: $searchText,
                    selectedID: $selectedSuspectID,
                    // Sem debounce: o painel já zera a certeza antes de chamar, então um toque repetido não acusa duas vezes.
                    onAccuse: { confidence in accuse(confidence) }
                )
                .geoEntrance(2)
                .transition(.opacity)
            }
            GeoNotebookStage(investigation: current)
                .frame(height: stage == .notebook ? nil : 0, alignment: .top)
                .clipped()
                .opacity(stage == .notebook ? 1 : 0)
                .allowsHitTesting(stage == .notebook)
                .accessibilityHidden(stage != .notebook)
        }
    }

    /// Bilhete com a resposta da última pergunta ou acusação. Acusação errada ganha o carimbo "ERRADO".
    @ViewBuilder private var feedbackView: some View {
        if !feedback.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(feedback)
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(GeoTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if verdict == .wrong {
                    GeoVerdictSeal(verdict: .wrong)
                        .id(missCount)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .geoPaper(padding: 16)
            .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: Fechamento

    @ViewBuilder private var closedContent: some View {
        if let current = investigation, current.isSolved {
            if let photo = GeoPhotoStore.entry(for: current.target.id) {
                GeoPhotoSlot(placeID: current.target.id, cluesShown: 5)
                    .geoEntrance(0)
                Text(photo.description)
                    .font(.system(.caption, design: .serif).italic())
                    .foregroundStyle(GeoTheme.onNavySoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .geoEntrance(1)
            }
            CaseExplanationView(
                answerTitle: current.target.name,
                answerSymbol: current.target.kind == .country ? "flag.fill" : "building.2.fill",
                pointedClues: current.revealedClues,
                missedClues: current.hiddenClues
            )
            .geoEntrance(2)
            GeoResultCard(
                stars: GeoRules.stars(misses: current.misses),
                points: current.finalPoints ?? 0,
                rank: CaseProgressStore.rank(in: progressJSON),
                solvedTotal: CaseProgressStore.solvedCount(in: progressJSON),
                nextCaseTitle: justUnlocked,
                queueFinished: isLastCase
            )
            .geoEntrance(3)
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

    /// "Sair" na lista fecha a tela. "Casos" durante a investigação pede confirmação, porque o caso se perde.
    private func leave() {
        switch phase {
        case .list:
            dismiss()
        case .investigating:
            showLeaveDialog = true
        case .closed:
            phase = .list
        }
    }

    /// Volta à lista de casos a partir do fechamento, sem abrir outro.
    private func backToList() {
        phase = .list
    }

    /// Troca de etapa pelo jogador: limpa o ponto de novidade da aba aberta e leva a rolagem ao início da etapa.
    private func selectStage(_ newStage: GeoStage, _ proxy: ScrollViewProxy) {
        guard newStage != stage else { return }
        stage = newStage
        if newStage == .clues { unseenClue = false }
        if newStage == .questions { unseenAnswer = false }
        withAnimation(reduceMotion ? nil : GeoMotion.transition) {
            proxy.scrollTo(GeoScrollAnchor.stage, anchor: .top)
        }
    }

    /// Ignora toques seguidos dentro de 0,3 s, para um duplo toque não revelar duas pistas nem acusar duas vezes.
    private func debounced(_ action: () -> Void) {
        let now = Date()
        guard now.timeIntervalSince(lastActionAt) >= Self.actionDebounce else { return }
        lastActionAt = now
        action()
    }

    /// Rola até a pista recém-revelada, para o jogador ver o que acabou de aparecer.
    private func scrollToLatestClue(_ proxy: ScrollViewProxy) {
        guard revealedCount > 1 else { return }
        withAnimation(reduceMotion ? nil : GeoMotion.transition) {
            proxy.scrollTo(GeoScrollAnchor.clue(revealedCount), anchor: .center)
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
        verdict = nil
        justUnlocked = nil
        rephrasedClues = [:]
        roundToken += 1
        unseenClue = false
        unseenAnswer = false
        phase = .investigating
        rephraseClue(at: 0, of: place)
    }

    private func revealClue() {
        guard var current = investigation else { return }
        guard current.revealClue() else { return }
        investigation = current
        if stage != .clues { unseenClue = true }
        clueCount += 1
        let index = current.cluesShown - 1
        rephraseClue(at: index, of: current.target)
        announce("Pista \(current.cluesShown): \(current.target.clues[index])")
    }

    private func ask(_ attribute: GeoAttribute) {
        guard var current = investigation else { return }
        let outcome = current.ask(attribute)
        investigation = current
        if stage != .questions { unseenAnswer = true }
        verdict = nil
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
        accusationCount += 1
        let outcome = current.accuse(suspect, confidence: confidence)
        investigation = current
        selectedSuspectID = nil
        if outcome.correct {
            finishCase(stars: GeoRules.stars(misses: current.misses))
        } else {
            missCount += 1
            verdict = .wrong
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
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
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
            GeoBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Cada lugar secreto é um caso. Você recebe uma cena e descobre onde está com as pistas, as perguntas e o caderno.")
                            .font(.subheadline)
                            .foregroundStyle(GeoTheme.onNavySoft)
                            .fixedSize(horizontal: false, vertical: true)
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
            .geoNavigationChrome()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .tint(GeoTheme.brass)
    }

    private func ruleCard(_ icon: String, _ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(GeoTheme.blueInk)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(.subheadline, design: .serif).weight(.bold))
                    .foregroundStyle(GeoTheme.ink)
                    .accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(GeoTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .geoPaper()
    }
}

// MARK: - Tema

/// Cores e tipografia do Onde Estou?: um mapa noturno em azul-marinho, papel de dossiê e carimbos.
/// As cores são fixas e não mudam com o modo claro ou escuro: o fundo é sempre marinho e o papel é sempre claro,
/// então o texto de cada superfície tem o contraste certo nos dois modos.
enum GeoTheme {
    // Mapa
    static let navyTop = Color(red: 0.04, green: 0.09, blue: 0.18)
    static let navyBottom = Color(red: 0.08, green: 0.18, blue: 0.33)
    static let mapLine = Color.white.opacity(0.06)
    static let routeLine = Color(red: 0.85, green: 0.67, blue: 0.33).opacity(0.28)
    static let brass = Color(red: 0.87, green: 0.70, blue: 0.38)
    static let onNavy = Color.white
    /// Texto secundário sobre o mapa: 84% de opacidade, acima do mínimo de 75% para contraste AA.
    static let onNavySoft = Color.white.opacity(0.84)

    // Papel
    static let paper = Color(red: 0.97, green: 0.93, blue: 0.84)
    static let paperDeep = Color(red: 0.93, green: 0.86, blue: 0.72)
    static let paperEdge = Color(red: 0.72, green: 0.61, blue: 0.43)
    static let paperRule = Color(red: 0.42, green: 0.56, blue: 0.72).opacity(0.35)
    static let paperMargin = Color(red: 0.74, green: 0.22, blue: 0.20).opacity(0.55)
    /// Tinta principal sobre o papel: mais escura que #3A2A1A.
    static let ink = Color(red: 0.12, green: 0.085, blue: 0.055)
    /// Tinta secundária sobre o papel: exatamente #3A2A1A, o limite escuro para texto de apoio.
    static let inkSoft = Color(red: 0.227, green: 0.165, blue: 0.102)

    // Carimbos e acentos sobre o papel (contraste de pelo menos 4,5:1)
    static let stamp = Color(red: 0.70, green: 0.13, blue: 0.12)
    static let verdictGreen = Color(red: 0.11, green: 0.40, blue: 0.23)
    static let amberInk = Color(red: 0.52, green: 0.33, blue: 0.02)
    static let blueInk = Color(red: 0.10, green: 0.27, blue: 0.48)

    static let cornerRadius: CGFloat = 18
    /// Títulos em serifa, como num dossiê datilografado. Acompanha o Dynamic Type.
    static let headingFont = Font.system(.title2, design: .serif).weight(.bold)
}

/// Movimento do Onde Estou?, nas regras do 2.0: transições de até 280 ms, microinterações de 120 a 180 ms,
/// toque com escala 0,98. Com Reduzir Movimento, quem chama deve passar nil.
enum GeoMotion {
    /// Troca de tela, etapa e bloco: curva de saída rápida, 280 ms.
    static let transition = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.28)
    /// Estado de toque e pequenas trocas de cor: 150 ms.
    static let micro = Animation.easeOut(duration: 0.15)
    /// Carimbo que cai na folha: 180 ms.
    static let stamp = Animation.easeOut(duration: 0.18)
    /// Escala do toque em botões e cartões.
    static let pressScale: CGFloat = 0.98
}

/// Barra inferior translúcida do Onde Estou?: fixa embaixo, com filete dourado no topo. O conteúdo rola por trás dela.
/// O fundo avança até a borda do aparelho; o conteúdo fica acima da área segura (indicador de início).
struct GeoBottomBar<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content
        }
        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(GeoTheme.brass.opacity(0.35))
                .frame(height: 0.5)
        }
        .environment(\.colorScheme, .dark)
    }
}

/// Ação principal da barra inferior: dourada, uma por tela. Quando não está disponível, fica desativada e mostra o motivo embaixo.
struct GeoCallToAction: View {
    let title: String
    let systemImage: String
    let isEnabled: Bool
    let reason: String?
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String,
        isEnabled: Bool = true,
        reason: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isEnabled = isEnabled
        self.reason = reason
        self.action = action
    }

    var body: some View {
        VStack(spacing: 6) {
            Button(action: action) {
                // Quebra a linha em texto grande, em vez de cortar o nome da ação.
                Label(title, systemImage: systemImage)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(GeoStampButtonStyle())
            .disabled(!isEnabled)

            if !isEnabled, let reason = reason {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(GeoTheme.onNavySoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Fundo de mapa: gradiente marinho com uma grade de latitude e longitude e uma rota tracejada.
struct GeoBackground<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [GeoTheme.navyTop, GeoTheme.navyBottom], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            GeoMapLines()
                .ignoresSafeArea()
                .accessibilityHidden(true)
            content
        }
        .environment(\.colorScheme, .dark)
    }
}

/// Grade e rota desenhadas à mão, bem leves, só para dar a sensação de mapa.
struct GeoMapLines: View {
    var body: some View {
        Canvas { context, size in
            var grid = Path()
            let step: CGFloat = 56
            var x: CGFloat = 0
            while x <= size.width {
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height {
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y))
                y += step
            }
            context.stroke(grid, with: .color(GeoTheme.mapLine), lineWidth: 1)

            var route = Path()
            route.move(to: CGPoint(x: size.width * 0.08, y: size.height * 0.18))
            route.addQuadCurve(
                to: CGPoint(x: size.width * 0.92, y: size.height * 0.46),
                control: CGPoint(x: size.width * 0.45, y: size.height * 0.02)
            )
            route.addQuadCurve(
                to: CGPoint(x: size.width * 0.30, y: size.height * 0.86),
                control: CGPoint(x: size.width * 1.02, y: size.height * 0.80)
            )
            context.stroke(
                route,
                with: .color(GeoTheme.routeLine),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 7])
            )
        }
    }
}

/// Folha de papel de dossiê: creme, com borda dupla e sombra. O texto dentro fica sempre escuro.
struct GeoPaperModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, .light)
            .foregroundStyle(GeoTheme.ink)
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: GeoTheme.cornerRadius, style: .continuous)
                        .fill(GeoTheme.paper)
                    RoundedRectangle(cornerRadius: GeoTheme.cornerRadius - 6, style: .continuous)
                        .strokeBorder(GeoTheme.paperEdge.opacity(0.45), lineWidth: 1)
                        .padding(6)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: GeoTheme.cornerRadius, style: .continuous)
                    .stroke(GeoTheme.paperEdge.opacity(0.7), lineWidth: 0.8)
            }
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
    }
}

/// Painel escuro e translúcido sobre o mapa, com filete dourado. Para informação que não é do dossiê.
struct GeoMapPanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: GeoTheme.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: GeoTheme.cornerRadius, style: .continuous)
                    .stroke(GeoTheme.brass.opacity(0.5), lineWidth: 1)
            }
    }
}

/// Barra de navegação com a cor do mapa e texto claro, nas telas do Onde Estou?.
struct GeoNavigationChromeModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .toolbarBackground(GeoTheme.navyTop, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

/// Carimbo de texto, levemente inclinado, com borda dupla. Decorativo: quem lê é o texto ao lado.
struct GeoStamp: View {
    let text: String
    /// Vermelho de carimbo só para acusação ou erro. Outros carimbos usam tinta azul ou marrom.
    var tint: Color = GeoTheme.inkSoft
    var rotation: Double = -7

    var body: some View {
        Text(text)
            .font(.system(.caption, design: .serif).weight(.black))
            .tracking(2)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(tint, lineWidth: 2.5)
            }
            .opacity(0.88)
            .rotationEffect(.degrees(rotation))
            .accessibilityHidden(true)
    }
}

/// Resultado da acusação, mostrado como carimbo.
enum GeoVerdict: Equatable {
    case correct
    case wrong

    var title: String {
        switch self {
        case .correct: return "CORRETO"
        case .wrong: return "ERRADO"
        }
    }

    var tint: Color {
        switch self {
        case .correct: return GeoTheme.verdictGreen
        case .wrong: return GeoTheme.stamp
        }
    }
}

/// Selo de CORRETO ou ERRADO. Cai com escala e rotação; com Reduzir Movimento aparece já assentado.
struct GeoVerdictSeal: View {
    let verdict: GeoVerdict

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stamped = false

    private var isStamped: Bool {
        stamped || reduceMotion
    }

    var body: some View {
        Text(verdict.title)
            .tracking(3)
            .font(.system(.title2, design: .serif).weight(.black))
            .foregroundStyle(verdict.tint)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(verdict.tint, lineWidth: 3)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(verdict.tint, lineWidth: 1)
                    .padding(4)
            }
            .rotationEffect(.degrees(isStamped ? -9 : -26))
            .scaleEffect(isStamped ? 1 : 1.7)
            .opacity(isStamped ? 0.92 : 0)
            .onAppear {
                guard !stamped else { return }
                if reduceMotion {
                    stamped = true
                } else {
                    withAnimation(GeoMotion.stamp) {
                        stamped = true
                    }
                }
            }
            // O carimbo fala: VoiceOver anuncia se a acusação foi certa ou errada, não só o texto CORRETO ou ERRADO.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(verdict == .correct ? "Acusação correta" : "Acusação errada")
    }
}

/// Título de detetive em medalhão de papel dourado.
struct GeoRankBadge: View {
    let rank: DetectiveRank

    var body: some View {
        Label(rank.title, systemImage: "rosette")
            .symbolRenderingMode(.hierarchical)
            .font(.system(.subheadline, design: .serif).weight(.bold))
            .foregroundStyle(GeoTheme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(GeoTheme.brass, in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rank.title)
    }
}

/// Botão de ação do Onde Estou?. Principal: dourado com texto escuro (neutro, nunca vermelho de carimbo).
/// Secundário: contorno dourado. O vermelho fica reservado para acusação e erro.
struct GeoStampButtonStyle: ButtonStyle {
    var prominent: Bool

    /// Init explícito, para ser acessível de outros arquivos mesmo com propriedades privadas (`prominent: false` é o secundário).
    init(prominent: Bool = true) {
        self.prominent = prominent
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return configuration.label
            .symbolRenderingMode(.hierarchical)
            .font(.system(.subheadline, design: .serif).weight(.bold))
            .foregroundStyle(prominent ? GeoTheme.ink : GeoTheme.brass)
            .frame(maxWidth: .infinity, minHeight: DesignSystem.Metric.controlHeight)
            .padding(.horizontal, 18)
            .background(prominent ? GeoTheme.brass : Color.clear, in: shape)
            .overlay {
                shape.stroke(GeoTheme.brass.opacity(prominent ? 0 : 0.7), lineWidth: 1.5)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.55)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Linha de opção sobre o papel: tira de papel mais escura, com borda fina.
struct GeoPaperRowStyle: ButtonStyle {
    /// Caso bloqueado: papel mais claro e contorno tracejado, como uma pasta ainda fechada. O texto não fica apagado.
    let locked: Bool

    /// Init explícito (não o memberwise), para ser acessível de outros arquivos mesmo com propriedades privadas.
    init(locked: Bool = false) {
        self.locked = locked
    }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let dash: [CGFloat] = locked ? [5, 4] : []
        return configuration.label
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(locked ? GeoTheme.paper : GeoTheme.paperDeep, in: shape)
            .overlay {
                shape.stroke(GeoTheme.paperEdge.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: dash))
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Opção de certeza na acusação: cartão tingido pela cor do nível (vermelho = arriscado, âmbar = palpite).
struct GeoChoiceButtonStyle: ButtonStyle {
    let tint: Color

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return configuration.label
            .background(tint.opacity(isEnabled ? 0.10 : 0.05), in: shape)
            .overlay {
                shape.stroke(tint.opacity(isEnabled ? 0.75 : 0.35), lineWidth: 1.5)
            }
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Ícone e texto de uma pergunta sobre o papel. O ícone tem tinta azul, a cor de informação; o texto segue a pergunta.
struct GeoPaperLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            configuration.icon
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(GeoTheme.blueInk)
                .accessibilityHidden(true)
            configuration.title
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Ids de rolagem do caso: o topo da tela e cada pista revelada, para a rolagem automática.
enum GeoScrollAnchor {
    static let top = "geo-case-top"
    /// Início da etapa atual (bilhete e conteúdo). A rolagem de troca de aba vai até aqui.
    static let stage = "geo-case-stage"

    static func clue(_ number: Int) -> String {
        "geo-case-clue-\(number)"
    }
}

/// Cabeçalho fixo durante a investigação: quantas pistas foram vistas e quantos pontos o caso vale até agora.
/// Fica em texto simples (não agrupado), para o texto continuar legível e acessível.
struct GeoCaseProgressHeader: View {
    let shown: Int
    let total: Int
    let points: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Pistas \(shown) de \(total) · \(points) pontos")
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(GeoTheme.brass)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: Double(shown), total: Double(max(total, 1)))
                .tint(GeoTheme.brass)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(GeoTheme.navyTop)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(GeoTheme.brass.opacity(0.35))
                .frame(height: 1)
        }
    }
}

/// Seletor de opções do Onde Estou?. Em tamanho normal é segmentado, com a opção escolhida em vermelho de carimbo.
/// Em Dynamic Type de acessibilidade vira menu, porque os nomes das etapas não cabem nos segmentos sem cortar.
struct GeoAdaptivePicker<Option: Hashable>: View {
    let title: String
    @Binding var selection: Option
    let options: [Option]
    let label: (Option) -> String

    init(
        title: String,
        selection: Binding<Option>,
        options: [Option],
        label: @escaping (Option) -> String
    ) {
        self.title = title
        self._selection = selection
        self.options = options
        self.label = label
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                Picker(title, selection: $selection) {
                    optionRows
                }
                .pickerStyle(.menu)
            } else {
                Picker(title, selection: $selection) {
                    optionRows
                }
                .pickerStyle(.segmented)
            }
        }
        .tint(GeoTheme.blueInk)
        .padding(4)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(GeoTheme.brass.opacity(0.45), lineWidth: 1)
        }
    }

    private var optionRows: some View {
        ForEach(options, id: \.self) { option in
            Text(label(option)).tag(option)
        }
    }
}

/// Botão secundário (ghost) sobre o papel: texto escuro e contorno de tinta. Ação neutra, então nada de vermelho.
struct GeoPaperOutlineButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return configuration.label
            .symbolRenderingMode(.hierarchical)
            .font(.system(.subheadline, design: .serif).weight(.bold))
            .foregroundStyle(GeoTheme.ink)
            .frame(maxWidth: .infinity, minHeight: DesignSystem.Metric.controlHeight)
            .padding(.horizontal, 18)
            .background(GeoTheme.paper, in: shape)
            .overlay {
                shape.stroke(GeoTheme.ink.opacity(0.55), lineWidth: 1.5)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.55)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Entrada escalonada: cada bloco sobe e aparece um pouco depois do anterior. Sem Reduzir Movimento, o bloco já aparece.
struct GeoEntranceModifier: ViewModifier {
    let order: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 16)
            .onAppear {
                guard !shown, !reduceMotion else { return }
                withAnimation(GeoMotion.transition.delay(Double(min(order, 4)) * 0.04)) {
                    shown = true
                }
            }
    }
}

extension View {
    /// Folha de papel de dossiê, com texto escuro e sombra.
    func geoPaper(padding: CGFloat = 18) -> some View {
        modifier(GeoPaperModifier(padding: padding))
    }

    /// Painel translúcido sobre o mapa, para informação do menu e do progresso.
    func geoMapPanel() -> some View {
        modifier(GeoMapPanelModifier())
    }

    /// Barra de navegação no tom do mapa, com texto claro.
    func geoNavigationChrome() -> some View {
        modifier(GeoNavigationChromeModifier())
    }

    /// Entrada escalonada do bloco na posição `order` (0 é o primeiro).
    func geoEntrance(_ order: Int = 0) -> some View {
        modifier(GeoEntranceModifier(order: order))
    }
}
