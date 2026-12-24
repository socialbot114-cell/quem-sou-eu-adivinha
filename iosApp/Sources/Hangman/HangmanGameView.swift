import SwiftUI

/// Forca Brasileira. Solo: 5 palavras de categorias diferentes (níveis 1, 1, 2, 2, 3).
/// `daily: true`: uma palavra por dia de Brasília, igual para todos com o mesmo banco; uma partida por dia por aparelho.
/// `training: true`: solo sem pontuação e sem progresso; ignora `daily`. `reviewIDs` põe no treino as palavras que o jogador já errou.
@MainActor
struct HangmanGameView: View {
    private enum Phase: Equatable {
        case menu
        case playing
        case wordResult
        case finished
        case alreadyPlayed
        case loadFailed
    }

    let daily: Bool
    let training: Bool
    let reviewIDs: Set<String>
    let onClose: () -> Void

    @State private var phase: Phase
    @State private var deck: [HangmanWord] = []
    @State private var index = 0
    @State private var round: HangmanRound?
    @State private var results: [HangmanWordResult] = []
    /// A partida já foi gravada (no fim ou ao sair). Impede gravar duas vezes.
    @State private var matchRecorded = false
    @State private var showLeaveDialog = false

    init(daily: Bool = false, training: Bool = false, reviewIDs: Set<String> = [], onClose: @escaping () -> Void) {
        self.daily = daily
        self.training = training
        self.reviewIDs = reviewIDs
        self.onClose = onClose
        let initial: Phase
        if training {
            // O treino começa direto na partida; a palavra é sorteada no onAppear.
            initial = .playing
        } else if !daily {
            initial = .menu
        } else {
            initial = HangmanDailyStore.hasPlayed() ? .alreadyPlayed : .playing
        }
        _phase = State(initialValue: initial)
    }

