import SwiftUI
import UIKit

/// Qual o filme?: 8 rodadas. Três linhas de emoji, gênero e década; o jogador digita o título ou toca numa sugestão.
/// Regras, normalização e pontuação ficam em MoviesEngine (e SubGameScoring); esta view só mostra o estado.
/// `daily: true` sorteia um filme por dia de Brasília, igual para todos, e aceita uma partida por dia por aparelho.
@MainActor
struct MoviesGameView: View {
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

    /// Aviso abaixo do campo. `isError` marca erro com ícone e texto, nunca só com cor.
    private struct Feedback: Equatable {
        let text: String
        let symbol: String
        let isError: Bool
    }

    @State private var phase = Phase.loading
    /// Banco carregado na partida. Usado para julgar palpites e montar sugestões.
    @State private var catalog: [MoviesFilm] = []
    @State private var rounds: [MoviesRound] = []
    @State private var index = 0
    /// Texto do campo "Título do filme".
    @State private var draft = ""
    @State private var wrongGuesses = 0
    /// Filmes já errados nesta rodada. Não custam de novo e saem das sugestões.
    @State private var triedIDs = Set<String>()
    /// Linhas de emoji reveladas: 1 no início; a 2ª e a 3ª são pagas.
    @State private var revealedLines = 1
    @State private var genreShown = false
    @State private var decadeShown = false
    @State private var feedback: Feedback?
    @State private var outcome: Outcome?
    @State private var roundPoints = 0
    @State private var totalScore = 0
    @State private var correctCount = 0
    /// Rodadas já resolvidas, na ordem. Base do resumo da partida, inclusive quando o jogador sai no meio.
    @State private var roundResults: [MoviesRoundResult] = []
    /// A partida já foi gravada (no fim ou ao sair). Impede gravar duas vezes.
    @State private var matchRecorded = false
    /// Frase do narrador da rodada. Começa com o texto canônico e troca pela IA só se ela chegar a tempo.
    @State private var narratorLine = ""
    /// Muda a cada rodada: uma frase do narrador que chega tarde não cai na rodada seguinte.
    @State private var roundToken = 0
    /// Altura medida da barra inferior fixa: o fim da rolagem fica acima dela.
    @State private var bottomBarHeight: CGFloat = 0

    private var currentRound: MoviesRound? {
        rounds.indices.contains(index) ? rounds[index] : nil
    }

    private var isLastRound: Bool {
        index + 1 >= rounds.count
    }

    private var nextTitle: String {
        isLastRound ? "Ver resultado" : "Próxima rodada"
    }

    private var skipTitle: String {
        "Não sei: pular com 0 pontos"
    }

    private var headerText: String {
        let stage = daily ? "FILME DO DIA" : "RODADA \(index + 1) DE \(rounds.count)"
        return "\(stage) · \(totalScore) PTS"
    }

    private var maxScore: Int {
        rounds.count * MoviesEngine.maxRoundScore
    }

    private var extraLines: Int {
        revealedLines - 1
    }

    private var currentPenalty: Int {
        MoviesEngine.penalty(
            wrongGuesses: wrongGuesses,
            extraLines: extraLines,
            genreShown: genreShown,
            decadeShown: decadeShown
        )
    }

    /// Pistas pagas usadas na rodada: linhas extras, gênero e década.
    private var hintsUsed: Int {
        extraLines + (genreShown ? 1 : 0) + (decadeShown ? 1 : 0)
    }

