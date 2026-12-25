import SwiftUI

/// Cor sólida a partir de RGB hexadecimal (0xRRGGBB). Usada só para acentos de ícone, com contraste de ícone (3:1 ou mais) sobre branco.
private func calmHex(_ value: UInt32) -> Color {
    Color(
        red: Double((value >> 16) & 0xFF) / 255,
        green: Double((value >> 8) & 0xFF) / 255,
        blue: Double(value & 0xFF) / 255
    )
}

/// Acento de cada categoria. Aparece só no ícone; o cartão fica neutro. Vermelho e verde ficam reservados ao impostor e ao sucesso.
private extension Category {
    var cardAccent: Color {
        switch self {
        case .creators, .internationalMusic, .all: DS.Color.brandPurple
        case .kpop, .fashion: calmHex(0xA33F8F)
        case .football, .otherSports: calmHex(0x0F766E)
        case .artists, .tvBrazil: calmHex(0xB45309)
        case .politicians, .cinema: calmHex(0x4F46E5)
        case .history, .animals: calmHex(0x92622B)
        case .world: calmHex(0x5B4B8A)
        case .technology: calmHex(0x475569)
        }
    }
}

/// Ícone de categoria ou modo: tile suave com o símbolo na cor de acento. É o único lugar com cor de acento no cartão.
private struct CardIconTile: View {
    let symbol: String
    let accent: Color
    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 46

    var body: some View {
        Image(systemName: symbol)
            .dsSymbolStyle(.title3)
            .foregroundStyle(accent)
            .frame(width: side, height: side)
            .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct CategoryView: View {
    private let base = KnowledgeStore.shared.base
    @EnvironmentObject private var progress: ProgressStore
    let onSelect: (Category) -> Void
    var onSpy: (() -> Void)? = nil
    var onGeo: (() -> Void)? = nil
    var onFlags: (() -> Void)? = nil
    var onHangman: (() -> Void)? = nil
    var onMovies: (() -> Void)? = nil
    var onBrands: (() -> Void)? = nil

    private var categories: [Category] {
        Category.allCases.filter { $0 != .all && count(for: $0) >= 12 }
    }

    private var hasOtherModes: Bool {
        onSpy != nil || onGeo != nil || onFlags != nil || onHangman != nil || onMovies != nil || onBrands != nil
    }

    var body: some View {
        NavigationStack {
            DSLightCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        intro
                        if hasOtherModes {
                            otherModes
                        }
                        categoriesSection
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel("Escolha seu universo", color: DS.Color.brandPurple)
            Text("Quem está na sua cabeça?")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DesignSystem.Palette.lightInk)
                .accessibilityAddTraits(.isHeader)
            Text("Categorias menores deixam minhas pistas mais certeiras.")
                .font(.subheadline)
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
        }
    }

    @ViewBuilder private var otherModes: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModeSectionHeader(title: "Outros modos")
            if let onSpy {
                GameModeCard(kind: .spy, identifier: "mode.spy", action: onSpy)
                    .modeEntrance(delay: 0.04)
            }
            if let onGeo {
                GameModeCard(kind: .geo, identifier: "mode.geo", action: onGeo)
                    .modeEntrance(delay: 0.1)
            }
            if let onFlags {
                GameModeCard(kind: .flags, identifier: "mode.flags", action: onFlags)
                    .modeEntrance(delay: 0.16)
            }
            if let onHangman {
                GameModeCard(kind: .hangman, identifier: "mode.hangman", action: onHangman)
                    .modeEntrance(delay: 0.22)
            }
            if let onMovies {
                GameModeCard(kind: .movies, identifier: "mode.movies", action: onMovies)
                    .modeEntrance(delay: 0.28)
            }
            if let onBrands {
                GameModeCard(kind: .brands, identifier: "mode.brands", action: onBrands)
                    .modeEntrance(delay: 0.34)
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModeSectionHeader(title: "Categorias")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(categories) { category in
                    Button { onSelect(category) } label: {
                        CategoryCard(
                            category: category,
                            count: count(for: category),
                            discovered: discoveredCount(for: category)
                        )
                    }
                    .buttonStyle(AnswerButtonStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(category.rawValue), \(count(for: category)) personalidades")
                    .accessibilityValue("\(discoveredCount(for: category)) descobertas")
                    .accessibilityHint("Inicia uma partida")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier("category.\(category.rawValue)")
                }
            }
            FreeModeCard(count: base.pool(for: .all).people.count) { onSelect(.all) }
        }
    }

    private func count(for category: Category) -> Int {
        base.people.filter { $0.categories.contains(category) }.count
    }

    private func discoveredCount(for category: Category) -> Int {
        base.people.filter { $0.categories.contains(category) && progress.discoveredPersonIDs.contains($0.id) }.count
    }
}

