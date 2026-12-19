import XCTest
@testable import QuemSouEu

final class GameEngineTests: XCTestCase {
    private let people = [
        Person(id: "a", name: "A", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 1, "y": 0], avatarSymbol: "star.fill"),
        Person(id: "b", name: "B", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 0, "y": 1], avatarSymbol: "star.fill"),
        Person(id: "c", name: "C", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 0, "y": 0], avatarSymbol: "star.fill")
    ]

    func testTodosModeLeavesOutAnimalsAndAnimalsUseOnlyTheirOwnQuestions() {
        let base = KnowledgeStore.shared.base

        let todos = base.pool(for: .all)
        XCTAssertFalse(todos.people.isEmpty)
        XCTAssertFalse(todos.people.contains { $0.categories.contains(.animals) })
        XCTAssertFalse(todos.questions.contains { $0.categories.contains(.animals) })

        let animals = base.pool(for: .animals)
        XCTAssertGreaterThanOrEqual(animals.people.count, 12)
        XCTAssertTrue(animals.people.allSatisfy { $0.categories.contains(.animals) })
        XCTAssertTrue(animals.questions.allSatisfy { $0.categories.contains(.animals) })
    }

    func testEveryAnimalHasAnIllustrationOrAnEmoji() {
        let animals = KnowledgeStore.shared.base.pool(for: .animals).people
        XCTAssertFalse(animals.isEmpty)
        XCTAssertTrue(animals.allSatisfy { $0.imageName != nil || $0.emoji != nil })
    }

    func testCharacterExpansionLoadsIntoTheOfflineKnowledgeBase() {
        let store = KnowledgeStore.shared
        XCTAssertNil(store.loadError)
        XCTAssertTrue(store.base.people.contains { $0.id == "jungkook" })
        XCTAssertTrue(store.base.people.contains { $0.id == "djavan" })
        XCTAssertTrue(store.base.questions.contains { $0.attribute == "basketball" })
        XCTAssertTrue(store.base.people.contains { $0.categories.contains(.technology) })
    }

    func testEngineSelectsDiscriminativeQuestionAndAvoidsRepeatedAttributes() {
        let questions = [
            Question(id: "x-one", text: "X?", attribute: "x", categories: [.all]),
            Question(id: "x-two", text: "Outro X?", attribute: "x", categories: [.all]),
            Question(id: "y", text: "Y?", attribute: "y", categories: [.all])
        ]
        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })

        let first = try! XCTUnwrap(engine.nextQuestion())
        engine.apply(.yes, to: first)
        let second = try! XCTUnwrap(engine.nextQuestion())

        XCTAssertNotEqual(first.attribute, second.attribute)
        XCTAssertEqual(engine.bestGuess?.id, "a")
    }

    func testUnknownAnswerDoesNotChangeScores() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        let before = engine.scores
        engine.apply(.unknown, to: question)
        XCTAssertEqual(engine.scores, before)
    }

    func testMissingAttributeDoesNotGainEvidence() {
        let withMissing = [
            Person(id: "a", name: "A", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 1], avatarSymbol: "star.fill"),
            Person(id: "b", name: "B", categories: [.all], country: "BR", profession: "Teste", attributes: [:], avatarSymbol: "star.fill")
        ]
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: withMissing, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.yes, to: question)
        XCTAssertGreaterThan(engine.scores["a", default: 0], engine.scores["b", default: 0])
    }

    func testRejectingGuessRemovesItFromRanking() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.yes, to: question)
        let guess = try! XCTUnwrap(engine.bestGuess)
        engine.reject(guess)
        XCTAssertNotEqual(engine.bestGuess?.id, guess.id)
    }

    func testRestoringAnswersRebuildsScoresAndSkipsAnsweredQuestion() {
        let questions = [
            Question(id: "x", text: "X?", attribute: "x", categories: [.all]),
            Question(id: "y", text: "Y?", attribute: "y", categories: [.all])
        ]
        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })

        engine.restore([RecordedAnswer(questionID: "x", answer: .yes)])

        XCTAssertEqual(engine.bestGuess?.id, "a")
        XCTAssertEqual(engine.nextQuestion()?.id, "y")
    }

    func testScoresSumToOneAfterApply() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.yes, to: question)
        let total = engine.scores.values.reduce(0, +)
        XCTAssertEqual(total, 1.0, accuracy: 1e-6)
        XCTAssertTrue(engine.scores.values.allSatisfy { $0.isFinite && $0 >= 0 })
    }

    func testContradictoryAnswerKeepsTargetAlive() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.no, to: question)
        XCTAssertGreaterThan(engine.scores["a", default: 0], 0)
    }

    func testInvalidRandomIndexFallback() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 99 })
        XCTAssertNotNil(engine.nextQuestion())
    }

    func testRejectAllReturnsNilGuess() {
        var engine = GameEngine(people: people, questions: [], randomIndex: { _ in 0 })
        for person in people {
            engine.reject(person)
        }
        XCTAssertNil(engine.bestGuess)
        XCTAssertEqual(engine.confidence, 0)
    }

    func testSecondBestMarginRatioEntropy() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.yes, to: question)
        XCTAssertEqual(engine.bestGuess?.id, "a")
        XCTAssertNotNil(engine.secondBest)
        XCTAssertGreaterThan(engine.margin, 0)
        XCTAssertGreaterThan(engine.ratio, 1.0)
        XCTAssertLessThanOrEqual(engine.effectiveCandidates, 3.0)
    }

    func testApplySameQuestionTwiceIsIdempotent() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.yes, to: question)
        let afterFirst = engine.scores
        engine.apply(.yes, to: question)
        XCTAssertEqual(engine.scores, afterFirst)
    }

    func testUselessQuestionNeverSelected() {
        let useless = Question(id: "z", text: "Z?", attribute: "z", categories: [.all])
        let sameValuePeople = [
            Person(id: "a", name: "A", categories: [.all], country: "BR", profession: "Teste", attributes: ["z": 1], avatarSymbol: "star.fill"),
            Person(id: "b", name: "B", categories: [.all], country: "BR", profession: "Teste", attributes: ["z": 1], avatarSymbol: "star.fill")
        ]
        var engine = GameEngine(people: sameValuePeople, questions: [useless], randomIndex: { _ in 0 })
        XCTAssertNil(engine.nextQuestion())
    }

    func testNoRepeatedAttributeAcrossRounds() {
        let base = [
            Person(id: "a", name: "A", categories: [.all], country: "BR", profession: "Teste", attributes: ["p": 1, "q": 0, "r": 1, "s": 0], avatarSymbol: "star.fill"),
            Person(id: "b", name: "B", categories: [.all], country: "BR", profession: "Teste", attributes: ["p": 0, "q": 1, "r": 0, "s": 1], avatarSymbol: "star.fill")
        ]
        let questions = ["p", "q", "r", "s"].map {
            Question(id: $0, text: $0.uppercased(), attribute: $0, categories: [.all])
        }
        var engine = GameEngine(people: base, questions: questions, randomIndex: { _ in 0 })
        var seenAttributes: Set<String> = []
        var seenIDs: Set<String> = []
        while let question = engine.nextQuestion() {
            XCTAssertFalse(seenAttributes.contains(question.attribute), "Atributo repetido: \(question.attribute)")
            XCTAssertFalse(seenIDs.contains(question.id), "Pergunta repetida: \(question.id)")
            seenAttributes.insert(question.attribute)
            seenIDs.insert(question.id)
            engine.apply(.yes, to: question)
        }
        XCTAssertFalse(seenAttributes.isEmpty)
    }

    func testActualCatalogFindsAnittaWithTruthfulAnswers() {
        let result = playActualCatalogGame(targetID: "anitta", category: .artists)

        XCTAssertTrue(result.success)
        XCTAssertLessThanOrEqual(result.questions, GuessPolicy.questionLimit)
    }

    func testActualCatalogRecoversAfterContradictionAndRejectedGuess() {
        let result = playActualCatalogGame(
            targetID: "marilia-mendonca",
            category: .artists,
            contradictedInformativeAnswers: 3  // com uma ou duas, o motor da 1.4.0 já acerta de primeira
        )

        XCTAssertNotEqual(result.firstGuessID, Optional("marilia-mendonca"))
        XCTAssertTrue(result.success)
        XCTAssertEqual(result.rejectedGuesses, 1)
        XCTAssertLessThanOrEqual(result.questions, GuessPolicy.maximumQuestionLimit)
    }

    func testActualCatalogUsesExtraQuestionsAfterRejectedGuess() {
        // With the fixed 14-question limit this round was lost; the extra questions after a rejection recover it.
        let result = playActualCatalogGame(
            targetID: "lula",
            category: .politicians,
            contradictedInformativeAnswers: 2
        )

        XCTAssertTrue(result.success)
        XCTAssertGreaterThanOrEqual(result.rejectedGuesses, 1)
        XCTAssertGreaterThan(result.questions, GuessPolicy.questionLimit)
        XCTAssertLessThanOrEqual(result.questions, GuessPolicy.maximumQuestionLimit)
    }

    func testQuestionBudgetGrowsAfterRejectedGuessesAndUnknownAnswers() {
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 100, rejectedGuesses: 0, unknownAnswers: 0), 14)
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 100, rejectedGuesses: 1, unknownAnswers: 0), 17)
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 100, rejectedGuesses: 0, unknownAnswers: 1), 15)
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 100, rejectedGuesses: 0, unknownAnswers: 5), 16)
    }

    func testQuestionLimitKeepsAskingWhileUncertainAndStopsWhenConfident() {
        XCTAssertEqual(GuessPolicy.effectiveQuestionLimit(availableAttributes: 100, rejectedGuesses: 0, unknownAnswers: 0, confidence: 0.30), GuessPolicy.maximumQuestionLimit)
        XCTAssertEqual(GuessPolicy.effectiveQuestionLimit(availableAttributes: 100, rejectedGuesses: 0, unknownAnswers: 0, confidence: 0.90), 14)
        // Nunca passa do número de atributos disponíveis.
        XCTAssertEqual(GuessPolicy.effectiveQuestionLimit(availableAttributes: 9, rejectedGuesses: 0, unknownAnswers: 0, confidence: 0.10), 9)
    }

    func testEngineKeepsALeaderWhenQuestionsRunOut() {
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        XCTAssertEqual(engine.nextQuestion()?.id, "x")  // o jogo faz a pergunta antes de recebê-la
        engine.apply(.unknown, to: question)
        XCTAssertNil(engine.nextQuestion(), "sem pergunta útil para uma resposta desconhecida")
        XCTAssertNotNil(engine.bestGuess, "mesmo sem pergunta, o motor precisa oferecer um palpite")
    }

    func testEveryCategorySampleEndsWithAGuessEvenWithFrequentUnknownAnswers() {
        // Regressão: antes, partidas com muitos "Não sei" terminavam sem nenhum palpite.
        for category in [QuemSouEu.Category.football, .artists, .technology] {
            let base = KnowledgeStore.shared.base
            let ids = base.people.filter { $0.categories.contains(category) }.prefix(12).map(\.id)
            for id in ids {
                let result = playActualCatalogGame(targetID: id, category: category, unknownEvery: 2)
                XCTAssertNotNil(result.firstGuessID, "\(id) em \(category.rawValue) terminou sem palpite")
            }
        }
    }

    func testQuestionBudgetRespectsCaps() {
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 100, rejectedGuesses: 6, unknownAnswers: 2), GuessPolicy.maximumQuestionLimit)
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 9, rejectedGuesses: 2, unknownAnswers: 2), 9)
        XCTAssertEqual(GuessPolicy.questionBudget(availableAttributes: 0, rejectedGuesses: 0, unknownAnswers: 0), 0)
    }

    func testReplayingAnswersUndoesLastAnswerExactly() {
        let questions = [
            Question(id: "x", text: "X?", attribute: "x", categories: [.all]),
            Question(id: "y", text: "Y?", attribute: "y", categories: [.all])
        ]
        var reference = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })
        reference.apply(.yes, to: questions[0])
        reference.reject(people[0])

        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })
        engine.apply(.yes, to: questions[0])
        engine.reject(people[0])
        engine.apply(.no, to: questions[1])

        let undone = engine.replaying([RecordedAnswer(questionID: "x", answer: .yes)], rejectedPersonIDs: ["a"])

        for person in people {
            XCTAssertEqual(undone.scores[person.id, default: -1], reference.scores[person.id, default: -2], accuracy: 1e-12)
        }
        XCTAssertTrue(undone.rejectedPersonIDs.contains("a"))
        XCTAssertFalse(undone.asked.contains("y"))
    }

    func testMarkAskedPreventsQuestionFromBeingSelectedAgain() {
        let questions = [
            Question(id: "x", text: "X?", attribute: "x", categories: [.all]),
            Question(id: "y", text: "Y?", attribute: "y", categories: [.all])
        ]
        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })
        engine.markAsked(questions[0])
        XCTAssertEqual(engine.nextQuestion()?.id, "y")
        XCTAssertNil(engine.nextQuestion())
    }

    func testLeadersMatchTheRankedListIncludingTies() {
        let tied = (0..<6).map { index in
            Person(id: "t\(index)", name: "T\(index)", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": index % 2 == 0 ? 1 : 0], avatarSymbol: "star.fill")
        }
        let questions = [Question(id: "x", text: "X?", attribute: "x", categories: [.all])]
        var engine = GameEngine(people: tied, questions: questions, randomIndex: { _ in 0 })
        engine.apply(.probablyYes, to: questions[0])

        while let guess = engine.bestGuess {
            let active = engine.activePeople
            XCTAssertEqual(guess.id, active.first?.id)
            XCTAssertEqual(engine.secondBest?.id, active.count > 1 ? active[1].id : nil)
            XCTAssertEqual(engine.confidence, engine.scores[guess.id, default: -1], accuracy: 1e-12)
            engine.reject(guess)
        }
        XCTAssertTrue(engine.activePeople.isEmpty)
        XCTAssertNil(engine.secondBest)
    }

    func testProbablyAnswersCarryMoreWeightThanBefore() {
        XCTAssertEqual(Answer.probablyYes.evidence, 0.85, accuracy: 1e-12)
        XCTAssertEqual(Answer.probablyNo.evidence, 0.15, accuracy: 1e-12)

        let people = [
            Person(id: "sim", name: "Sim", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 1], avatarSymbol: "star.fill"),
            Person(id: "nao", name: "Não", categories: [.all], country: "BR", profession: "Teste", attributes: ["x": 0], avatarSymbol: "star.fill")
        ]
        let question = Question(id: "x", text: "X?", attribute: "x", categories: [.all])
        var engine = GameEngine(people: people, questions: [question], randomIndex: { _ in 0 })
        engine.apply(.probablyYes, to: question)
        XCTAssertEqual(engine.bestGuess?.id, "sim")
        // With the floor at 0.14, 0.85 gives the matching person at least four times the weight of the other.
        XCTAssertGreaterThan(engine.confidence, 0.8)
    }

    func testEngineReportsHowManyAttributesTheQuestionsCover() {
        let questions = [
            Question(id: "a", text: "A?", attribute: "x", categories: [.all]),
            Question(id: "b", text: "B?", attribute: "x", categories: [.all]),
            Question(id: "c", text: "C?", attribute: "y", categories: [.all])
        ]
        let engine = GameEngine(people: [], questions: questions)
        XCTAssertEqual(engine.availableAttributes, 2)
    }

    func testFullGameWithFiveThousandPeopleStaysResponsive() {
        let attributes = (0..<160).map { "a\($0)" }
        let questions = attributes.map { Question(id: "q-\($0)", text: "Pergunta?", attribute: $0, categories: [.all]) }
        let catalog: [Person] = (0..<5_000).map { index in
            var values: [String: Double] = [:]
            for (offset, attribute) in attributes.enumerated() where offset < 30 || (index + offset) % 10 == 0 {
                values[attribute] = (index / (offset + 1)) % 2 == 0 ? 1 : 0
            }
            return Person(id: "p\(index)", name: "P\(index)", categories: [.all], country: "BR", profession: "Teste", attributes: values, avatarSymbol: "star.fill")
        }
        let target = catalog[1_234]

        let started = Date()
        var engine = GameEngine(people: catalog, questions: questions, randomIndex: { _ in 0 })
        for _ in 0..<GuessPolicy.questionLimit {
            guard let question = engine.nextQuestion() else { break }
            engine.apply(answer(for: target.attributes[question.attribute]), to: question)
        }
        let elapsed = Date().timeIntervalSince(started)

        XCTAssertNotNil(engine.bestGuess)
        // Limite largo de propósito: o teste roda em build de debug num runner de CI compartilhado,
        // onde o mesmo cenário mediu 8,08 s. Ele existe para pegar regressões graves, não para medir fps.
        XCTAssertLessThan(elapsed, 15, "Uma partida com 5.000 personagens deve continuar fluida (\(elapsed) s)")
    }

    private func playActualCatalogGame(
        targetID: String,
        category: QuemSouEu.Category,
        contradictedInformativeAnswers: Int = 0,
        unknownEvery: Int = 0
    ) -> (success: Bool, firstGuessID: String?, rejectedGuesses: Int, questions: Int) {
        let base = KnowledgeStore.shared.base
        guard let target = base.people.first(where: { $0.id == targetID }) else {
            XCTFail("Personagem não encontrado na base: \(targetID)")
            return (false, nil, 0, 0)
        }
        let people = category == .all
            ? base.people
            : base.people.filter { $0.categories.contains(category) }
        let questions = base.questions.filter {
            $0.categories.contains(.all) || $0.categories.contains(category) || category == .all
        }
        let availableAttributes = Set(questions.map(\.attribute)).count
        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })
        var questionCount = 0
        var unknownAnswers = 0
        var informativeAnswers = 0
        var rejectedGuesses = 0
        var firstGuessID: String?
        var questionLimit: Int {
            GuessPolicy.effectiveQuestionLimit(
                availableAttributes: availableAttributes,
                rejectedGuesses: rejectedGuesses,
                unknownAnswers: unknownAnswers,
                confidence: engine.confidence
            )
        }

        while true {
            let question = questionCount < questionLimit ? engine.nextQuestion() : nil
            if let question {
                var answer = answer(for: target.attributes[question.attribute])
                if unknownEvery > 0, (questionCount + 1) % unknownEvery == 0 {
                    answer = .unknown  // simula "Não sei" frequente, como num jogo real
                }
                if answer != .unknown {
                    informativeAnswers += 1
                    if informativeAnswers <= contradictedInformativeAnswers { answer = inverted(answer) }
                }
                if answer == .unknown { unknownAnswers += 1 }
                engine.apply(answer, to: question)
                questionCount += 1
            }

            let shouldGuess = question == nil
                || questionCount >= questionLimit
                || (
                    questionCount >= GuessPolicy.minimumAnswersBeforeGuess
                    && engine.confidence >= GuessPolicy.confidenceThreshold
                    && engine.margin >= GuessPolicy.marginThreshold
                )
            guard shouldGuess else { continue }

            guard let guess = engine.bestGuess else {
                return (false, firstGuessID, rejectedGuesses, questionCount)
            }
            if firstGuessID == nil { firstGuessID = guess.id }
            if guess.id == targetID {
                return (true, firstGuessID, rejectedGuesses, questionCount)
            }

            engine.reject(guess)
            rejectedGuesses += 1
            if rejectedGuesses >= GuessPolicy.maximumRejectedGuesses
                || engine.bestGuess == nil {
                return (false, firstGuessID, rejectedGuesses, questionCount)
            }
        }
    }

    private func answer(for value: Double?) -> Answer {
        guard let value else { return .unknown }
        if value >= 0.875 { return .yes }
        if value >= 0.625 { return .probablyYes }
        if value >= 0.375 { return .unknown }
        if value >= 0.125 { return .probablyNo }
        return .no
    }

    private func inverted(_ answer: Answer) -> Answer {
        switch answer {
        case .yes: .no
        case .probablyYes: .probablyNo
        case .unknown: .unknown
        case .probablyNo: .probablyYes
        case .no: .yes
        }
    }
}