    private var draftText: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var resultHeadline: String {
        if daily {
            return correctCount > 0 ? "Você acertou o filme do dia." : "Não foi dessa vez."
        }
        return "Você acertou \(correctCount) de \(rounds.count)"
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
                        Color.clear.preference(key: MoviesBottomBarHeightKey.self, value: proxy.size.height)
                    }
                )
            }
            .onPreferenceChange(MoviesBottomBarHeightKey.self) { bottomBarHeight = $0 }
            .navigationTitle(daily ? "Filme do dia" : "Qual o filme?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.Color.bgImmersive, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") {
                        leaveMatch()
                    }
                    .accessibilityIdentifier("movies-leave")
                }
            }
        }
        .privacyShield()
        .onAppear {
            if phase == .loading {
                start()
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
                title: daily ? "Filme do dia" : "Qual o filme?",
                score: totalScore,
                maxScore: maxScore,
                headline: resultHeadline,
                detail: "\(totalScore) de \(maxScore) pontos.",
                onNext: {
                    if daily {
                        onClose()
                    } else {
                        start()
                    }
                },
                onClose: onClose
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
            .accessibilityIdentifier("movies-header")
        }
    }

    /// Barra inferior fixa: enviar e pular durante a rodada; o CTA da próxima rodada depois da resposta.
    @ViewBuilder private var bottomBar: some View {
        switch phase {
        case .playing:
            SubGameBottomBar {
                Button("Confirmar título") {
                    submitDraft()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .disabled(draftText.isEmpty)
                .accessibilityIdentifier("movies-submit")
                Button(skipTitle) {
                    skip()
                }
                .buttonStyle(DSGhostButtonStyle())
                .accessibilityIdentifier("movies-skip")
            }
        case .revealed:
            SubGameBottomBar {
                Button(nextTitle) {
                    nextRound()
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("movies-next")
            }
        case .loading, .failed, .alreadyPlayed, .finished:
            EmptyView()
        }
    }

    private var failedCard: some View {
        VStack(spacing: DS.Space.l) {
            Text("Não foi possível carregar os filmes.")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Tentar de novo") {
                start()
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .accessibilityIdentifier("movies-retry")
            Button("Voltar ao menu", action: onClose)
                .buttonStyle(DSGhostButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: true)
        .padding(DS.Space.l)
    }

    private var alreadyPlayedCard: some View {
        VStack(spacing: DS.Space.l) {
            Text("Você já jogou o filme do dia. Volte amanhã para um novo desafio.")
                .font(.headline)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Voltar ao menu", action: onClose)
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("movies-back")
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: true)
        .padding(DS.Space.l)
    }

    private func roundScroll(_ round: MoviesRound) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                clueCard(round.film)
                if phase == .playing {
                    answerSection
                }
                if phase == .revealed {
                    outcomeCard(round.film)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DS.Space.l)
            .padding(.top, DS.Space.m)
            // Folga igual à altura da barra fixa: o último controle sobe até acima dela na rolagem.
            .padding(.bottom, bottomBarHeight + DS.Space.m)
        }
        .animation(reduceMotion ? nil : DS.Motion.fast, value: phase)
    }

    // MARK: - Pistas

    private func clueCard(_ film: MoviesFilm) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSMicroLabel("Pistas")
            ForEach(0..<min(revealedLines, film.pistas.count), id: \.self) { position in
                emojiLine(film.pistas[position], number: position + 1)
            }
            if genreShown {
                clueRow("Gênero", film.extras.categoriaOriginal)
            }
            if decadeShown {
                clueRow("Década", MoviesEngine.decadeLabel(ano: film.extras.ano))
            }
            if phase == .playing {
                hintButtons
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.l)
    }

    /// Linha de emoji. VoiceOver lê o rótulo "Pista n de 3" e o valor é a própria linha, que o sistema lê com os nomes dos emojis.
    private func emojiLine(_ line: String, number: Int) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text("Pista \(number)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(DS.Color.textSecondaryDark)
            Text(line)
                .font(.title)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pista \(number) de \(MoviesEngine.clueLineCount)")
        .accessibilityValue(line)
        .accessibilityIdentifier("movies-line-\(number)")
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
        .accessibilityElement(children: .combine)
    }

    /// Pistas pagas que ainda faltam, na ordem: próxima linha de emoji, gênero e década. Cada uma uma vez.
    @ViewBuilder private var hintButtons: some View {
        if revealedLines < MoviesEngine.clueLineCount {
            hintButton("Próxima linha de emoji", cost: MoviesEngine.extraLineCost, identifier: "movies-hint-line") {
                revealLine()
            }
        }
        if !genreShown {
            hintButton("Gênero", cost: MoviesEngine.genreCost, identifier: "movies-hint-genre") {
                revealGenre()
            }
        }
        if !decadeShown {
            hintButton("Década", cost: MoviesEngine.decadeCost, identifier: "movies-hint-decade") {
                revealDecade()
            }
        }
    }

    private func hintButton(_ name: String, cost: Int, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("\(name) · −\(cost) pts")
        }
        .buttonStyle(DSGhostButtonStyle())
        .accessibilityLabel("\(name), custa \(cost) pontos")
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Resposta

    /// Pergunta, campo, aviso e sugestões. Só aparece com a rodada em andamento.
    private var answerSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            Text("Que filme é esse?")
                .font(.title2.weight(.bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            titleField
            if let feedback = feedback {
                feedbackRow(feedback)
            }
            suggestionList
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fieldShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous)
    }

    /// Campo de texto com autocorreção desligada. Enter envia o palpite.
    private var titleField: some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DS.Color.textSecondaryDark)
                .accessibilityHidden(true)
            TextField("Digite o título", text: $draft)
                .font(.body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .tint(DS.Color.accentLime)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit {
                    submitDraft()
                }
                .accessibilityLabel("Título do filme")
                .accessibilityIdentifier("movies-field")
        }
        .environment(\.colorScheme, .dark)
        .padding(.horizontal, DS.Space.l)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .background(DS.Color.surfaceDark, in: fieldShape)
        .overlay {
            fieldShape.strokeBorder(DS.Color.borderStrong, lineWidth: 1)
        }
    }

    private func feedbackRow(_ feedback: Feedback) -> some View {
        Label(feedback.text, systemImage: feedback.symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(feedback.isError ? DS.Color.accentCoral : DS.Color.textPrimaryDark)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("movies-feedback")
    }

    /// Até 5 títulos do banco que combinam com o texto. Tocar numa sugestão envia esse título.
    @ViewBuilder private var suggestionList: some View {
        let items = MoviesEngine.suggestions(for: draft, in: catalog, excluding: triedIDs)
        if phase == .playing, !items.isEmpty {
            VStack(alignment: .leading, spacing: DS.Space.s) {
                DSMicroLabel("Sugestões")
                ForEach(0..<items.count, id: \.self) { position in
                    let film = items[position]
                    Button(film.nome) {
                        choose(film)
                    }
                    .buttonStyle(DSGhostButtonStyle())
                    .accessibilityLabel("Sugestão: \(film.nome)")
                    .accessibilityIdentifier("movies-suggestion-\(position)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Filme e resultado

    private func outcomeCard(_ film: MoviesFilm) -> some View {
        let isHit = outcome == .correct
        return VStack(alignment: .leading, spacing: DS.Space.s) {
            Label(outcomeTitle(film), systemImage: isHit ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(isHit ? DS.Color.accentLime : DS.Color.accentCoral)
            Text("\(film.nome) (\(String(film.extras.ano)))")
                .font(.title3.weight(.bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            Text(narratorLine)
                .font(.body)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
            if let note = film.extras.dica, !note.isEmpty {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            AnswerReportButton(kind: .movies, itemID: film.id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true)
    }

    private func outcomeTitle(_ film: MoviesFilm) -> String {
        guard let result = outcome else {
            return ""
        }
        switch result {
        case .correct:
            return "Acertou. +\(roundPoints) pontos."
        case .lostOnThirdError:
            return "Errou três vezes. Era \(film.nome)."
        case .skipped:
            return "Rodada pulada. Era \(film.nome)."
        }
    }

    // MARK: - Ações

    /// Envia o texto do campo como palpite. Texto vazio não faz nada.
    private func submitDraft() {
        guard phase == .playing, let round = currentRound, !draftText.isEmpty else {
            return
        }
        apply(MoviesEngine.judge(draftText, answer: round.film, catalog: catalog), round: round)
    }

    /// Tocar numa sugestão é escolher aquele título: acerta se for a resposta, senão conta como erro.
    private func choose(_ film: MoviesFilm) {
        guard phase == .playing, let round = currentRound else {
            return
        }
        let guess: MoviesGuess = film.id == round.film.id ? MoviesGuess.correct : MoviesGuess.wrong(film)
        apply(guess, round: round)
    }

    private func apply(_ guess: MoviesGuess, round: MoviesRound) {
        switch guess {
        case .correct:
            win(round)
        case let .nearMiss(reason):
            let text = "\(capitalizedFirst(reason)). Sem custo."
            feedback = Feedback(text: text, symbol: "exclamationmark.circle", isError: false)
            announce(text)
        case let .wrong(film):
            registerWrong(film, round: round)
        case .notInList:
            feedback = Feedback(
                text: "Esse título não está na lista. Escolha uma sugestão.",
                symbol: "magnifyingglass",
                isError: false
            )
            announce("Esse título não está na lista. Escolha uma sugestão.")
        }
    }

    private func registerWrong(_ film: MoviesFilm, round: MoviesRound) {
        guard !triedIDs.contains(film.id) else {
            feedback = Feedback(
                text: "Esse título já foi tentado. Escolha outro.",
                symbol: "magnifyingglass",
                isError: false
            )
            announce("Esse título já foi tentado. Escolha outro.")
            return
        }
        triedIDs.insert(film.id)
        wrongGuesses += 1
        draft = ""
        DSHaptics.error()
        if wrongGuesses >= MoviesEngine.wrongGuessLimit {
            lose(round)
            return
        }
        let left = MoviesEngine.wrongGuessLimit - wrongGuesses
        let remaining = left == 1 ? "Resta 1 tentativa." : "Restam \(left) tentativas."
        let text = "Não é esse. −\(MoviesEngine.wrongGuessCost) pontos. \(remaining)"
        feedback = Feedback(text: text, symbol: "xmark.circle.fill", isError: true)
        announce(text)
    }

    private func win(_ round: MoviesRound) {
        roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: true)
        totalScore += roundPoints
        correctCount += 1
        outcome = .correct
        feedback = nil
        phase = .revealed
        DSHaptics.success()
        announce("Certo. \(roundPoints) pontos.")
        recordRound(round.film, correct: true)
        narrate(.correct, canonical: canonicalLine(round.film))
    }

    private func lose(_ round: MoviesRound) {
        roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: false)
        outcome = .lostOnThirdError
        feedback = nil
        phase = .revealed
        announce("Errado. Era \(round.film.nome). Rodada encerrada.")
        recordRound(round.film, correct: false)
        narrate(.lostOnThirdError, canonical: canonicalLine(round.film))
    }

    private func skip() {
        guard phase == .playing, let round = currentRound else {
            return
        }
        roundPoints = SubGameScoring.roundScore(penalty: currentPenalty, correct: false)
        outcome = .skipped
        feedback = nil
        phase = .revealed
        announce("Rodada pulada. Era \(round.film.nome).")
        recordRound(round.film, correct: false)
        narrate(.skipped, canonical: canonicalLine(round.film))
    }

    private func revealLine() {
        guard phase == .playing, revealedLines < MoviesEngine.clueLineCount else {
            return
        }
        revealedLines += 1
        DSHaptics.hint()
        announce("Nova pista. −\(MoviesEngine.extraLineCost) pontos.")
    }

    private func revealGenre() {
        guard phase == .playing, !genreShown else {
            return
        }
        genreShown = true
        DSHaptics.hint()
        announce("Gênero revelado. −\(MoviesEngine.genreCost) pontos.")
    }

    private func revealDecade() {
        guard phase == .playing, !decadeShown else {
            return
        }
        decadeShown = true
        DSHaptics.hint()
        announce("Década revelada. −\(MoviesEngine.decadeCost) pontos.")
    }

    /// Progresso por rodada: alimenta conquistas, missões e a revisão de erros. No filme do dia também marca o dia concluído.
    private func recordRound(_ film: MoviesFilm, correct: Bool) {
        roundResults.append(MoviesRoundResult(points: roundPoints, correct: correct))
        ProgressHub.shared.record(ProgressEvent.roundFinished(
            kind: .movies,
            itemID: film.id,
            correct: correct,
            score: roundPoints,
            usedHints: hintsUsed
        ))
        if daily {
            ProgressHub.shared.record(ProgressEvent.dailyCompleted(kind: .movies))
        }
    }

    /// Grava a partida uma vez: no fim, ou ao sair com pelo menos uma rodada resolvida.
    private func recordMatch() {
        guard !matchRecorded else {
            return
        }
        let summary = MoviesEngine.partialSummary(results: roundResults)
        guard summary.roundsResolved > 0 else {
            return
        }
        matchRecorded = true
        // Uma jogada por partida. "Acerto" da partida = 50% ou mais do máximo, igual ao Qual bandeira?.
        SubGameStats.shared.record(kind: .movies, score: summary.score, correct: summary.score * 2 >= summary.max)
        ProgressHub.shared.record(ProgressEvent.gameFinished(kind: .movies, score: summary.score, maxScore: summary.max))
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

    private func start() {
        if daily {
            startDaily()
        } else {
            startMatch()
        }
    }

    private func startMatch() {
        do {
            let loaded = try MoviesCatalog.load(override: ContentPack.url(for: MoviesCatalog.fileName))
            let match = MoviesEngine.makeMatch(from: loaded)
            guard match.count == MoviesEngine.roundCount else {
                phase = .failed
                return
            }
            begin(catalog: loaded, rounds: match)
        } catch {
            phase = .failed
        }
    }

    /// Filme do dia: marca o dia ao começar, então sair no meio não libera outra tentativa.
    private func startDaily() {
        guard !MoviesDailyStore.hasPlayed() else {
            phase = .alreadyPlayed
            return
        }
        do {
            let loaded = try MoviesCatalog.load(override: ContentPack.url(for: MoviesCatalog.fileName))
            guard let film = MoviesEngine.dailyFilm(from: loaded) else {
                phase = .failed
                return
            }
            MoviesDailyStore.markPlayed()
            begin(catalog: loaded, rounds: [MoviesEngine.dailyRound(for: film)])
        } catch {
            phase = .failed
        }
    }

    private func begin(catalog loaded: [MoviesFilm], rounds match: [MoviesRound]) {
        catalog = loaded
        rounds = match
        index = 0
        totalScore = 0
        correctCount = 0
        roundResults = []
        matchRecorded = false
        roundToken += 1
        resetRound()
        phase = .playing
    }

    private func resetRound() {
        draft = ""
        wrongGuesses = 0
        triedIDs = []
        revealedLines = 1
        genreShown = false
        decadeShown = false
        feedback = nil
        outcome = nil
        roundPoints = 0
        narratorLine = ""
    }

    /// Texto canônico do narrador, usado na hora e como reserva da IA.
    private func canonicalLine(_ film: MoviesFilm) -> String {
        "Lançado em \(String(film.extras.ano))."
    }

    /// Mostra o texto canônico já; a frase da IA só substitui se chegar nesta rodada.
    private func narrate(_ result: Outcome, canonical: String) {
        narratorLine = canonical
        let token = roundToken
        Task { @MainActor in
            let line: String
            switch result {
            case .correct:
                line = await SubGameNarrator.line(kind: .movies, event: .correct, fallback: canonical)
            case .lostOnThirdError, .skipped:
                // O narrador não tem evento de pulo: pular conta como erro na rodada.
                line = await SubGameNarrator.line(kind: .movies, event: .wrong, fallback: canonical)
            }
            guard token == roundToken else {
                return
            }
            narratorLine = line
        }
    }

    private func capitalizedFirst(_ text: String) -> String {
        text.prefix(1).uppercased() + String(text.dropFirst())
    }

    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

/// Altura da barra inferior fixa, lida por `onPreferenceChange` (iOS 17 não tem `onGeometryChange`).
private struct MoviesBottomBarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