/// Modo livre: todas as personalidades, em destaque abaixo das categorias.
private struct FreeModeCard: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DS.Space.m) {
                CardIconTile(symbol: Category.all.symbol, accent: DS.Color.brandPurple)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Modo livre")
                        .font(.headline)
                        .foregroundStyle(DesignSystem.Palette.lightInk)
                    Text("Todas as \(count) personalidades")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                }
                Spacer(minLength: DS.Space.s)
                Image(systemName: "arrow.right.circle.fill")
                    .dsSymbolStyle(.title3)
                    .foregroundStyle(DS.Color.brandPurple)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard(dark: false, padding: 16)
        }
        .buttonStyle(AnswerButtonStyle())
        .accessibilityIdentifier("category.all")
    }
}

/// Cartão de categoria: superfície neutra, acento só no ícone, nome, contagem e uma barra fina de progresso.
private struct CategoryCard: View {
    let category: Category
    let count: Int
    let discovered: Int

    private var fraction: Double {
        count > 0 ? min(1, Double(discovered) / Double(count)) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                CardIconTile(symbol: category.symbol, accent: category.cardAccent)
                Text(category.rawValue)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("\(count) personalidades")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                CategoryProgressBar(fraction: fraction)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .dsCard(dark: false, padding: 14)
    }
}

/// Barra fina de progresso: trilha lilás e preenchimento roxo da marca.
private struct CategoryProgressBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(DS.Color.brandPurple.opacity(0.14))
                Capsule()
                    .fill(DS.Color.brandPurple)
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

/// Os modos de jogo. Textos e cores ficam aqui para a Home e a aba Jogar não divergirem.
enum GameModeKind {
    case classic, spy, geo, flags, hangman, movies, brands

    var title: String {
        switch self {
        case .classic: "Quem Sou Eu?"
        case .spy: "Quem é o Impostor?"
        case .geo: "Onde Estou?"
        case .flags: "Qual bandeira?"
        case .hangman: "Forca Brasileira"
        case .movies: "Qual o filme?"
        case .brands: "Qual é a marca?"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: "Quem é a pessoa ou personagem?"
        case .spy: "Quem está mentindo?"
        case .geo: "Qual é o país ou cidade?"
        case .flags: "Reconheça o país pela bandeira."
        case .hangman: "Adivinhe a palavra letra por letra."
        case .movies: "Adivinhe o título pelos emojis."
        case .brands: "Descubra a marca pelas pistas."
        }
    }

    var symbol: String {
        switch self {
        case .classic: "person.fill.questionmark"
        case .spy: "eye.slash.fill"
        case .geo: "globe.americas.fill"
        case .flags: "flag.fill"
        case .hangman: "textformat.abc"
        case .movies: "film.fill"
        case .brands: "tag.fill"
        }
    }

    /// Acento do ícone. Vermelho fica só com o impostor, que é acusação. Verde fica reservado ao sucesso.
    var accent: Color {
        switch self {
        case .classic: DS.Color.brandPurple
        case .spy: calmHex(0xC2413B)
        case .geo: calmHex(0x0F766E)
        case .flags: calmHex(0x2563EB)
        case .hangman: calmHex(0xB45309)
        case .movies: calmHex(0xBE185D)
        case .brands: calmHex(0x0E7490)
        }
    }

    /// "Novo" marca os modos recém-lançados.
    var badge: String? { self == .classic ? nil : "Novo" }

    var accessibilityLabel: String {
        var label = "\(title), \(subtitle)"
        if let badge { label = "\(badge): \(label)" }
        return label
    }
}

/// Cartão de modo: ícone em tile com o acento do modo, título, uma linha de descrição e um toque de pressão.
struct GameModeCard: View {
    let kind: GameModeKind
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GameModeCardContent(kind: kind)
        }
        .buttonStyle(AnswerButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.accessibilityLabel)
        .accessibilityHint("Inicia uma partida")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(identifier)
    }
}

private struct GameModeCardContent: View {
    let kind: GameModeKind

    var body: some View {
        HStack(spacing: DS.Space.m) {
            CardIconTile(symbol: kind.symbol, accent: kind.accent)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                HStack(spacing: DS.Space.s) {
                    Text(kind.title)
                        .font(.headline)
                        .foregroundStyle(DesignSystem.Palette.lightInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if let badge = kind.badge {
                        GameModeBadge(text: badge)
                    }
                }
                Text(kind.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .dsSymbolStyle(.subheadline)
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: false, padding: 16)
    }
}

private struct GameModeBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(DS.Color.textOnLime)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(DS.Color.accentLime, in: Capsule())
    }
}

/// Título de seção reconhecido pelo VoiceOver como cabeçalho.
struct ModeSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(DesignSystem.Palette.lightInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// Entrada suave (surgir e subir um pouco), escalonada por `delay`. Com Reduzir movimento, aparece direto.
    func modeEntrance(delay: Double = 0) -> some View {
        modifier(ModeEntranceModifier(delay: delay))
    }
}

