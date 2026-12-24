import SwiftUI
import UIKit

/// Qual bandeira?: 10 rodadas. A bandeira aparece em emoji; o jogador escolhe entre 4 países.
/// Regras, distratores e pontuação ficam em FlagsEngine (e SubGameScoring); esta view só mostra o estado.
/// `training: true` joga sem pontuação e sem progresso. `reviewIDs` põe na partida as bandeiras que o jogador já errou.
@MainActor
struct FlagsGameView: View {
    let training: Bool
    let reviewIDs: Set<String>
    let onClose: () -> Void

    init(training: Bool = false, reviewIDs: Set<String> = [], onClose: @escaping () -> Void) {
        self.training = training
        self.reviewIDs = reviewIDs
        self.onClose = onClose
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase: Equatable {
        case loading, failed, playing, revealed, finished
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
    @State private var rounds: [FlagsRound] = []
    @State private var index = 0
    @State private var wrongGuesses = 0
    /// Opções erradas nesta rodada. Ficam desabilitadas e, ao revelar, marcadas com xmark.
    @State private var wrongPicks = Set<String>()
    /// Pistas pagas usadas: 0 nenhuma; 1 dica 2; 2 dica 3; 3 primeira letra.
    @State private var paidHints = 0
    @State private var outcome: Outcome?
    @State private var roundPoints = 0
    @State private var totalScore = 0
    @State private var correctCount = 0
    /// Rodadas já resolvidas, na ordem. Base do resumo da partida, inclusive quando o jogador sai no meio.
    @State private var roundResults: [FlagsRoundResult] = []
    /// A partida já foi gravada (no fim ou ao sair). Impede gravar duas vezes.
    @State private var matchRecorded = false
    /// Frase do narrador da rodada. Começa com o texto canônico e troca pela IA só se ela chegar a tempo.
    @State private var narratorLine = ""
    /// Muda a cada rodada: uma frase do narrador que chega tarde não cai na rodada seguinte.
    @State private var roundToken = 0
    /// Altura medida da barra inferior fixa: o fim da rolagem fica acima dela.
    @State private var bottomBarHeight: CGFloat = 0

    private var currentRound: FlagsRound? {
        rounds.indices.contains(index) ? rounds[index] : nil
    }

    private var isLastRound: Bool {
        index + 1 >= rounds.count
    }

    private var nextTitle: String {
        isLastRound ? "Ver resultado" : "Próxima rodada"
    }

    private var skipTitle: String {
        training ? "Não sei: pular" : "Não sei: pular com 0 pontos"
    }

    private var headerText: String {
        let stage = "RODADA \(index + 1) DE \(rounds.count)"
        return training ? "\(stage) · TREINO" : "\(stage) · \(totalScore) PTS"
    }

    private var maxScore: Int {
        rounds.count * FlagsEngine.maxRoundScore
    }

    private var currentPenalty: Int {
        FlagsEngine.penalty(wrongGuesses: wrongGuesses, paidHintsUsed: paidHints)
    }

    /// Próxima pista paga: texto do botão e rótulo de VoiceOver. Nil quando já foram as três.
    private var nextHint: (title: String, spoken: String)? {
        guard paidHints < FlagsEngine.paidHintCosts.count else {
            return nil
        }
        let names = ["Dica 2", "Dica 3", "Primeira letra"]
        let name = names[paidHints]
        guard !training else {
            return (title: name, spoken: name)
        }
        let cost = FlagsEngine.paidHintCosts[paidHints]
        return (title: "\(name) · −\(cost) pts", spoken: "\(name), custa \(cost) pontos")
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
                        Color.clear.preference(key: BottomBarHeightKey.self, value: proxy.size.height)
                    }
                )
            }
            .onPreferenceChange(BottomBarHeightKey.self) { bottomBarHeight = $0 }
            .navigationTitle(training ? "Treino de bandeiras" : "Qual bandeira?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.Color.bgImmersive, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") {
                        leaveMatch()
                    }
                }
            }
        }
        .privacyShield()
        .onAppear {
            if phase == .loading {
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
        case .playing, .revealed:
            if let round = currentRound {
                roundScroll(round)
            }
        case .finished:
            SubGameResultView(
                title: training ? "Treino de bandeiras" : "Qual bandeira?",
                score: totalScore,
                maxScore: maxScore,
                headline: "Você acertou \(correctCount) de \(rounds.count)",
                detail: training ? "Treino sem pontuação. Nada entra no progresso." : "\(totalScore) de \(maxScore) pontos.",
                onNext: { startMatch() },
                onClose: onClose,
                showsScore: !training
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
        }
    }

    /// Barra inferior fixa: "Não sei" durante a rodada; o CTA da próxima rodada depois da resposta.
    @ViewBuilder private var bottomBar: some View {
        switch phase {
        case .playing:
            SubGameBottomBar {
                Button(skipTitle) {
                    skip()
                }
                .buttonStyle(DSGhostButtonStyle())
            }
        case .revealed:
            SubGameBottomBar {
                Button(nextTitle) {
                    nextRound()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("flags-next")
            }
        case .loading, .failed, .finished:
            EmptyView()
        }
    }

    private var failedCard: some View {
        VStack(spacing: DS.Space.l) {
            Text("Não foi possível carregar as bandeiras.")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Tentar de novo") {
                startMatch()
            }
            .buttonStyle(DSPrimaryButtonStyle())
            Button("Voltar ao menu", action: onClose)
                .buttonStyle(DSGhostButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: true)
        .padding(DS.Space.l)
    }

    private func roundScroll(_ round: FlagsRound) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                flagCard(round.answer)
                Text("De qual país é esta bandeira?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                    .fixedSize(horizontal: false, vertical: true)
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

    // MARK: - Bandeira e pistas

    private func flagCard(_ country: FlagsCountry) -> some View {
        Text(FlagsEngine.flagEmoji(iso: country.extras.iso) ?? "?")
            .font(.system(size: 72))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: 160)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bandeira a adivinhar")
            .accessibilityValue(FlagsEngine.colorDescription(country.extras.coresDaBandeira))
            .dsCard(dark: true, padding: DS.Space.m)
    }

    private func cluesCard(_ country: FlagsCountry) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel("Pistas")
            clueRow("Dica 1", clue(country, at: 0))
            if paidHints >= 1 {
                clueRow("Dica 2", clue(country, at: 1))
            }
            if paidHints >= 2 {
                clueRow("Dica 3", clue(country, at: 2))
            }
            if paidHints >= 3 {
                clueRow("Primeira letra", FlagsEngine.firstLetter(of: country.nome))
            }
            if phase == .playing, let next = nextHint {
                Button(next.title) {
                    revealHint()
                }
                .buttonStyle(DSGhostButtonStyle())
                .accessibilityLabel(next.spoken)
                .accessibilityIdentifier("flags-hint")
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
            Text(text)
                .font(.body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func clue(_ country: FlagsCountry, at position: Int) -> String {
        country.pistas.indices.contains(position) ? country.pistas[position] : ""
    }

    // MARK: - Opções

    private func look(for option: FlagsCountry, in round: FlagsRound) -> OptionLook {
        if phase == .revealed {
            if FlagsEngine.isCorrect(option, in: round) {
                return .correct
            }
            return wrongPicks.contains(option.id) ? .wrong : .dimmed
        }
        return wrongPicks.contains(option.id) ? .eliminated : .idle
    }

    private func optionButton(_ option: FlagsCountry, position: Int, round: FlagsRound) -> some View {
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
        .buttonStyle(FlagsOptionButtonStyle())
        .disabled(state != .idle)
        .accessibilityIdentifier("flags-option-\(position)")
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

    private func optionSpoken(_ option: FlagsCountry, _ state: OptionLook) -> String {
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

    private func outcomeCard(_ country: FlagsCountry) -> some View {
        let isHit = outcome == .correct
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            Label(outcomeTitle(country), systemImage: isHit ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(isHit ? DS.Color.accentLime : DS.Color.accentCoral)
            Text(narratorLine)
                .font(.body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            if let note = country.extras.dica {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            AnswerReportButton(kind: .flags, itemID: country.id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    private func outcomeTitle(_ country: FlagsCountry) -> String {
        guard let result = outcome else {
            return ""
        }
        switch result {
        case .correct:
            return training ? "Acertou." : "Acertou. +\(roundPoints) pontos."
        case .lostOnThirdError:
            return "Errou três vezes. Era \(country.nome)."
        case .skipped:
            return "Rodada pulada. Era \(country.nome)."
        }
    }

    // MARK: - Ações

    private func choose(_ option: FlagsCountry) {
        guard phase == .playing, let round = currentRound, !wrongPicks.contains(option.id) else {
            return
        }
        if FlagsEngine.isCorrect(option, in: round) {
            roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: true)
            totalScore += roundPoints
            correctCount += 1
            outcome = .correct
            phase = .revealed
            DSHaptics.success()
            announce(training ? "Certo." : "Certo. \(roundPoints) pontos.")
            if !training {
                FlagsMastery.markCorrect(round.answer.id)
            }
            recordRound(round.answer, correct: true)
            narrate(.correct, canonical: canonicalLine(round.answer))
            return
        }

        wrongGuesses += 1
        wrongPicks.insert(option.id)
        DSHaptics.error()
        if wrongGuesses >= FlagsEngine.wrongGuessLimit {
            roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: false)
            outcome = .lostOnThirdError
            phase = .revealed
            announce("Errado. Era \(round.answer.nome). Rodada encerrada.")
            recordRound(round.answer, correct: false)
            narrate(.lostOnThirdError, canonical: canonicalLine(round.answer))
        } else {
            let left = FlagsEngine.optionCount - wrongPicks.count
            announce(training ? "Errado. Restam \(left) opções." : "Errado. Restam \(left) opções. −\(FlagsEngine.wrongGuessCost) pontos.")
        }
    }

    private func revealHint() {
        guard phase == .playing, paidHints < FlagsEngine.paidHintCosts.count else {
            return
        }
        paidHints += 1
        DSHaptics.hint()
        if training {
            announce("Nova pista.")
        } else {
            let cost = FlagsEngine.paidHintCosts[paidHints - 1]
            announce("Nova pista. −\(cost) pontos.")
        }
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

    /// Progresso por rodada (fora do treino): alimenta conquistas, missões e a revisão de erros.
    private func recordRound(_ answer: FlagsCountry, correct: Bool) {
        roundResults.append(FlagsRoundResult(points: roundPoints, correct: correct))
        guard !training else {
            return
        }
        ProgressHub.shared.record(ProgressEvent.roundFinished(
            kind: .flags,
            itemID: answer.id,
            correct: correct,
            score: roundPoints,
            usedHints: paidHints
        ))
    }

    /// Grava a partida uma vez: no fim, ou ao sair com pelo menos uma rodada resolvida. Treino não grava.
    private func recordMatch() {
        guard !training, !matchRecorded else {
            return
        }
        let summary = FlagsEngine.partialSummary(results: roundResults)
        guard summary.roundsResolved > 0 else {
            return
        }
        matchRecorded = true
        // Uma jogada por partida. "Acerto" da partida = 50% ou mais do máximo (o 2º nível de estrelas do SPECS).
        SubGameStats.shared.record(kind: .flags, score: summary.score, correct: summary.score * 2 >= summary.max)
        ProgressHub.shared.record(ProgressEvent.gameFinished(kind: .flags, score: summary.score, maxScore: summary.max))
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
            let catalog = try FlagsCatalog.load(override: ContentPack.url(for: FlagsCatalog.fileName))
            let match = FlagsEngine.makeMatch(from: catalog, preferring: reviewIDs)
            guard match.count == FlagsEngine.roundCount else {
                phase = .failed
                return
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
        paidHints = 0
        outcome = nil
        roundPoints = 0
        narratorLine = ""
    }

    /// Texto canônico do narrador, usado na hora e como reserva da IA.
    private func canonicalLine(_ country: FlagsCountry) -> String {
        "Bandeira da \(country.nome). Capital: \(country.extras.capital)."
    }

    /// Mostra o texto canônico já; a frase da IA só substitui se chegar nesta rodada.
    private func narrate(_ result: Outcome, canonical: String) {
        narratorLine = canonical
        let token = roundToken
        Task { @MainActor in
            let line: String
            switch result {
            case .correct:
                line = await SubGameNarrator.line(kind: .flags, event: .correct, fallback: canonical)
            case .lostOnThirdError, .skipped:
                // O narrador não tem evento de pulo: pular conta como erro na rodada.
                line = await SubGameNarrator.line(kind: .flags, event: .wrong, fallback: canonical)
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
private struct BottomBarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Toque na opção: encolhe para 97% e volta. Com Reduzir Movimento, só muda a cor.
private struct FlagsOptionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        FlagsOptionPressBody(configuration: configuration)
    }
}

private struct FlagsOptionPressBody: View {
    let configuration: ButtonStyleConfiguration

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
