import SwiftUI

struct CategoryView: View {
    private let base = KnowledgeStore.shared.base
    let onSelect: (Category) -> Void
    var onSpy: (() -> Void)? = nil
    var onGeo: (() -> Void)? = nil

    private var categories: [Category] {
        Category.allCases.filter { $0 != .all && count(for: $0) >= 12 }
    }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        intro
                        if onSpy != nil || onGeo != nil {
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
        VStack(alignment: .leading, spacing: 6) {
            Text("ESCOLHA SEU UNIVERSO")
                .font(.caption.weight(.black)).tracking(1.8)
                .foregroundStyle(DesignSystem.Palette.accent)
            Text("Quem está na sua cabeça?")
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .accessibilityAddTraits(.isHeader)
            Text("Categorias menores deixam minhas pistas mais certeiras.")
                .font(.body.weight(.medium)).foregroundStyle(.secondary)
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
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModeSectionHeader(title: "Categorias")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                    Button { onSelect(category) } label: {
                        CategoryCard(category: category, count: count(for: category))
                    }
                    .buttonStyle(AnswerButtonStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(category.rawValue), \(count(for: category)) personalidades")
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
}

/// Modo livre: todas as personalidades, em destaque abaixo das categorias.
private struct FreeModeCard: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: Category.all.symbol)
                    .font(.title2.weight(.black))
                    .foregroundStyle(DesignSystem.Palette.onBright)
                    .padding(14)
                    .background(DesignSystem.Palette.lime, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Modo livre").font(.title3.weight(.black))
                    Text("Todas as \(count) personalidades")
                        .font(.subheadline).opacity(0.92)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.right.circle.fill")
                    .font(.title2)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(DesignSystem.Gradient.primary, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: DesignSystem.Palette.violet.opacity(0.25), radius: 12, y: 7)
        }
        .buttonStyle(AnswerButtonStyle())
        .accessibilityIdentifier("category.all")
    }
}

/// Cores em RGB 0–255. Cada parada de gradiente fica com pelo menos 5.6:1 contra branco (WCAG AA com folga).
private func rgb255(_ red: Double, _ green: Double, _ blue: Double) -> Color {
    Color(red: red / 255, green: green / 255, blue: blue / 255)
}

private struct CategoryCard: View {
    let category: Category
    let count: Int

    private var colors: [Color] {
        switch category {
        case .creators: [rgb255(197, 35, 66), rgb255(100, 31, 240)]
        case .football: [rgb255(30, 117, 53), rgb255(31, 113, 128)]
        case .artists: [rgb255(135, 97, 11), rgb255(151, 88, 0)]
        case .politicians: [rgb255(88, 86, 214), rgb255(100, 31, 240)]
        case .history: [rgb255(122, 100, 71), rgb255(151, 88, 0)]
        case .world: [rgb255(0, 99, 209), rgb255(31, 110, 146)]
        case .otherSports: [rgb255(30, 117, 53), rgb255(31, 113, 128)]
        case .internationalMusic: [rgb255(197, 35, 66), rgb255(100, 31, 240)]
        case .kpop: [rgb255(197, 35, 66), rgb255(144, 68, 184)]
        case .cinema: [rgb255(88, 86, 214), rgb255(0, 99, 209)]
        case .tvBrazil: [rgb255(0, 99, 209), rgb255(144, 68, 184)]
        case .fashion: [rgb255(151, 88, 0), rgb255(197, 35, 66)]
        case .technology: [rgb255(31, 110, 146), rgb255(100, 31, 240)]
        case .animals: [rgb255(0, 116, 110), rgb255(122, 100, 71)]
        case .all: [DesignSystem.Palette.violet, DesignSystem.Palette.violetLight]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: category.symbol)
                    .font(.title2.weight(.black))
                    .padding(10)
                    .background(.white.opacity(0.18), in: Circle())
                Spacer(minLength: 8)
                Text("\(count)")
                    .font(.caption.weight(.black))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(.black.opacity(0.22), in: Capsule())
            }
            Spacer(minLength: 8)
            Text(category.rawValue)
                .font(.system(.headline, design: .rounded, weight: .black))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text("Começar investigação")
                .font(.caption.weight(.semibold)).opacity(0.92)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .padding(16)
        .background { cardBackground }
        .shadow(color: (colors.last ?? .black).opacity(0.22), radius: 12, y: 7)
    }

    /// Gradiente com um brilho suave no canto superior direito e uma borda fina.
    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return shape
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                shape.fill(RadialGradient(colors: [.white.opacity(0.16), .clear], center: .topTrailing, startRadius: 0, endRadius: 160))
            }
            .overlay {
                shape.stroke(Color.white.opacity(0.16), lineWidth: 1)
            }
    }
}