private struct ModeEntranceModifier: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false

    func body(content: Content) -> some View {
        let hidden = !isShown && !reduceMotion
        return content
            .opacity(hidden ? 0 : 1)
            .offset(y: hidden ? 12 : 0)
            .onAppear {
                guard !isShown else { return }
                if reduceMotion {
                    isShown = true
                } else {
                    withAnimation(.snappy(duration: 0.45).delay(delay)) { isShown = true }
                }
            }
    }
}

private enum GamePhase {
    case loading
    case asking
    case confirming(Person)
    case won(Person)
    case lost(Person?)
    case unavailable
}

/// Resposta dada com as próprias palavras e entendida pela IA. A nota "Entendi" some quando outra resposta vem depois.
private struct WordsReading: Equatable {
    let questionID: String
    let answer: Answer
}

/// Traduz a leitura da IA para a resposta de botão correspondente.
private extension Answer {
    init(_ reading: AIAnswer) {
        switch reading {
        case .yes: self = .yes
        case .probablyYes: self = .probablyYes
        case .unknown: self = .unknown
        case .probablyNo: self = .probablyNo
        case .no: self = .no
        }
    }
}

struct GameView: View {
    let category: Category
    let playAnotherCategory: () -> Void
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var engine: GameEngine
    @State private var question: Question?
    @State private var questionNumber = 0
    @State private var phase = GamePhase.loading
    @State private var answers: [RecordedAnswer] = []
    @State private var rejectedPersonIDs: [String] = []
    @State private var didLoad = false
    @State private var completed = false
    @State private var isTransitioning = false
    @State private var showingHelp = false
    @State private var successFeedback = 0
    @State private var failureFeedback = 0
    @State private var wordsReading: WordsReading?

    init(category: Category, playAnotherCategory: @escaping () -> Void) {
        self.category = category
        self.playAnotherCategory = playAnotherCategory
        let pool = KnowledgeStore.shared.base.pool(for: category)
        _engine = State(initialValue: GameEngine(people: pool.people, questions: pool.questions))
    }

    private var questionLimit: Int {
        GuessPolicy.effectiveQuestionLimit(
            availableAttributes: engine.availableAttributes,
            rejectedGuesses: rejectedPersonIDs.count,
            unknownAnswers: answers.filter { $0.answer == .unknown }.count,
            confidence: engine.confidence
        )
    }

