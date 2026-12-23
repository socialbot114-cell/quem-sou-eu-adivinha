import SwiftUI

/// Forca Brasileira. Solo: 5 palavras de categorias diferentes (níveis 1, 1, 2, 2, 3).
/// `daily: true`: uma palavra por dia de Brasília, igual para todos com o mesmo banco; uma partida por dia por aparelho.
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
    let onClose: () -> Void

    @State private var phase: Phase
    @State private var deck: [HangmanWord] = []
    @State private var index = 0
    @State private var round: HangmanRound?
    @State private var results: [HangmanWordResult] = []
    @State private var showLeaveDialog = false
    @State private var correctTrigger = 0
    @State private var wrongTrigger = 0
    @State private var wonTrigger = 0
    @State private var lostTrigger = 0

    init(daily: Bool = false, onClose: @escaping () -> Void) {
        self.daily = daily
        self.onClose = onClose
        let playedToday = daily && HangmanDailyStore.hasPlayed()
        let initial: Phase
        if !daily {
            initial = .menu
        } else {
            initial = playedToday ? .alreadyPlayed : .playing
        }
        _phase = State(initialValue: initial)
    }

    var body: some View {
        ZStack {
            DS.Color.bgImmersive.ignoresSafeArea()
            content
        }
        .privacyShield()
        .sensoryFeedback(.impact(flexibility: .soft), trigger: correctTrigger)
        .sensoryFeedback(.impact(flexibility: .rigid), trigger: wrongTrigger)
        .sensoryFeedback(.success, trigger: wonTrigger)
        .sensoryFeedback(.error, trigger: lostTrigger)
        .confirmationDialog("Sair da partida?", isPresented: $showLeaveDialog, titleVisibility: .visible) {
            Button("Sair da partida", role: .destructive) {
                onClose()
            }
            Button("Continuar", role: .cancel) {}
        }
        .onAppear {
            startDailyIfNeeded()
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
            DSMicroLabel("Forca Brasileira")
            Spacer()
            Button {
                leave()
            } label: {
                Text("Sair da partida")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Color.accentCoral)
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
            onClose()
        }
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
            Text("\(current.wrongCount) erros de \(HangmanEngine.maxErrors)")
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
                    clueLabel(current.hintUsed ? "Dica usada" : "Dica escrita", cost: "−20 pts")
                }
                .buttonStyle(DSGhostButtonStyle(dark: true))
                .disabled(current.hintUsed || current.isOver)
                .accessibilityLabel(current.hintUsed ? "Dica já usada" : "Dica escrita, custa 20 pontos")
                .accessibilityIdentifier("hangman-hint")

                Button {
                    revealLetter()
                } label: {
                    clueLabel(current.revealUsed ? "Letra revelada" : "Revelar uma letra", cost: "−15 pts")
                }
                .buttonStyle(DSGhostButtonStyle(dark: true))
                .disabled(!current.canReveal)
                .accessibilityLabel(current.revealUsed ? "Letra já revelada" : "Revelar uma letra, custa 15 pontos")
                .accessibilityIdentifier("hangman-reveal")
            }
        }
    }

    private func clueLabel(_ title: String, cost: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(cost)
                .font(.caption.monospacedDigit())
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Actions

    private func startSolo() {
        var generator = SystemRandomNumberGenerator()
        guard let picked = HangmanEngine.soloDeck(from: HangmanBank.load(), generator: &generator),
              let first = picked.first else {
            phase = .loadFailed
            return
        }
        deck = picked
        index = 0
        results = []
        round = HangmanRound(word: first)
        phase = .playing
    }

    /// Palavra do dia: marca o dia ao começar, então sair no meio não libera outra tentativa.
    private func startDailyIfNeeded() {
        guard daily, phase == .playing, round == nil else { return }
        guard let word = HangmanEngine.dailyWord(from: HangmanBank.load()) else {
            phase = .loadFailed
            return
        }
        HangmanDailyStore.markPlayed()
        deck = [word]
        index = 0
        results = []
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
        if outcome == .correct {
            correctTrigger += 1
        } else {
            wrongTrigger += 1
        }
        if updated.isOver {
            finishWord(updated)
        }
    }

    private func useHint() {
        guard let current = round else { return }
        var updated = current
        guard updated.useHint() else { return }
        round = updated
    }

    private func revealLetter() {
        guard let current = round else { return }
        var updated = current
        var generator = SystemRandomNumberGenerator()
        guard updated.revealConsonant(using: &generator) != nil else { return }
        round = updated
        if updated.isOver {
            finishWord(updated)
        }
    }

    private func finishWord(_ current: HangmanRound) {
        let result = current.result
        results.append(result)
        if result.won {
            wonTrigger += 1
        } else {
            lostTrigger += 1
        }
        if daily || index >= deck.count - 1 {
            recordGame()
        }
        phase = .wordResult
    }

    /// Uma jogada por partida. Acerto da partida: pelo menos metade das palavras (no diário, a palavra).
    private func recordGame() {
        let wins = results.filter { $0.won }.count
        let total = results.reduce(0) { $0 + $1.points }
        let correct = wins * 2 >= results.count
        SubGameStats.shared.record(kind: .hangman, score: total, correct: correct)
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
                onClose: { onClose() }
            )
        }
    }

    private var finishedView: some View {
        let total = results.reduce(0) { $0 + $1.points }
        let wins = results.filter { $0.won }.count
        return SubGameResultView(
            title: "Resultado final",
            score: total,
            maxScore: HangmanEngine.soloMaxScore,
            headline: "\(wins) de \(results.count) palavras adivinhadas.",
            detail: "Cada palavra vale até 100 pontos. Erros, dicas e letras reveladas descontam.",
            onNext: { startSolo() },
            onClose: { onClose() }
        )
    }

    private func wordHeadline(_ result: HangmanWordResult) -> String {
        let word = result.word.display.uppercased()
        if result.won {
            return "Palavra adivinhada! \(word). +\(result.points) pontos."
        }
        return "A forca caiu. A palavra era \(word)."
    }

    private func wordDetail(_ result: HangmanWordResult) -> String {
        var parts = [
            "Categoria: \(result.word.categoryName)",
            "\(result.wrongCount) erros de \(HangmanEngine.maxErrors)"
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