/// Os três modos de jogo. Textos e cores ficam aqui para a Home e a aba Jogar não divergirem.
enum GameModeKind {
    case classic, spy, geo

    var title: String {
        switch self {
        case .classic: "Quem Sou Eu?"
        case .spy: "Quem é o Impostor?"
        case .geo: "Onde Estou?"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: "Quem é a pessoa ou personagem?"
        case .spy: "Quem está mentindo?"
        case .geo: "Qual é o país ou cidade?"
        }
    }

    var symbol: String {
        switch self {
        case .classic: "person.fill.questionmark"
        case .spy: "eye.slash.fill"
        case .geo: "globe.americas.fill"
        }
    }

    /// Gradiente de dois tons do ícone. O tom inicial também tinge o fundo do cartão.
    var colors: [Color] {
        switch self {
        case .classic: [Color(red: 0.49, green: 0.23, blue: 0.93), DesignSystem.Palette.violet]
        case .spy: [rgb255(197, 35, 66), rgb255(144, 68, 184)]
        case .geo: [rgb255(0, 99, 209), rgb255(31, 110, 146)]
        }
    }

    /// "Novo" marca os modos recém-lançados.
    var badge: String? { self == .classic ? nil : "Novo" }

    var tint: Color { colors[0] }

    var accessibilityLabel: String {
        var label = "\(title), \(subtitle)"
        if let badge { label = "\(badge): \(label)" }
        return label
    }
}

/// Cartão de modo: ícone em círculo com gradiente, título, uma linha de descrição e um toque de pressão.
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
        HStack(spacing: 14) {
            GameModeIcon(symbol: kind.symbol, colors: kind.colors)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(kind.title)
                        .font(.headline.weight(.black))
                        .fixedSize(horizontal: false, vertical: true)
                    if let badge = kind.badge {
                        GameModeBadge(text: badge)
                    }
                }
                Text(kind.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .foregroundStyle(DesignSystem.Palette.ink)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .padding(14)
        .background { GameModeCardBackground(tint: kind.tint) }
        .shadow(color: kind.tint.opacity(0.14), radius: 14, y: 8)
    }
}

private struct GameModeIcon: View {
    let symbol: String
    let colors: [Color]
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 56

    var body: some View {
        Image(systemName: symbol)
            .font(.title2.weight(.black))
            .foregroundStyle(.white)
            .frame(width: diameter, height: diameter)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
            .shadow(color: (colors.last ?? .black).opacity(0.3), radius: 8, y: 4)
            .accessibilityHidden(true)
    }
}

private struct GameModeBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.black))
            .foregroundStyle(DesignSystem.Palette.onBright)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(DesignSystem.Palette.lime, in: Capsule())
    }
}