    /// Troca de pergunta como uma pilha de cartões: a nova entra por baixo, um pouco menor, e a antiga desvanece.
    private var questionTransition: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .scale(scale: 0.94).combined(with: .opacity).combined(with: .offset(y: 16)),
            removal: .scale(scale: 0.98).combined(with: .opacity)
        )
    }

    /// Duração máxima de 280 ms na troca de pergunta. Com Reduzir movimento, a troca é instantânea.
    private var questionAnimation: Animation? {
        reduceMotion ? nil : DS.Motion.screen
    }

    var body: some View {
        ZStack {
            DesignSystem.Gradient.primary.ignoresSafeArea()
            Circle().fill(DS.Color.accentLime.opacity(0.13)).frame(width: 340).blur(radius: 50).offset(x: 180, y: -320)

            ScrollView {
                VStack(spacing: 18) {
                    header
                    if let error = KnowledgeStore.shared.loadError {
                        Text(error.localizedDescription).foregroundStyle(.white).multilineTextAlignment(.center).padding()
                    } else {
                        content.transaction { transaction in
                            // Em confirming, o card de pergunta sai sem animação: o VoiceOver não lê o card antigo.
                            if case .confirming = phase { transaction.animation = nil }
                        }
                    }
                }
                .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                .padding(18)
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear(perform: loadRound)
        .sensoryFeedback(.success, trigger: successFeedback)
        .sensoryFeedback(.warning, trigger: failureFeedback)
        .sheet(isPresented: $showingHelp) { GameHelpView() }
        .interactiveDismissDisabled(!completed && !answers.isEmpty)
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    persistRound()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .dsSymbolStyle(.headline)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Sair e salvar partida")
                Spacer()
                VStack(spacing: 2) {
                    Text(category.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .opacity(0.92)
                    Text("Pergunta \(max(1, questionNumber + 1))")
                        .font(.headline.monospacedDigit())
                }
                Spacer()
                Button { showingHelp = true } label: {
                    Image(systemName: "questionmark")
                        .dsSymbolStyle(.headline)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Como jogar")
            }
            .foregroundStyle(.white)

            ProgressView(value: Double(questionNumber), total: Double(max(questionLimit, 1)))
                .tint(DS.Color.accentLime)
                .accessibilityLabel("Progresso da investigação")
                .accessibilityValue("\(questionNumber) perguntas respondidas")
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .loading:
            ProgressView("Organizando as pistas…").tint(DS.Color.accentLime).foregroundStyle(.white).padding(50)
        case .asking:
            if let question {
                QuestionCard(question: question, answer: { respond($0, to: question) }, interpretWords: wordsInterpreter(for: question))
                    .id(question.id)
                    .transition(questionTransition)
                if let reading = wordsReading, reading.questionID == answers.last?.questionID {
                    Label("Entendi: \(reading.answer.rawValue)", systemImage: "text.bubble.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("game.understood")
                }
                if !answers.isEmpty {
                    Button(action: undoLastAnswer) {
                        Label("Desfazer última resposta", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 18)
                            .frame(minHeight: 44)
                            .background(.white.opacity(0.16), in: Capsule())
                    }
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("game.undo")
                    .accessibilityHint("Volta para a pergunta anterior para corrigir a resposta")
                }
                Text("Não existe resposta errada. Use “Não sei” quando tiver dúvida.")
                    .foregroundStyle(.white.opacity(0.92)).font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
            } else {
                ProgressView("Organizando as pistas…").tint(DS.Color.accentLime).foregroundStyle(.white).padding(50)
            }
        case .confirming(let person):
            ResultCard(person: person, questions: questionNumber, mode: .confirmation, confirm: confirmGuess, reject: { reject(person) }, playAgain: resetRound, otherCategory: playAnotherCategory)
        case .won(let person):
            ResultCard(person: person, questions: questionNumber, mode: .won, confirm: nil, reject: nil, playAgain: resetRound, otherCategory: playAnotherCategory)
        case .lost(let person):
            ResultCard(person: person, questions: questionNumber, mode: .lost, confirm: nil, reject: nil, playAgain: resetRound, otherCategory: playAnotherCategory)
        case .unavailable:
            UnavailableCard(dismiss: playAnotherCategory)
        }
    }

    private func loadRound() {
        guard !didLoad else { return }
        didLoad = true
        if let saved = progress.interruptedRound,
           saved.category == category,
           !saved.answers.isEmpty,
           isRoundStillValid(saved) {
            answers = saved.answers
            rejectedPersonIDs = saved.rejectedPersonIDs
            questionNumber = saved.answers.count
            engine.restore(saved.answers)
            for personID in saved.rejectedPersonIDs {
                if let person = engine.people.first(where: { $0.id == personID }) { engine.reject(person) }
            }
            if questionNumber >= questionLimit || shouldPresentGuess {
                presentBestGuess()
                return
            }
        }
        advance()
    }

    private var shouldPresentGuess: Bool {
        guard questionNumber >= GuessPolicy.minimumAnswersBeforeGuess else { return false }
        return engine.confidence >= GuessPolicy.confidenceThreshold
            && engine.margin >= GuessPolicy.marginThreshold
    }

    private func isRoundStillValid(_ saved: InterruptedRoundSummary) -> Bool {
        if let fingerprint = saved.knowledgeFingerprint, !fingerprint.isEmpty {
            guard fingerprint == KnowledgeStore.shared.fingerprint else { return false }
        }
        guard saved.updatedAt.addingTimeInterval(7 * 86_400) > Date() else { return false }
        return true
    }

    private func respond(_ answer: Answer, to question: Question) {
        guard !completed, !isTransitioning else { return }
        guard case .asking = phase else { return }
        guard self.question?.id == question.id else { return }
        isTransitioning = true
        engine.apply(answer, to: question)
        answers.append(RecordedAnswer(questionID: question.id, answer: answer))
        questionNumber = answers.count
        if questionNumber >= questionLimit || shouldPresentGuess {
            presentBestGuess()
        } else {
            withAnimation(questionAnimation) { advance() }
        }
        // Salva depois da transição: a pergunta respondida não pode ficar como atual.
        persistRound()
        isTransitioning = false
    }

    /// Com a IA ligada, devolve o interpretador de respostas livres desta pergunta. Sem IA, nil: a tela fica como antes.
    private func wordsInterpreter(for question: Question) -> ((String) async -> Bool)? {
        guard GameAI.shared.isAvailable else { return nil }
        return { reply in await self.answerInWords(reply, to: question) }
    }

    /// Entende a resposta em palavras e a aplica pelo mesmo caminho do botão correspondente.
    /// Devolve false quando a IA não entendeu ou a pergunta já mudou.
    @MainActor
    private func answerInWords(_ reply: String, to question: Question) async -> Bool {
        guard let reading = await GameAI.shared.interpretAnswer(question: question.text, reply: reply) else {
            return false
        }
        guard !completed, !isTransitioning, self.question?.id == question.id else { return false }
        guard case .asking = phase else { return false }
        let answer = Answer(reading)
        wordsReading = WordsReading(questionID: question.id, answer: answer)
        AccessibilityNotification.Announcement("Entendi: \(answer.rawValue)").post()
        respond(answer, to: question)
        return true
    }

    private func undoLastAnswer() {
        guard !completed, !isTransitioning else { return }
        guard case .asking = phase, let last = answers.popLast() else { return }
        engine = engine.replaying(answers, rejectedPersonIDs: rejectedPersonIDs)
        questionNumber = answers.count
        if let previous = engine.questions.first(where: { $0.id == last.questionID }) {
            engine.markAsked(previous)
            withAnimation(questionAnimation) { question = previous }
        } else {
            advance()
        }
        if answers.isEmpty {
            progress.clearInterruptedRound()
        } else {
            persistRound()
        }
    }

    private func advance() {
        guard !engine.people.isEmpty, questionLimit > 0 else { phase = .unavailable; return }
        // O orçamento limita perguntas, não palpites: sem perguntas restantes, oferece o próximo candidato.
        if questionNumber >= questionLimit {
            presentBestGuess()
            return
        }
        question = engine.nextQuestion()
        if question == nil { presentBestGuess() } else { phase = .asking }
    }

    private func presentBestGuess() {
        question = nil
        // Always offer the leading character while any candidate remains: the game must not give up silently.
        guard let guess = engine.bestGuess else {
            finishLoss(person: nil)
            return
        }
        phase = .confirming(guess)
    }

    private func confirmGuess() {
        guard !completed else { return }
        guard case .confirming(let person) = phase else { return }
        completed = true
        progress.recordWin(questions: questionNumber, category: category, discoveredPersonID: person.id)
        successFeedback += 1
        phase = .won(person)
    }

    private func reject(_ person: Person) {
        guard !completed else { return }
        guard case .confirming = phase else { return }
        guard !rejectedPersonIDs.contains(person.id) else { return }
        engine.reject(person)
        rejectedPersonIDs.append(person.id)
        persistRound()
        // Só encerra quando as rejeições acabam ou não sobra candidato. O limite de perguntas não encerra o jogo.
        if rejectedPersonIDs.count >= GuessPolicy.maximumRejectedGuesses || engine.bestGuess == nil {
            finishLoss(person: engine.bestGuess)
        } else {
            phase = .asking
            advance()
        }
    }

    private func finishLoss(person: Person?) {
        question = nil
        guard !completed else { return }
        completed = true
        progress.recordLoss(questions: questionNumber, category: category)
        failureFeedback += 1
        phase = .lost(person)
    }

    private func persistRound() {
        guard !completed, !answers.isEmpty else { return }
        // Fora de `.asking` não há pergunta em aberto: nunca salva uma pergunta já respondida.
        var openQuestionID: String?
        if case .asking = phase { openQuestionID = question?.id }
        progress.saveInterruptedRound(InterruptedRoundSummary(
            category: category,
            questionsAnswered: answers.count,
            currentQuestionID: openQuestionID,
            bestGuessPersonID: engine.bestGuess?.id,
            answers: answers,
            rejectedPersonIDs: rejectedPersonIDs,
            knowledgeFingerprint: KnowledgeStore.shared.fingerprint
        ))
    }

    private func resetRound() {
        let pool = KnowledgeStore.shared.base.pool(for: category)
        engine = GameEngine(people: pool.people, questions: pool.questions)
        answers = []
        rejectedPersonIDs = []
        questionNumber = 0
        completed = false
        phase = .asking
        progress.clearInterruptedRound()
        advance()
    }
}

private struct QuestionCard: View {
    let question: Question
    let answer: (Answer) -> Void
    /// Nil com a IA desligada: o campo de palavras não aparece e a tela fica como antes.
    let interpretWords: ((String) async -> Bool)?

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: DS.Space.xl) {
            Image(DesignSystem.Asset.hintIdea.rawValue)
                .resizable().scaledToFit().frame(height: 104).accessibilityHidden(true)
            Text(question.text)
                .font(.system(.title, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Palette.lightInk)
                .padding(.horizontal, 6)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("question.\(question.attribute)")

            LazyVGrid(columns: columns, spacing: 10) {
                AnswerButton(title: "Sim", symbol: "checkmark", tint: DS.Color.accentLime.opacity(0.62)) { answer(.yes) }
                AnswerButton(title: "Provavelmente", symbol: "hand.thumbsup.fill", tint: DS.Color.accentLime.opacity(0.26)) { answer(.probablyYes) }
                AnswerButton(title: "Não sei", symbol: "questionmark", tint: DS.Color.canvasLight) { answer(.unknown) }
                AnswerButton(title: "Acho que não", symbol: "hand.thumbsdown.fill", tint: DS.Color.accentCoral.opacity(0.16)) { answer(.probablyNo) }
            }
            Button { answer(.no) } label: {
                Label("Não", systemImage: "xmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Color.textOnLime)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(DS.Color.accentCoral.opacity(0.26), in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
            }
            .buttonStyle(AnswerButtonStyle())
            if let interpretWords {
                WordsAnswerField(interpret: interpretWords)
                    .id(question.id)
            }
        }
        .dsGameCard()
    }
}

/// Campo "Responder com suas palavras". A IA lê a frase; a resposta segue o mesmo caminho dos botões.
private struct WordsAnswerField: View {
    let interpret: (String) async -> Bool
    @State private var draft = ""
    @State private var isWaiting = false
    @State private var notice: String?

    private var canSubmit: Bool {
        !isWaiting && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                TextField("Responder com suas palavras", text: $draft)
                    .disabled(isWaiting)
                    .submitLabel(.send)
                    .onSubmit(submit)
                    .accessibilityIdentifier("game.words")
                submitControl
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(DS.Color.canvasLight, in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))

            if let notice {
                Text(notice)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                    .accessibilityIdentifier("game.words.notice")
            }
        }
        .onChange(of: draft) { _, _ in
            notice = nil
        }
    }

    @ViewBuilder private var submitControl: some View {
        if isWaiting {
            ProgressView()
                .frame(width: 44, height: 44)
                .accessibilityLabel("Entendendo sua resposta")
        } else {
            Button(action: submit) {
                Image(systemName: "paperplane.fill")
                    .dsSymbolStyle(.headline)
                    .foregroundStyle(DS.Color.textOnLime)
                    .frame(width: 44, height: 44)
                    .background(DS.Color.accentLime, in: Circle())
            }
            .disabled(!canSubmit)
            .accessibilityLabel("Enviar resposta")
        }
    }

    private func submit() {
        let reply = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty, !isWaiting else { return }
        isWaiting = true
        notice = nil
        Task { @MainActor in
            let applied = await interpret(reply)
            isWaiting = false
            if applied {
                draft = ""
            } else {
                let message = "Não entendi, toque numa das opções"
                notice = message
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }
}

/// Opção de resposta: tile com cor suave por significado. O texto é sempre escuro (sobre lima ou tom claro).
private struct AnswerButton: View {
    let title: String
    let symbol: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: DS.Space.s) {
                Image(systemName: symbol)
                    .dsSymbolStyle(.title3)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(DS.Color.textOnLime)
            .frame(maxWidth: .infinity, minHeight: 72)
            .padding(.horizontal, 8)
            .background(tint, in: RoundedRectangle(cornerRadius: DS.Radius.button, style: .continuous))
        }
        .buttonStyle(AnswerButtonStyle())
    }
}

