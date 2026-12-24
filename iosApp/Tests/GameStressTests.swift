import XCTest
@testable import QuemSouEu

/// Estresse do motor real (GameEngine + GuessPolicy) com três sequências de respostas impossíveis, no mesmo fluxo de
/// GameViews: "Não" sempre, "Não sei" sempre e "Sim"/"Não" em turnos. Espelha os cenários all_no, all_unknown e
/// alternating de scripts/evaluate_gameplay.py (scripts/stress_gameplay.py roda a amostra de 300 personagens no Python).
///
/// Critérios, em toda partida: o laço termina antes de `maxSteps`, nenhuma pergunta nem atributo se repete, há no máximo
/// `GuessPolicy.maximumQuestionLimit` perguntas, e a partida acaba com palpite ou com fallback. Respostas absurdas podem
/// esgotar `GuessPolicy.maximumRejectedGuesses` palpites errados com candidatos ainda ativos: isso também é um fim válido
/// (GameViews.reject mostra o cartão de derrota). O fallback (sem palpite) só acontece quando não sobra candidato.
final class GameStressTests: XCTestCase {
    private enum Scenario: CaseIterable {
        case allNo
        case allUnknown
        case alternating

        /// Resposta para a pergunta de número `questionIndex` (a partir de zero).
        func answer(questionIndex: Int) -> Answer {
            switch self {
            case .allNo: .no
            case .allUnknown: .unknown
            case .alternating: questionIndex % 2 == 0 ? .yes : .no
            }
        }
    }

    private struct Outcome {
        var questions = 0
        var guesses: [String] = []
        var fallback = false
        var hung = false
        var repeated = false
    }

    /// Passos máximos do laço: cada passo faz uma pergunta (até 30) ou um palpite (até 9). 200 só é atingido com laço infinito.
    private let maxSteps = 200
    /// Personagens por categoria: os primeiros da pool, na ordem do catálogo, então a amostra é sempre a mesma.
    private let sampleSize = 6

    func testAllNoAnswersAlwaysEndWithAGuessOrAFallback() {
        assertStressHolds(.allNo)
    }

    func testAllUnknownAnswersAlwaysEndWithAGuessOrAFallback() {
        assertStressHolds(.allUnknown)
    }

    func testAlternatingYesAndNoAlwaysEndWithAGuessOrAFallback() {
        assertStressHolds(.alternating)
    }

    // MARK: - Verificação

    private func assertStressHolds(_ scenario: Scenario, file: StaticString = #filePath, line: UInt = #line) {
        let base = KnowledgeStore.shared.base
        for category in [QuemSouEu.Category.football, .artists] {
            let pool = base.pool(for: category)
            XCTAssertFalse(pool.people.isEmpty, "Pool vazia em \(category.rawValue)", file: file, line: line)
            for target in pool.people.prefix(sampleSize) {
                let outcome = playGame(scenario: scenario, target: target, people: pool.people, questions: pool.questions)
                let label = "\(scenario) | \(target.id) em \(category.rawValue)"
                XCTAssertFalse(outcome.hung, "O motor travou: \(label)", file: file, line: line)
                XCTAssertFalse(outcome.repeated, "Pergunta ou atributo repetido: \(label)", file: file, line: line)
                XCTAssertLessThanOrEqual(
                    outcome.questions,
                    GuessPolicy.maximumQuestionLimit,
                    "Mais perguntas que o teto: \(label)",
                    file: file,
                    line: line
                )
                // Termina em palpite (inclusive o fim por limite de palpites errados, com candidatos ativos) ou em fallback.
                XCTAssertTrue(
                    !outcome.guesses.isEmpty || outcome.fallback,
                    "Partida sem palpite nem fallback: \(label)",
                    file: file,
                    line: line
                )
            }
        }
    }

    // MARK: - Partida

    /// Partida com o fluxo de GameViews (advance, respond, reject), sem a interface. As respostas não dependem do alvo;
    /// o alvo só encerra a partida quando o palpite acerta, como no app.
    private func playGame(scenario: Scenario, target: Person, people: [Person], questions: [Question]) -> Outcome {
        var engine = GameEngine(people: people, questions: questions, randomIndex: { _ in 0 })
        let availableAttributes = Set(questions.map(\.attribute)).count
        var outcome = Outcome()
        var answers: [Answer] = []
        var askedIDs: [String] = []
        var askedAttributes: [String] = []
        var rejected = 0
        var steps = 0

        func currentLimit() -> Int {
            GuessPolicy.effectiveQuestionLimit(
                availableAttributes: availableAttributes,
                rejectedGuesses: rejected,
                unknownAnswers: answers.filter { $0 == .unknown }.count,
                confidence: engine.confidence
            )
        }

        while true {
            steps += 1
            guard steps <= maxSteps else {
                outcome.hung = true
                break
            }
            let question = outcome.questions < currentLimit() ? engine.nextQuestion() : nil
            if let question {
                let answer = scenario.answer(questionIndex: outcome.questions)
                engine.apply(answer, to: question)
                answers.append(answer)
                askedIDs.append(question.id)
                askedAttributes.append(question.attribute)
                outcome.questions += 1
            }

            let shouldGuess = question == nil
                || outcome.questions >= currentLimit()
                || (
                    outcome.questions >= GuessPolicy.minimumAnswersBeforeGuess
                    && engine.confidence >= GuessPolicy.confidenceThreshold
                    && engine.margin >= GuessPolicy.marginThreshold
                )
            guard shouldGuess else { continue }

            guard let guess = engine.bestGuess else {
                // Fallback: só quando não sobra candidato ativo (bestGuess é nil apenas então).
                outcome.fallback = true
                break
            }
            outcome.guesses.append(guess.id)
            if guess.id == target.id { break }
            engine.reject(guess)
            rejected += 1
            // Fim por limite de palpites errados (GameViews.reject): termina com palpites, mesmo com candidatos ativos.
            if rejected >= GuessPolicy.maximumRejectedGuesses || engine.bestGuess == nil {
                outcome.fallback = engine.bestGuess == nil
                break
            }
        }

        outcome.repeated = Set(askedIDs).count != askedIDs.count || Set(askedAttributes).count != askedAttributes.count
        return outcome
    }
}