private struct GameModeCardBackground: View {
    let tint: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: DesignSystem.Metric.cornerRadius, style: .continuous)
        return shape
            .fill(DesignSystem.Palette.surface)
            .overlay {
                shape.fill(LinearGradient(colors: [tint.opacity(0.16), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .overlay {
                shape.stroke(DesignSystem.Palette.hairline, lineWidth: 1)
            }
    }
}

/// Título de seção reconhecido pelo VoiceOver como cabeçalho.
struct ModeSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(.title3, design: .rounded, weight: .black))
            .foregroundStyle(DesignSystem.Palette.ink)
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

    var body: some View {
        ZStack {
            DesignSystem.Gradient.primary.ignoresSafeArea()
            Circle().fill(DesignSystem.Palette.lime.opacity(0.13)).frame(width: 340).blur(radius: 50).offset(x: 180, y: -320)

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
                    Image(systemName: "xmark").font(.headline.weight(.black))
                        .frame(width: 44, height: 44).background(.white.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Sair e salvar partida")
                Spacer()
                VStack(spacing: 2) {
                    Text(category.rawValue).font(.caption.weight(.bold)).opacity(0.92)
                    Text("Pergunta \(max(1, questionNumber + 1))").font(.headline.weight(.black))
                }
                Spacer()
                Button { showingHelp = true } label: {
                    Image(systemName: "questionmark").font(.headline.weight(.black))
                        .frame(width: 44, height: 44).background(.white.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Como jogar")
            }
            .foregroundStyle(.white)

            ProgressView(value: Double(questionNumber), total: Double(max(questionLimit, 1)))
                .tint(DesignSystem.Palette.lime)
                .accessibilityLabel("Progresso da investigação")
                .accessibilityValue("\(questionNumber) perguntas respondidas")
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .loading:
            ProgressView("Organizando as pistas…").tint(DesignSystem.Palette.lime).foregroundStyle(.white).padding(50)
        case .asking:
            if let question {
                QuestionCard(question: question, answer: { respond($0, to: question) }, interpretWords: wordsInterpreter(for: question))
                    .transition(reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                if let reading = wordsReading, reading.questionID == answers.last?.questionID {
                    Label("Entendi: \(reading.answer.rawValue)", systemImage: "text.bubble.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("game.understood")
                }
                if !answers.isEmpty {
                    Button(action: undoLastAnswer) {
                        Label("Desfazer última resposta", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 18)
                            .frame(minHeight: 44)
                            .background(.white.opacity(0.16), in: Capsule())
                    }
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("game.undo")
                    .accessibilityHint("Volta para a pergunta anterior para corrigir a resposta")
                }
                Text("Não existe resposta errada. Use “Não sei” quando tiver dúvida.")
                    .foregroundStyle(.white.opacity(0.92)).font(.footnote.weight(.medium)).multilineTextAlignment(.center)
            } else {
                ProgressView("Organizando as pistas…").tint(DesignSystem.Palette.lime).foregroundStyle(.white).padding(50)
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
            withAnimation(.snappy) { advance() }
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
            withAnimation(.snappy) { question = previous }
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
        VStack(spacing: 22) {
            Image(DesignSystem.Asset.hintIdea.rawValue)
                .resizable().scaledToFit().frame(height: 104).accessibilityHidden(true)
            Text(question.text)
                .font(.system(.title, design: .rounded, weight: .black))
                .multilineTextAlignment(.center)
                .foregroundStyle(DesignSystem.Palette.ink)
                .padding(.horizontal, 6)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("question.\(question.attribute)")

            LazyVGrid(columns: columns, spacing: 10) {
                AnswerButton(title: "Sim", symbol: "checkmark", color: DesignSystem.Palette.lime) { answer(.yes) }
                AnswerButton(title: "Provavelmente", symbol: "hand.thumbsup.fill", color: .green.opacity(0.28)) { answer(.probablyYes) }
                AnswerButton(title: "Não sei", symbol: "questionmark", color: .gray.opacity(0.2)) { answer(.unknown) }
                AnswerButton(title: "Acho que não", symbol: "hand.thumbsdown.fill", color: .orange.opacity(0.25)) { answer(.probablyNo) }
            }
            Button { answer(.no) } label: {
                Label("Não", systemImage: "xmark").frame(maxWidth: .infinity, minHeight: 48)
            }
            .font(.headline.weight(.bold))
            .foregroundStyle(Color(red: 0.72, green: 0.13, blue: 0.11))
            .background(.red.opacity(0.11), in: Capsule())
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
            .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            if let notice {
                Text(notice)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(DesignSystem.Palette.ink)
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
                    .font(.headline.weight(.black))
                    .foregroundStyle(DesignSystem.Palette.onBright)
                    .frame(width: 44, height: 44)
                    .background(DesignSystem.Palette.lime, in: Circle())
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

private struct AnswerButton: View {
    let title: String
    let symbol: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol).font(.title3.weight(.black))
                Text(title).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
            }
            .foregroundStyle(DesignSystem.Palette.ink)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(color, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
            Text(title).font(.system(.title, design: .rounded, weight: .black)).foregroundStyle(DesignSystem.Palette.ink)
            if let person {
                CharacterPortrait(person: person)
                Text(person.name).font(.system(.largeTitle, design: .rounded, weight: .black)).multilineTextAlignment(.center)
                Text("\(person.country) • \(person.profession)").multilineTextAlignment(.center).foregroundStyle(.secondary)
            }
            Text(message).font(.headline).multilineTextAlignment(.center).foregroundStyle(DesignSystem.Palette.ink)

            if let confirm {
                Button("Acertou!", action: confirm).buttonStyle(PrimaryButtonStyle())
                if let reject {
                    Button("Não foi dessa vez", action: reject).buttonStyle(SecondaryButtonStyle())
                }
            } else {
                if mode == .won, let person {
                    HStack(spacing: 8) {
                        Label("\(questions) pistas", systemImage: "questionmark.circle.fill")
                        Label("+20 moedas", systemImage: "sparkles")
                    }
                    .font(.caption.weight(.bold)).foregroundStyle(DesignSystem.Palette.accent)

                    ShareLink(item: "A Princesa Detetive descobriu \(person.name) em \(questions) pistas no Quem Sou Eu? Adivinha!") {
                        Label("Compartilhar resultado", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                Button("Jogar novamente", action: playAgain).buttonStyle(PrimaryButtonStyle())
                Button("Escolher outra categoria", action: otherCategory)
                    .font(.subheadline.weight(.bold)).foregroundStyle(DesignSystem.Palette.accent)
            }
        }
        .dsGameCard()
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

private struct UnavailableCard: View {
    let dismiss: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2.slash").font(.system(size: 48)).foregroundStyle(DesignSystem.Palette.accent)
            Text("Categoria em preparação").font(.title2.bold())
            Text("Ainda não há pistas suficientes para uma partida justa.").multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("Voltar às categorias", action: dismiss).buttonStyle(PrimaryButtonStyle())
        }
        .padding(28).background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

private struct GameHelpView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                DSMascotView(size: 190)
                Text("Como investigar").font(.system(.title, design: .rounded, weight: .black))
                VStack(alignment: .leading, spacing: 14) {
                    HelpRow(number: "1", text: "Pense em alguém da categoria escolhida.")
                    HelpRow(number: "2", text: "Responda com sinceridade. Não existe resposta errada.")
                    HelpRow(number: "3", text: "Use “Não sei” quando estiver em dúvida.")
                    HelpRow(number: "4", text: "Respondeu errado? Toque em “Desfazer última resposta”.")
                    HelpRow(number: "5", text: "Espere o palpite da Princesa Detetive.")
                }.dsCard()
                Button("Continuar jogando") { dismiss() }.buttonStyle(PrimaryButtonStyle())
                Spacer()
            }
            .padding(22)
            .background(DesignSystem.Gradient.background.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fechar") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

private struct HelpRow: View {
    let number: String
    let text: String
    var body: some View {
        HStack(spacing: 12) {
            Text(number).font(.headline.weight(.black)).foregroundStyle(.white)
                .frame(width: 34, height: 34).background(DesignSystem.Palette.violet, in: Circle())
            Text(text).font(.body.weight(.medium))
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
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Sua coleção").font(.system(.largeTitle, design: .rounded, weight: .black))
                        HStack(spacing: 10) {
                            MetricCard(value: "\(progress.wins)", label: "acertos", color: DesignSystem.Palette.accent)
                            MetricCard(value: "\(progress.streak)", label: "dias", color: DesignSystem.Palette.amber)
                            MetricCard(value: "\(progress.points)", label: "pontos", color: DesignSystem.Palette.azure)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Descobertas").font(.title2.weight(.black))
                            Text("\(discovered.count) de \(people.count) personalidades").foregroundStyle(.secondary)
                        }

                        if discovered.isEmpty {
                            VStack(spacing: 14) {
                                Image(DesignSystem.Asset.achievementTrophy.rawValue).resizable().scaledToFit().frame(height: 120)
                                Text("Sua primeira descoberta aparecerá aqui.").font(.headline).multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity).dsCard()
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138))], spacing: 14) {
                                ForEach(discovered) { person in
                                    VStack(spacing: 9) {
                                        CharacterPortrait(person: person, size: 112)
                                        Text(person.name).font(.subheadline.weight(.bold)).multilineTextAlignment(.center).lineLimit(2)
                                        Text(person.profession).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity).dsCard(padding: 12)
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
        VStack(spacing: 5) {
            Text(value).font(.title2.weight(.black)).foregroundStyle(color)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 15).dsCard(padding: 8)
        .accessibilityElement(children: .combine)
    }
}

struct ProfileView: View {
    let showOnboarding: () -> Void
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—" }
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—" }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Perfil e ajustes").font(.system(.largeTitle, design: .rounded, weight: .black))
                        ProfileRow(icon: "questionmark.circle.fill", title: "Como jogar", subtitle: "Rever a missão da Princesa Detetive", action: showOnboarding)
                        NavigationLink { CreditsView() } label: {
                            ProfileRowLabel(icon: "photo.on.rectangle.angled", title: "Créditos das imagens", subtitle: "Autores, fontes e licenças")
                        }.buttonStyle(.plain)
                        NavigationLink { PrivacyView() } label: {
                            ProfileRowLabel(icon: "lock.shield.fill", title: "Privacidade", subtitle: "Seus dados ficam neste aparelho")
                        }.buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            Label("Jogue sem internet", systemImage: "wifi.slash").font(.headline)
                            Text("Sem cadastro, anúncios ou rastreamento. O progresso é salvo localmente.")
                                .foregroundStyle(.secondary)
                        }.dsCard()

                        SupportCard()

                        Text("Versão \(version) (\(build))")
                            .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity)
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
    var body: some View { Button(action: action) { ProfileRowLabel(icon: icon, title: title, subtitle: subtitle) }.buttonStyle(.plain) }
}

private struct ProfileRowLabel: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2.weight(.bold)).foregroundStyle(DesignSystem.Palette.accent).frame(width: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).foregroundStyle(DesignSystem.Palette.ink)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }.dsCard()
    }
}

private struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacidade em primeiro lugar").font(.system(.title, design: .rounded, weight: .black))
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