private enum ResultMode: Hashable { case confirmation, won, lost }

private struct ResultCard: View {
    let person: Person?
    let questions: Int
    let mode: ResultMode
    let confirm: (() -> Void)?
    let reject: (() -> Void)?
    let playAgain: () -> Void
    let otherCategory: () -> Void

    var body: some View {
        VStack(spacing: 17) {
            Image(assetName).resizable().scaledToFit().frame(height: mode == .confirmation ? 76 : 96).accessibilityHidden(true)
            Text(title)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DesignSystem.Palette.lightInk)
            if let person {
                CharacterPortrait(person: person)
                Text(person.name)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                Text("\(person.country) • \(person.profession)")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
            }
            Text(message)
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Palette.lightInk)

            if let curiosity = curiosityText {
                CuriosityCard(text: curiosity)
            }

            if let confirm {
                Button("Acertou!", action: confirm).buttonStyle(DSPrimaryButtonStyle())
                if let reject {
                    Button("Não foi dessa vez", action: reject).buttonStyle(DSGhostButtonStyle(dark: false))
                }
            } else {
                if mode == .won, let person {
                    HStack(spacing: DS.Space.s) {
                        DSChip("\(questions) pistas", systemImage: "questionmark.circle.fill", tint: DS.Color.brandPurple)
                        DSChip("+20 moedas", systemImage: "sparkles", tint: DS.Color.brandPurple)
                    }

                    ShareLink(item: "A Princesa Detetive descobriu \(person.name) em \(questions) pistas no Quem Sou Eu? Adivinha!") {
                        Label("Compartilhar resultado", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(DSGhostButtonStyle(dark: false))
                }
                Button("Jogar novamente", action: playAgain).buttonStyle(DSPrimaryButtonStyle())
                Button("Escolher outra categoria", action: otherCategory)
                    .buttonStyle(DSGhostButtonStyle(dark: false))
            }
        }
        .dsGameCard()
        .onAppear {
            // Uma chamada quando o resultado de acerto aparece. O ReviewPrompter aplica as regras de frequência.
            guard mode == .won else { return }
            _ = ReviewPrompter.maybeRequest()
        }
    }

