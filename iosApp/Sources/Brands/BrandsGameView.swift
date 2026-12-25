import SwiftUI
import UIKit

/// Qual é a marca?: 10 rodadas, ou a marca do dia. Só texto: as pistas são frases, sem logo nem cor.
/// Cada rodada mostra 4 opções (a marca certa e 3 do mesmo setor). Pistas extras e a letra custam pontos.
/// `daily: true`: uma marca por dia de Brasília, igual para todos com o mesmo banco; uma partida por dia por aparelho.
/// Regras, distratores e pontuação ficam em BrandsEngine (e SubGameScoring); esta view só mostra o estado.
@MainActor
struct BrandsGameView: View {
    let daily: Bool
    let onClose: () -> Void

    init(daily: Bool = false, onClose: @escaping () -> Void) {
        self.daily = daily
        self.onClose = onClose
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase: Equatable {
        case loading, failed, alreadyPlayed, playing, revealed, finished
    }

    /// Como a rodada terminou. Só existe com a rodada revelada.
    private enum Outcome: Equatable {
        case correct, lostOnThirdError, skipped
    }

    /// Aparência de uma opção, conforme o estado da rodada.
    private enum OptionLook: Equatable {
        case idle, eliminated, correct, wrong, dimmed
    }

    @State private var phase = Phase.loading
    @State private var rounds: [BrandsRound] = []
    @State private var index = 0
    @State private var wrongGuesses = 0
    /// Opções erradas nesta rodada. Ficam desabilitadas e, ao revelar, marcadas com xmark.
    @State private var wrongPicks = Set<String>()
    /// Pistas pagas reveladas nesta rodada, de 0 a 3 (pistas 2, 3 e 4).
    @State private var paidClues = 0
    /// Primeira letra revelada nesta rodada.
    @State private var letterUsed = false
    @State private var outcome: Outcome?
    @State private var roundPoints = 0
    @State private var totalScore = 0
    @State private var correctCount = 0
    /// Rodadas já resolvidas, na ordem. Base do resumo da partida, inclusive quando o jogador sai no meio.
    @State private var roundResults: [BrandsRoundResult] = []
    /// A partida já foi gravada (no fim ou ao sair). Impede gravar duas vezes.
    @State private var matchRecorded = false
    /// Frase do narrador da rodada. Começa com o texto canônico e troca pela IA só se ela chegar a tempo.
    @State private var narratorLine = ""
    /// Muda a cada rodada: uma frase do narrador que chega tarde não cai na rodada seguinte.
    @State private var roundToken = 0
    /// Altura medida da barra inferior fixa: o fim da rolagem fica acima dela.
    @State private var bottomBarHeight: CGFloat = 0

    private var currentRound: BrandsRound? {
        rounds.indices.contains(index) ? rounds[index] : nil
    }

    private var isLastRound: Bool {
        index + 1 >= rounds.count
    }

    private var nextTitle: String {
        isLastRound ? "Ver resultado" : "Próxima rodada"
    }

    private var headerText: String {
        if daily {
            return "MARCA DO DIA · \(totalScore) PTS"
        }
        return "RODADA \(index + 1) DE \(rounds.count) · \(totalScore) PTS"
    }

    private var maxScore: Int {
        rounds.count * BrandsEngine.maxRoundScore
    }

    private var currentPenalty: Int {
        BrandsEngine.penalty(wrongGuesses: wrongGuesses, paidClues: paidClues, letterUsed: letterUsed)
    }

    private var resultHeadline: String {
        if daily {
            return correctCount > 0 ? "Você reconheceu a marca de hoje." : "Não foi desta vez."
        }
        return "Você reconheceu \(correctCount) de \(rounds.count) marcas."
    }

    /// Próxima pista paga: texto do botão e rótulo de VoiceOver. Nil quando já foram as três.
    private var nextClue: (title: String, spoken: String)? {
        guard paidClues < BrandsEngine.maxPaidClues else {
            return nil
        }
        let position = paidClues + 2
        let cost = BrandsEngine.paidClueCost
        return (
            title: "Próxima pista · −\(cost) pts",
            spoken: "Próxima pista, pista \(position) de \(BrandsCatalog.clueCount), custa \(cost) pontos"
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DS.Color.bgImmersive.ignoresSafeArea()
                content
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                header
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomBar.background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: BrandsBottomBarHeightKey.self, value: proxy.size.height)
                    }
                )
            }
            .onPreferenceChange(BrandsBottomBarHeightKey.self) { bottomBarHeight = $0 }
            .navigationTitle(daily ? "Marca do dia" : "Qual é a marca?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.Color.bgImmersive, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") {
                        leaveMatch()
                    }
                    .accessibilityIdentifier("brands-leave")
                }
            }
        }
        .privacyShield()
        .onAppear {
            guard phase == .loading else {
                return
            }
            if daily && BrandsDailyStore.hasPlayed() {
                phase = .alreadyPlayed
            } else {
                startMatch()
            }
        }
    }

    // MARK: - Estrutura

    @ViewBuilder private var content: some View {
        switch phase {
        case .loading:
            ProgressView()
                .tint(DS.Color.textPrimaryDark)
        case .failed:
            failedCard
        case .alreadyPlayed:
            alreadyPlayedCard
        case .playing, .revealed:
            if let round = currentRound {
                roundScroll(round)
            }
        case .finished:
            SubGameResultView(
                title: daily ? "Marca do dia" : "Qual é a marca?",
                score: totalScore,
                maxScore: maxScore,
                headline: resultHeadline,
                detail: daily ? "Uma marca por dia. Volte amanhã para a próxima." : "\(totalScore) de \(maxScore) pontos.",
                onNext: {
                    if daily {
                        onClose()
                    } else {
                        startMatch()
                    }
                },
                onClose: onClose,
                showsScore: true
            )
        }
    }

    /// Cabeçalho fixo da partida: rodada e pontos, com dígitos de largura fixa.
    @ViewBuilder private var header: some View {
        if phase == .playing || phase == .revealed {
            HStack {
                Text(headerText)
                    .font(.caption.weight(.semibold))
                    .tracking(0.4)
                    .monospacedDigit()
                    .foregroundStyle(DS.Color.textSecondaryDark)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, DS.Space.l)
            .padding(.vertical, DS.Space.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.Color.bgImmersive.opacity(0.92))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("brands-score")
        }
    }

    /// Barra inferior fixa: "Não sei" durante a rodada; o CTA da próxima rodada depois da resposta.
    @ViewBuilder private var bottomBar: some View {
        switch phase {
        case .playing:
            SubGameBottomBar {
                Button("Não sei: pular com 0 pontos") {
                    skip()
                }
                .buttonStyle(DSGhostButtonStyle())
                .accessibilityIdentifier("brands-skip")
            }
        case .revealed:
            SubGameBottomBar {
                Button(nextTitle) {
                    nextRound()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("brands-next")
            }
        case .loading, .failed, .alreadyPlayed, .finished:
            EmptyView()
        }
    }

    private var failedCard: some View {
        VStack(spacing: DS.Space.l) {
            Text("Não foi possível carregar as marcas.")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Tentar de novo") {
                startMatch()
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .accessibilityIdentifier("brands-retry")
            Button("Voltar ao menu", action: onClose)
                .buttonStyle(DSGhostButtonStyle())
                .accessibilityIdentifier("brands-back")
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: true)
        .padding(DS.Space.l)
    }

    /// Marca do dia já jogada hoje neste aparelho.
    private var alreadyPlayedCard: some View {
        VStack(spacing: DS.Space.l) {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                DSMicroLabel("Marca do dia · feito hoje")
                Text("Você já jogou a marca de hoje.")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .fixedSize(horizontal: false, vertical: true)
                DSReadingText("Volte amanhã para a próxima marca.", font: .body)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard(dark: true)
            Spacer(minLength: 0)
            Button("Fechar") {
                onClose()
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .accessibilityIdentifier("brands-close")
        }
        .padding(DS.Space.l)
    }

    private func roundScroll(_ round: BrandsRound) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                Text("Qual marca é esta?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("brands-question")
                cluesCard(round.answer)
                VStack(spacing: DS.Space.s) {
                    ForEach(round.options.indices, id: \.self) { position in
                        optionButton(round.options[position], position: position, round: round)
                    }
                }
                if phase == .revealed {
                    outcomeCard(round.answer)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DS.Space.l)
            .padding(.top, DS.Space.m)
            // Folga igual à altura da barra fixa: a última opção sobe até acima dela na rolagem.
            .padding(.bottom, bottomBarHeight + DS.Space.m)
        }
        .animation(reduceMotion ? nil : DS.Motion.fast, value: phase)
    }

    // MARK: - Pistas

    private func cluesCard(_ brand: BrandsBrand) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel("Pistas")
            clueRow("Pista 1", clue(brand, at: 0))
            if paidClues >= 1 {
                clueRow("Pista 2", clue(brand, at: 1))
            }
            if paidClues >= 2 {
                clueRow("Pista 3", clue(brand, at: 2))
            }
            if paidClues >= 3 {
                clueRow("Pista 4", clue(brand, at: 3))
            }
            if letterUsed {
                clueRow("Primeira letra", BrandsEngine.firstLetter(of: brand.nome))
            }
            if phase == .playing {
                if let next = nextClue {
                    Button(next.title) {
                        revealClue()
                    }
                    .buttonStyle(DSGhostButtonStyle())
                    .accessibilityLabel(next.spoken)
                    .accessibilityIdentifier("brands-clue")
                }
                if !letterUsed {
                    Button("Ver primeira letra · −\(BrandsEngine.letterCost) pts") {
                        revealLetter()
                    }
                    .buttonStyle(DSGhostButtonStyle())
                    .accessibilityLabel("Ver primeira letra, custa \(BrandsEngine.letterCost) pontos")
                    .accessibilityIdentifier("brands-letter")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }

    private func clueRow(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(DS.Color.textSecondaryDark)
            DSReadingText(text, font: .body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func clue(_ brand: BrandsBrand, at position: Int) -> String {
        brand.pistas.indices.contains(position) ? brand.pistas[position] : ""
    }

    // MARK: - Opções

    private func look(for option: BrandsBrand, in round: BrandsRound) -> OptionLook {
        if phase == .revealed {
            if BrandsEngine.isCorrect(option, in: round) {
                return .correct
            }
            return wrongPicks.contains(option.id) ? .wrong : .dimmed
        }
        return wrongPicks.contains(option.id) ? .eliminated : .idle
    }

    private func optionButton(_ option: BrandsBrand, position: Int, round: BrandsRound) -> some View {
        let state = look(for: option, in: round)
        let shape = RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
        return Button {
            choose(option)
        } label: {
            HStack(spacing: DS.Space.m) {
                Text(option.nome)
                    .font(.headline)
                    .strikethrough(state == .eliminated)
                    .foregroundStyle(optionText(state))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: DS.Space.s)
                if let correct = optionMark(state) {
                    DSAccessibleMark(correct: correct)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .combine)
            .padding(.horizontal, DS.Space.l)
            .padding(.vertical, DS.Space.s)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(optionFill(state), in: shape)
            .overlay {
                shape.strokeBorder(optionStroke(state), lineWidth: 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(BrandsOptionButtonStyle())
        .disabled(state != .idle)
        .accessibilityIdentifier("brands-option-\(position)")
        .accessibilityLabel(optionSpoken(option, state))
    }

    private func optionFill(_ state: OptionLook) -> Color {
        switch state {
        case .idle, .eliminated, .dimmed:
            return DS.Color.surfaceDark.opacity(state == .idle ? 1 : 0.45)
        case .correct:
            return DS.Color.accentLime
        case .wrong:
            return DS.Color.accentCoral
        }
    }

    private func optionStroke(_ state: OptionLook) -> Color {
        switch state {
        case .correct:
            return DS.Color.accentLime
        case .wrong:
            return DS.Color.accentCoral
        case .idle, .eliminated, .dimmed:
            return DS.Color.borderSubtle
        }
    }

    private func optionText(_ state: OptionLook) -> Color {
        switch state {
        case .idle:
            return DS.Color.textPrimaryDark
        case .correct, .wrong:
            return DS.Color.textOnLime
        case .eliminated, .dimmed:
            return DS.Color.textSecondaryDark
        }
    }

    /// Marca de acerto (true) ou erro (false) da opção. Nil enquanto a opção não foi decidida.
    private func optionMark(_ state: OptionLook) -> Bool? {
        switch state {
        case .correct:
            return true
        case .wrong:
            return false
        case .idle, .eliminated, .dimmed:
            return nil
        }
    }

    private func optionSpoken(_ option: BrandsBrand, _ state: OptionLook) -> String {
        switch state {
        case .eliminated:
            return "Opção eliminada"
        case .correct:
            return "Opção: \(option.nome), certa"
        case .wrong:
            return "Opção: \(option.nome), errada"
        case .idle, .dimmed:
            return "Opção: \(option.nome)"
        }
    }

    private func outcomeCard(_ brand: BrandsBrand) -> some View {
        let isHit = outcome == .correct
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            Label(outcomeTitle(brand), systemImage: isHit ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(isHit ? DS.Color.accentLime : DS.Color.accentCoral)
            DSReadingText(narratorLine, font: .body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            AnswerReportButton(kind: .brands, itemID: brand.id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    private func outcomeTitle(_ brand: BrandsBrand) -> String {
        guard let result = outcome else {
            return ""
        }
        switch result {
        case .correct:
            return "Acertou. +\(roundPoints) pontos."
        case .lostOnThirdError:
            return "Errou três vezes. Era \(brand.nome)."
        case .skipped:
            return "Rodada pulada. Era \(brand.nome)."
        }
    }

    // MARK: - Ações

    private func choose(_ option: BrandsBrand) {
        guard phase == .playing, let round = currentRound, !wrongPicks.contains(option.id) else {
            return
        }
        if BrandsEngine.isCorrect(option, in: round) {
            roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: true)
            totalScore += roundPoints
            correctCount += 1
            outcome = .correct
            phase = .revealed
            DSHaptics.success()
            announce("Certo. \(roundPoints) pontos.")
            recordRound(round.answer, correct: true)
            narrate(.correct, canonical: canonicalLine(round.answer))
            return
        }

        wrongGuesses += 1
        wrongPicks.insert(option.id)
        DSHaptics.error()
        if wrongGuesses >= BrandsEngine.wrongGuessLimit {
            roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: false)
            outcome = .lostOnThirdError
            phase = .revealed
            announce("Errado. Era \(round.answer.nome). Rodada encerrada.")
            recordRound(round.answer, correct: false)
            narrate(.lostOnThirdError, canonical: canonicalLine(round.answer))
        } else {
            let left = BrandsEngine.optionCount - wrongPicks.count
            announce("Errado. Restam \(left) opções. −\(BrandsEngine.wrongGuessCost) pontos.")
        }
    }

    private func revealClue() {
        guard phase == .playing, paidClues < BrandsEngine.maxPaidClues else {
            return
        }
        paidClues += 1
        DSHaptics.hint()
        announce("Pista \(paidClues + 1) de \(BrandsCatalog.clueCount). −\(BrandsEngine.paidClueCost) pontos.")
    }

    private func revealLetter() {
        guard phase == .playing, !letterUsed else {
            return
        }
        letterUsed = true
        DSHaptics.hint()
        announce("Primeira letra. −\(BrandsEngine.letterCost) pontos.")
    }

    private func skip() {
        guard phase == .playing, let round = currentRound else {
            return
        }
        roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: false)
        outcome = .skipped
        phase = .revealed
        announce("Rodada pulada. Era \(round.answer.nome).")
        recordRound(round.answer, correct: false)
        narrate(.skipped, canonical: canonicalLine(round.answer))
    }

    /// Progresso por rodada: alimenta conquistas, missões e a revisão de erros. A marca do dia também marca o dia concluído.
    private func recordRound(_ answer: BrandsBrand, correct: Bool) {
        roundResults.append(BrandsRoundResult(points: roundPoints, correct: correct))
        ProgressHub.shared.record(ProgressEvent.roundFinished(
            kind: .brands,
            itemID: answer.id,
            correct: correct,
            score: roundPoints,
            usedHints: paidClues + (letterUsed ? 1 : 0)
        ))
        if daily {
            ProgressHub.shared.record(ProgressEvent.dailyCompleted(kind: .brands))
        }
    }

    /// Grava a partida uma vez: no fim, ou ao sair com pelo menos uma rodada resolvida.
    /// Acerto da partida: pelo menos metade do máximo, como em Qual bandeira?.
    private func recordMatch() {
        guard !matchRecorded else {
            return
        }
        let summary = BrandsEngine.partialSummary(results: roundResults)
        guard summary.roundsResolved > 0 else {
            return
        }
        matchRecorded = true
        SubGameStats.shared.record(kind: .brands, score: summary.score, correct: summary.score * 2 >= summary.max)
        ProgressHub.shared.record(ProgressEvent.gameFinished(kind: .brands, score: summary.score, maxScore: summary.max))
    }

    /// "Sair" a qualquer momento: grava o que já foi resolvido e fecha.
    private func leaveMatch() {
        recordMatch()
        onClose()
    }

    private func nextRound() {
        guard phase == .revealed else {
            return
        }
        if isLastRound {
            phase = .finished
            DSHaptics.win()
            recordMatch()
            return
        }
        index += 1
        roundToken += 1
        resetRound()
        phase = .playing
    }

    private func startMatch() {
        do {
            let catalog = try BrandsCatalog.load(override: ContentPack.url(for: BrandsCatalog.fileName))
            let match: [BrandsRound]
            if daily {
                match = BrandsEngine.dailyRound(from: catalog).map { [$0] } ?? []
            } else {
                match = BrandsEngine.makeMatch(from: catalog)
            }
            guard match.count == (daily ? 1 : BrandsEngine.roundCount) else {
                phase = .failed
                return
            }
            // A marca do dia conta como jogada ao começar: sair no meio não libera outra tentativa.
            if daily {
                BrandsDailyStore.markPlayed()
            }
            rounds = match
            index = 0
            totalScore = 0
            correctCount = 0
            roundResults = []
            matchRecorded = false
            roundToken += 1
            resetRound()
            phase = .playing
        } catch {
            phase = .failed
        }
    }

    private func resetRound() {
        wrongGuesses = 0
        wrongPicks = []
        paidClues = 0
        letterUsed = false
        outcome = nil
        roundPoints = 0
        narratorLine = ""
    }

    /// Texto canônico do narrador, usado na hora e como reserva da IA.
    private func canonicalLine(_ brand: BrandsBrand) -> String {
        "Era \(brand.nome), do setor de \(BrandsSector.name(for: brand.categoria))."
    }

    /// Mostra o texto canônico já; a frase da IA só substitui se chegar nesta rodada.
    private func narrate(_ result: Outcome, canonical: String) {
        narratorLine = canonical
        let token = roundToken
        Task { @MainActor in
            let line: String
            switch result {
            case .correct:
                line = await SubGameNarrator.line(kind: .brands, event: .correct, fallback: canonical)
            case .lostOnThirdError, .skipped:
                // O narrador não tem evento de pulo: pular conta como erro na rodada.
                line = await SubGameNarrator.line(kind: .brands, event: .wrong, fallback: canonical)
            }
            guard token == roundToken else {
                return
            }
            narratorLine = line
        }
    }

    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

/// Altura da barra inferior fixa, lida por `onPreferenceChange` (iOS 17 não tem `onGeometryChange`).
private struct BrandsBottomBarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Toque na opção: encolhe para 97% e volta. Com Reduzir Movimento, só muda a cor.
private struct BrandsOptionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        BrandsOptionPressBody(configuration: configuration)
    }
}

private struct BrandsOptionPressBody: View {
    let configuration: ButtonStyleConfiguration

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