    var body: some View {
        ZStack {
            DS.Color.bgImmersive.ignoresSafeArea()
            content
        }
        .privacyShield()
        .confirmationDialog("Sair da partida?", isPresented: $showLeaveDialog, titleVisibility: .visible) {
            Button("Sair da partida", role: .destructive) {
                leaveMatch()
            }
            Button("Continuar", role: .cancel) {}
        }
        .onAppear {
            if training {
                startTrainingIfNeeded()
            } else {
                startDailyIfNeeded()
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .menu:
            menuView
        case .playing:
            playingView
        case .wordResult:
            wordResultView
        case .finished:
            finishedView
        case .alreadyPlayed:
            messageView(
                label: "Palavra do dia · feito hoje",
                title: "Você já jogou a palavra de hoje.",
                text: "Volte amanhã para a próxima palavra.",
                primaryTitle: "Fechar",
                primaryIdentifier: "hangman-close",
                primaryAction: { onClose() }
            )
        case .loadFailed:
            messageView(
                label: "Forca Brasileira",
                title: "Não foi possível carregar as palavras.",
                text: "Verifique o aparelho e tente de novo.",
                primaryTitle: "Tentar de novo",
                primaryIdentifier: "hangman-retry",
                primaryAction: { retry() }
            )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            DSMicroLabel(training ? "Forca · treino" : "Forca Brasileira")
            Spacer()
            Button {
                leave()
            } label: {
                Text("Sair da partida")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Color.accentCoral)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("hangman-leave")
        }
        .padding(.horizontal, DS.Space.l)
        .padding(.vertical, DS.Space.s)
    }

    private func leave() {
        if phase == .playing && round != nil {
            showLeaveDialog = true
        } else {
            leaveMatch()
        }
    }

    /// "Sair da partida": grava o que já foi resolvido e fecha.
    private func leaveMatch() {
        recordMatch()
        onClose()
    }

    // MARK: - Menu (solo)

    private var menuView: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.l) {
                    DSMicroLabel("Solo · 5 palavras")
                    Text("Forca Brasileira")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(DS.Color.textPrimaryDark)
                    Text("Adivinhe a palavra letra por letra. Seis erros e a forca cai.")
                        .font(.body)
                        .foregroundStyle(DS.Color.textSecondaryDark)
                    Text("Cada palavra vale até 100 pontos. Erros descontam 12 cada; dica custa 20 e letra revelada custa 15.")
                        .font(.subheadline)
                        .foregroundStyle(DS.Color.textSecondaryDark)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsCard(dark: true)
                .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                .frame(maxWidth: .infinity)
                .padding(DS.Space.l)
            }
            SubGameBottomBar {
                Button("Começar partida") {
                    startSolo()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("hangman-start")
            }
        }
    }

    // MARK: - Round

    @ViewBuilder private var playingView: some View {
        if let current = round {
            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(alignment: .leading, spacing: DS.Space.l) {
                        DSMicroLabel(progressText(current))
                        roundCard(current)
                        if current.hintUsed {
                            hintCard(current)
                        }
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .frame(maxWidth: .infinity)
                    .padding(DS.Space.l)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    bottomBar(current)
                }
            }
        } else {
            ProgressView()
                .tint(DS.Color.textPrimaryDark)
        }
    }

    private func progressText(_ current: HangmanRound) -> String {
        let stage = daily ? "Palavra do dia" : "Palavra \(index + 1) de \(deck.count)"
        return "\(stage) · \(current.word.categoryName)"
    }

    private func roundCard(_ current: HangmanRound) -> some View {
        VStack(spacing: DS.Space.l) {
            HangmanFigure(wrongCount: current.wrongCount)
            Text(current.tiles().map { $0 ?? "_" }.joined(separator: " "))
                .font(.title2.weight(.bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(wordSpoken(current))
            Text(HangmanEngine.errorsText(current.wrongCount))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DS.Color.textSecondaryDark)
                .accessibilityIdentifier("hangman-errors")
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: true)
    }

    private func wordSpoken(_ current: HangmanRound) -> String {
        let spoken = current.tiles().map { $0 ?? "letra oculta" }.joined(separator: ", ")
        return "Palavra: \(spoken). \(current.tiles().count) letras. Categoria: \(current.word.categoryName)."
    }

    private func hintCard(_ current: HangmanRound) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel("Dica escrita")
            Text(current.word.hint)
                .font(.body)
                .foregroundStyle(DS.Color.textPrimaryDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
        .accessibilityElement(children: .combine)
    }

    private func bottomBar(_ current: HangmanRound) -> some View {
        SubGameBottomBar {
            HangmanKeyboard(round: current, isEnabled: !current.isOver, onTap: { letter in
                guess(letter)
            })
            HStack(spacing: DS.Space.s) {
                Button {
                    useHint()
                } label: {
                    clueLabel(current.hintUsed ? "Dica usada" : "Dica escrita", cost: HangmanEngine.hintCost)
                }
                .buttonStyle(DSGhostButtonStyle(dark: true))
                .disabled(current.hintUsed || current.isOver)
                .accessibilityLabel(current.hintUsed ? "Dica já usada" : spokenCost("Dica escrita", HangmanEngine.hintCost))
                .accessibilityIdentifier("hangman-hint")

                Button {
                    revealLetter()
                } label: {
                    clueLabel(current.revealUsed ? "Letra revelada" : "Revelar uma letra", cost: HangmanEngine.revealCost)
                }
                .buttonStyle(DSGhostButtonStyle(dark: true))
                .disabled(!current.canReveal)
                .accessibilityLabel(current.revealUsed ? "Letra já revelada" : spokenCost("Revelar uma letra", HangmanEngine.revealCost))
                .accessibilityIdentifier("hangman-reveal")
            }
        }
    }

    private func clueLabel(_ title: String, cost: Int) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            if !training {
                Text("−\(cost) pts")
                    .font(.caption.monospacedDigit())
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Rótulo de VoiceOver de uma pista: diz o custo só fora do treino.
    private func spokenCost(_ text: String, _ cost: Int) -> String {
        training ? text : "\(text), custa \(cost) pontos"
    }

    // MARK: - Actions

    /// Banco da Forca: o override do ContentPack quando ele é válido, senão o do bundle.
    private func bank() -> [HangmanWord] {
        HangmanBank.load(override: ContentPack.url(for: HangmanBank.fileName))
    }

    private func startSolo() {
        var generator = SystemRandomNumberGenerator()
        guard let picked = HangmanEngine.soloDeck(from: bank(), preferring: reviewIDs, generator: &generator),
              let first = picked.first else {
            phase = .loadFailed
            return
        }
        deck = picked
        index = 0
        results = []
        matchRecorded = false
        round = HangmanRound(word: first)
        phase = .playing
    }

    /// Treino: uma partida solo sem pontuação, começada ao abrir a tela.
    private func startTrainingIfNeeded() {
        guard training, phase == .playing, round == nil else { return }
        startSolo()
    }

    /// Palavra do dia: marca o dia ao começar, então sair no meio não libera outra tentativa.
    private func startDailyIfNeeded() {
        guard daily, !training, phase == .playing, round == nil else { return }
        guard let word = HangmanEngine.dailyWord(from: bank()) else {
            phase = .loadFailed
            return
        }
        HangmanDailyStore.markPlayed()
        deck = [word]
        index = 0
        results = []
        matchRecorded = false
        round = HangmanRound(word: word)
    }

    private func retry() {
        if daily {
            phase = .playing
            startDailyIfNeeded()
        } else {
            startSolo()
        }
    }

    private func guess(_ letter: String) {
        guard let current = round else { return }
        var updated = current
        let outcome = updated.guess(letter)
        guard outcome == .correct || outcome == .wrong else { return }
        round = updated
        if updated.isOver {
            finishWord(updated)
        } else if outcome == .correct {
            DSHaptics.success()
        } else {
            DSHaptics.error()
        }
    }

    private func useHint() {
        guard let current = round else { return }
        var updated = current
        guard updated.useHint() else { return }
        round = updated
        DSHaptics.hint()
    }

    private func revealLetter() {
        guard let current = round else { return }
        var updated = current
        var generator = SystemRandomNumberGenerator()
        guard updated.revealConsonant(using: &generator) != nil else { return }
        round = updated
        if updated.isOver {
            finishWord(updated)
        } else {
            DSHaptics.hint()
        }
    }

    private func finishWord(_ current: HangmanRound) {
        let result = current.result
        results.append(result)
        if result.won {
            DSHaptics.win()
        } else {
            DSHaptics.error()
        }
        recordRound(result)
        if daily || index >= deck.count - 1 {
            recordMatch()
        }
        phase = .wordResult
    }

    /// Progresso por palavra (fora do treino). A palavra do dia também marca o dia concluído.
    private func recordRound(_ result: HangmanWordResult) {
        guard !training else { return }
        ProgressHub.shared.record(ProgressEvent.roundFinished(
            kind: .hangman,
            itemID: result.word.id,
            correct: result.won,
            score: result.points,
            usedHints: (result.hintUsed ? 1 : 0) + (result.revealUsed ? 1 : 0)
        ))
        if daily {
            ProgressHub.shared.record(ProgressEvent.dailyCompleted(kind: .hangman))
        }
    }

    /// Grava a partida uma vez: no fim, ou ao sair com pelo menos uma palavra resolvida. Treino não grava.
    /// Acerto da partida: pelo menos metade das palavras resolvidas (no diário, a palavra).
    private func recordMatch() {
        guard !training, !matchRecorded else { return }
        let summary = HangmanEngine.partialSummary(results: results)
        guard summary.roundsResolved > 0 else { return }
        matchRecorded = true
        let wins = results.filter { $0.won }.count
        let correct = wins * 2 >= results.count
        SubGameStats.shared.record(kind: .hangman, score: summary.score, correct: correct)
        ProgressHub.shared.record(ProgressEvent.gameFinished(
            kind: .hangman,
            score: summary.score,
            maxScore: summary.max
        ))
    }

    private func advance() {
        if daily {
            onClose()
            return
        }
        if index + 1 < deck.count {
            index += 1
            round = HangmanRound(word: deck[index])
            phase = .playing
        } else {
            phase = .finished
        }
    }

    // MARK: - Results

    @ViewBuilder private var wordResultView: some View {
        if let last = results.last {
            SubGameResultView(
                title: daily ? "Palavra do dia" : "Palavra \(results.count) de \(deck.count)",
                score: last.points,
                maxScore: HangmanEngine.wordMaxScore,
                headline: wordHeadline(last),
                detail: wordDetail(last),
                onNext: { advance() },
                onClose: { leaveMatch() },
                showsScore: !training,
                reportKind: .hangman,
                reportItemID: last.word.id
            )
        }
    }

    private var finishedView: some View {
        let total = results.reduce(0) { $0 + $1.points }
        let wins = results.filter { $0.won }.count
        return SubGameResultView(
            title: training ? "Treino de forca" : "Resultado final",
            score: total,
            maxScore: HangmanEngine.soloMaxScore,
            headline: "\(wins) de \(results.count) palavras adivinhadas.",
            detail: training ? "Treino sem pontuação. Nada entra no progresso." : "Cada palavra vale até 100 pontos. Erros, dicas e letras reveladas descontam.",
            onNext: { startSolo() },
            onClose: { onClose() },
            showsScore: !training
        )
    }

    private func wordHeadline(_ result: HangmanWordResult) -> String {
        let word = result.word.display.uppercased()
        if result.won {
            return training ? "Palavra adivinhada! \(word)." : "Palavra adivinhada! \(word). +\(result.points) pontos."
        }
        return "A forca caiu. A palavra era \(word)."
    }

    private func wordDetail(_ result: HangmanWordResult) -> String {
        var parts = [
            "Categoria: \(result.word.categoryName)",
            HangmanEngine.errorsText(result.wrongCount)
        ]
        if result.hintUsed {
            parts.append("dica usada")
        }
        if result.revealUsed {
            parts.append("letra revelada")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Message screens

    private func messageView(
        label: String,
        title: String,
        text: String,
        primaryTitle: String,
        primaryIdentifier: String,
        primaryAction: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 0) {
            header
            VStack(alignment: .leading, spacing: DS.Space.m) {
                DSMicroLabel(label)
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text(text)
                    .font(.body)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard(dark: true)
            .padding(DS.Space.l)
            Spacer()
            SubGameBottomBar {
                Button(primaryTitle) {
                    primaryAction()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier(primaryIdentifier)
                if phase == .loadFailed {
                    Button("Voltar") {
                        onClose()
                    }
                    .buttonStyle(DSGhostButtonStyle(dark: true))
                }
            }
        }
    }
}