    /// Só aparece no acerto. Sem fato verificado para o personagem, nenhum cartão.
    private var curiosityText: String? {
        guard mode == .won, let person else { return nil }
        return CuriosityStore.fact(forCharacterID: person.id)
    }

    private var assetName: String {
        switch mode {
        case .confirmation: DesignSystem.Asset.hintIdea.rawValue
        case .won: DesignSystem.Asset.feedbackSuccess.rawValue
        case .lost: DesignSystem.Asset.feedbackError.rawValue
        }
    }
    private var title: String { switch mode { case .confirmation: "Já tenho um palpite!"; case .won: "ACERTEI!"; case .lost: "Quase!" } }
    private var message: String {
        switch mode {
        case .confirmation: person?.categories.contains(.animals) == true ? "É esse animal?" : "É essa pessoa?"
        case .won: "Descobri em \(questions) pistas. Essa investigação entrou para sua coleção."
        case .lost: "Cada resposta me deixa mais esperta. Vamos tentar outra vez?"
        }
    }
}

/// Cartão claro da curiosidade, abaixo da mensagem de acerto.
private struct CuriosityCard: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Label("Curiosidade", systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
            Text(text)
                .font(.body)
                .foregroundStyle(DesignSystem.Palette.lightInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: false, padding: DS.Space.m)
        .accessibilityElement(children: .combine)
    }
}

private struct UnavailableCard: View {
    let dismiss: () -> Void
    var body: some View {
        VStack(spacing: DS.Space.l) {
            Image(systemName: "person.2.slash")
                .dsSymbolStyle(.system(size: 48))
                .foregroundStyle(DS.Color.brandPurple)
            Text("Categoria em preparação")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DesignSystem.Palette.lightInk)
            Text("Ainda não há pistas suficientes para uma partida justa.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
            Button("Voltar às categorias", action: dismiss).buttonStyle(DSPrimaryButtonStyle())
        }
        .dsGameCard()
    }
}

private struct GameHelpView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            DSLightCanvas {
                ScrollView {
                    VStack(spacing: DS.Space.l) {
                        DSMascotView(size: 190)
                        Text("Como investigar")
                            .font(.system(.title, design: .rounded, weight: .bold))
                            .foregroundStyle(DesignSystem.Palette.lightInk)
                        VStack(alignment: .leading, spacing: 14) {
                            HelpRow(number: "1", text: "Pense em alguém da categoria escolhida.")
                            HelpRow(number: "2", text: "Responda com sinceridade. Não existe resposta errada.")
                            HelpRow(number: "3", text: "Use “Não sei” quando estiver em dúvida.")
                            HelpRow(number: "4", text: "Respondeu errado? Toque em “Desfazer última resposta”.")
                            HelpRow(number: "5", text: "Espere o palpite da Princesa Detetive.")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .dsCard(dark: false)
                        VStack(alignment: .leading, spacing: DS.Space.m) {
                            Text("Outros modos")
                                .font(.headline)
                                .foregroundStyle(DesignSystem.Palette.lightInk)
                                .accessibilityAddTraits(.isHeader)
                            HelpModeRow(
                                symbol: GameModeKind.flags.symbol,
                                accent: GameModeKind.flags.accent,
                                title: GameModeKind.flags.title,
                                text: "Veja a bandeira e escolha o país entre 4 opções. Há 3 dicas para ajudar."
                            )
                            HelpModeRow(
                                symbol: GameModeKind.hangman.symbol,
                                accent: GameModeKind.hangman.accent,
                                title: GameModeKind.hangman.title,
                                text: "Adivinhe a palavra letra por letra. Seis erros e a forca cai. Só para um jogador."
                            )
                            HelpModeRow(
                                symbol: GameModeKind.movies.symbol,
                                accent: GameModeKind.movies.accent,
                                title: GameModeKind.movies.title,
                                text: "Adivinhe o título pelos emojis. Digite ou escolha uma sugestão."
                            )
                            HelpModeRow(
                                symbol: GameModeKind.brands.symbol,
                                accent: GameModeKind.brands.accent,
                                title: GameModeKind.brands.title,
                                text: "Descubra a marca pelas pistas. Cada pista extra custa pontos."
                            )
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .dsCard(dark: false)
                        Button("Continuar jogando") { dismiss() }.buttonStyle(DSPrimaryButtonStyle())
                    }
                    .padding(22)
                }
            }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fechar") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

/// Linha de modo na sheet de ajuda: ícone em tile com o acento do modo, nome em negrito e uma frase.
private struct HelpModeRow: View {
    let symbol: String
    let accent: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: DS.Space.m) {
            CardIconTile(symbol: symbol, accent: accent)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct HelpRow: View {
    let number: String
    let text: String
    var body: some View {
        HStack(spacing: DS.Space.m) {
            Text(number)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(DS.Color.brandPurple, in: Circle())
            Text(text)
                .font(.body.weight(.medium))
                .foregroundStyle(DesignSystem.Palette.lightInk)
        }
    }
}

struct ProgressViewScreen: View {
    @EnvironmentObject private var progress: ProgressStore
    private let people = KnowledgeStore.shared.base.people

    private var discovered: [Person] {
        people.filter { progress.discoveredPersonIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            DSLightCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Sua coleção")
                            .font(.system(.title, design: .rounded, weight: .bold))
                            .foregroundStyle(DesignSystem.Palette.lightInk)
                            .accessibilityAddTraits(.isHeader)
                        HStack(spacing: 10) {
                            MetricCard(value: "\(progress.wins)", label: "acertos", color: DS.Color.brandPurple)
                            MetricCard(value: "\(progress.streak)", label: "dias", color: calmHex(0xB45309))
                            MetricCard(value: "\(progress.points)", label: "pontos", color: calmHex(0x4F46E5))
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Descobertas")
                                .font(.headline)
                                .foregroundStyle(DesignSystem.Palette.lightInk)
                            Text("\(discovered.count) de \(people.count) personalidades")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                        }

                        if discovered.isEmpty {
                            VStack(spacing: 14) {
                                Image(DesignSystem.Asset.achievementTrophy.rawValue)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 120)
                                    .accessibilityHidden(true)
                                Text("Sua primeira descoberta aparecerá aqui.")
                                    .font(.headline)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(DesignSystem.Palette.lightInk)
                            }
                            .frame(maxWidth: .infinity)
                            .dsCard(dark: false)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138))], spacing: 14) {
                                ForEach(discovered) { person in
                                    VStack(spacing: 9) {
                                        CharacterPortrait(person: person, size: 112)
                                        Text(person.name)
                                            .font(.subheadline.weight(.semibold))
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                            .foregroundStyle(DesignSystem.Palette.lightInk)
                                        Text(person.profession)
                                            .font(.subheadline)
                                            .lineLimit(1)
                                            .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .dsCard(dark: false, padding: 12)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20).frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct MetricCard: View {
    let value: String
    let label: String
    let color: Color
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title.monospacedDigit().weight(.bold))
                .foregroundStyle(color)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
        }
        .frame(maxWidth: .infinity)
        .dsCard(dark: false, padding: 12)
        .accessibilityElement(children: .combine)
    }
}

struct ProfileView: View {
    let showOnboarding: () -> Void
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—" }
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—" }

    var body: some View {
        NavigationStack {
            DSLightCanvas {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Perfil e ajustes")
                            .font(.system(.title, design: .rounded, weight: .bold))
                            .foregroundStyle(DesignSystem.Palette.lightInk)
                            .accessibilityAddTraits(.isHeader)
                        ProfileRow(icon: "questionmark.circle.fill", title: "Como jogar", subtitle: "Rever a missão da Princesa Detetive", action: showOnboarding)
                        NavigationLink { CreditsView() } label: {
                            ProfileRowLabel(icon: "photo.on.rectangle.angled", title: "Créditos das imagens", subtitle: "Autores, fontes e licenças")
                        }.buttonStyle(.plain)
                        NavigationLink { PrivacyView() } label: {
                            ProfileRowLabel(icon: "lock.shield.fill", title: "Privacidade", subtitle: "Seus dados ficam neste aparelho")
                        }.buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            Label("Jogue sem internet", systemImage: "wifi.slash")
                                .font(.headline)
                                .foregroundStyle(DesignSystem.Palette.lightInk)
                            Text("Sem cadastro, anúncios ou rastreamento. O progresso é salvo localmente.")
                                .font(.subheadline)
                                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .dsCard(dark: false)

                        SupportCard()

                        Text("Versão \(version) (\(build))")
                            .font(.subheadline)
                            .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20).frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct ProfileRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ProfileRowLabel(icon: icon, title: title, subtitle: subtitle)
        }
        .buttonStyle(AnswerButtonStyle())
    }
}

private struct ProfileRowLabel: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        HStack(spacing: 14) {
            CardIconTile(symbol: icon, accent: DS.Color.brandPurple)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Palette.lightInk)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Palette.lightInkMuted)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .dsSymbolStyle(.subheadline)
                .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: false, padding: 16)
    }
}

private struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacidade em primeiro lugar").font(.system(.title, design: .rounded, weight: .bold))
                Text("Quem Sou Eu? Adivinha não exige conta e não coleta, transmite ou vende dados pessoais. Partidas, coleção e preferências ficam somente neste aparelho.")
                Text("O aplicativo funciona offline e não utiliza publicidade nem ferramentas de rastreamento.")
            }.padding(22)
        }.navigationTitle("Privacidade").navigationBarTitleDisplayMode(.inline)
    }
}

private struct CreditManifest: Decodable {
    let items: [CreditItem]
}
private struct CreditItem: Decodable, Identifiable {
    let id: String
    let name: String
    let author: String
    let license: String
    let url: URL
    let modifications: String
}

private struct CreditsView: View {
    private var credits: [CreditItem] {
        guard let url = Bundle.main.url(forResource: "image-credits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(CreditManifest.self, from: data) else { return [] }
        return manifest.items
    }
    var body: some View {
        List {
            Section {
                ForEach(credits) { credit in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(credit.name).font(.headline)
                        Text("Autor: \(credit.author)").font(.subheadline)
                        Link("\(credit.license) • Ver fonte", destination: credit.url).font(.caption.weight(.semibold))
                        Text("Modificações: \(credit.modifications)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }.padding(.vertical, 5)
                }
            }
            Section("Fotos de lugares") {
                NavigationLink { GeoPhotoCreditsView() } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Autores e licenças das fotos").font(.headline)
                        Text("\(GeoPhotoStore.allEntries.count) fotos do modo Onde Estou?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Créditos")
        .navigationBarTitleDisplayMode(.inline)
    }
}
