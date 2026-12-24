import XCTest
@testable import QuemSouEu

final class HangmanEngineTests: XCTestCase {
    /// Gerador com semente fixa, para que o sorteio do teste seja repetível.
    private struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    private func word(_ display: String, level: Int = 1, category: String = "bichos") -> HangmanWord {
        HangmanWord(
            id: display.lowercased(),
            display: display,
            normalized: HangmanEngine.normalize(display),
            categoryID: category,
            level: level,
            hint: "Dica de teste."
        )
    }

    private func play(_ round: inout HangmanRound, _ letters: [String]) {
        for letter in letters {
            _ = round.guess(letter)
        }
    }

    // MARK: - Normalização

    func testNormalizaSemAcentoECedilha() {
        XCTAssertEqual(HangmanEngine.normalize("Ilhéus"), "ILHEUS")
        XCTAssertEqual(HangmanEngine.normalize("açaí"), "ACAI")
        XCTAssertEqual(HangmanEngine.normalize("Ç"), "C")
        XCTAssertEqual(HangmanEngine.normalize("pamonha"), "PAMONHA")
    }

    func testLetraAcentuadaContaComoLetraBase() {
        var round = HangmanRound(word: word("açaí"))

        XCTAssertEqual(round.guess("á"), .correct)
        XCTAssertEqual(round.guess("A"), .alreadyUsed, "A e Á são a mesma letra base")
        XCTAssertEqual(round.guess("Ç"), .correct)
        XCTAssertEqual(round.guess("í"), .correct)
        XCTAssertTrue(round.isWon)
    }

    func testPalavraExibeAcentoSoQuandoAdivinhada() {
        var round = HangmanRound(word: word("açaí"))
        XCTAssertEqual(round.tiles().map { $0 ?? "_" }, ["_", "_", "_", "_"])

        play(&round, ["A", "C"])
        XCTAssertEqual(round.tiles().map { $0 ?? "_" }, ["A", "Ç", "A", "_"])

        play(&round, ["I"])
        XCTAssertEqual(round.tiles().map { $0 ?? "_" }, ["A", "Ç", "A", "Í"])
    }

    func testEntradaQueNaoELetraEIgnorada() {
        var round = HangmanRound(word: word("cavalo"))

        XCTAssertEqual(round.guess("1"), .ignored)
        XCTAssertEqual(round.guess("ab"), .ignored)
        XCTAssertEqual(round.guess(""), .ignored)
        XCTAssertEqual(round.wrongCount, 0)
    }

    // MARK: - Vitória e derrota

    func testVitoriaComPalavraInteiraSemErro() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["C", "A", "V", "L", "O"])

        XCTAssertTrue(round.isWon)
        XCTAssertTrue(round.isOver)
        XCTAssertFalse(round.isLost)
        XCTAssertEqual(round.wrongCount, 0)
        XCTAssertTrue(round.result.won)
        XCTAssertEqual(round.result.points, 100)
    }

    func testDerrotaNoSextoErro() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["B", "D", "E", "F", "G"])
        XCTAssertFalse(round.isOver, "cinco erros ainda deixam a palavra em jogo")

        XCTAssertEqual(round.guess("H"), .wrong)
        XCTAssertTrue(round.isLost)
        XCTAssertTrue(round.isOver)
        XCTAssertEqual(round.guess("A"), .ignored, "palavra encerrada não aceita letras")

        XCTAssertFalse(round.result.won)
        XCTAssertEqual(round.result.points, 0)
    }

    func testLetraRepetidaNaoGastaVida() {
        var round = HangmanRound(word: word("CAVALO"))

        XCTAssertEqual(round.guess("B"), .wrong)
        XCTAssertEqual(round.guess("B"), .alreadyUsed)
        XCTAssertEqual(round.wrongCount, 1)
    }

    func testEstadoDaTeclaDistingueCertaDeErrada() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["C", "B"])

        XCTAssertEqual(round.keyState("C"), .correct)
        XCTAssertEqual(round.keyState("B"), .wrong)
        XCTAssertEqual(round.keyState("Z"), .unused)
    }

    // MARK: - Pontuação

    func testSemErroESemPistaVale100() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["C", "A", "V", "L", "O"])
        XCTAssertEqual(round.penalty, 0)
        XCTAssertEqual(round.result.points, 100)
    }

    func testDoisErrosEDicaValem56() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["B", "D"])
        let hinted = round.useHint()
        XCTAssertTrue(hinted)
        play(&round, ["C", "A", "V", "L", "O"])

        XCTAssertEqual(round.penalty, 44)
        XCTAssertEqual(round.result.points, 56)
    }

    func testRevelarUmaLetraCustaQuinze() {
        var round = HangmanRound(word: word("CAVALO"))
        var generator = SeededGenerator(state: 7)
        let revealed = round.revealConsonant(using: &generator)

        XCTAssertNotNil(revealed)
        XCTAssertEqual(round.penalty, 15)
        play(&round, ["C", "A", "V", "L", "O"])
        XCTAssertEqual(round.result.points, 85)
    }

    func testPisoDeDezNoAcerto() {
        var round = HangmanRound(word: word("CAVALO"))
        play(&round, ["B", "D", "E", "F", "G"])
        let hinted = round.useHint()
        XCTAssertTrue(hinted)
        var generator = SeededGenerator(state: 3)
        let revealed = round.revealConsonant(using: &generator)
        XCTAssertNotNil(revealed)
        play(&round, ["C", "A", "V", "L", "O"])

        XCTAssertTrue(round.isWon)
        XCTAssertEqual(round.penalty, 95)
        XCTAssertEqual(round.result.points, 10)
    }

    func testDicaEReavelarSoUmaVezPorPalavra() {
        var round = HangmanRound(word: word("CAVALO"))
        let firstHint = round.useHint()
        let secondHint = round.useHint()
        XCTAssertTrue(firstHint)
        XCTAssertFalse(secondHint)

        var generator = SeededGenerator(state: 11)
        let first = round.revealConsonant(using: &generator)
        let second = round.revealConsonant(using: &generator)
        XCTAssertNotNil(first)
        XCTAssertNil(second)
        XCTAssertFalse(round.canReveal)
    }

    func testRevelarSorteiaSoConsoantesCorretas() {
        for seed in UInt64(1)...60 {
            var round = HangmanRound(word: word("CAVALO"))
            var generator = SeededGenerator(state: seed)
            let letter = round.revealConsonant(using: &generator)
            XCTAssertTrue(["C", "V", "L"].contains(letter ?? ""), "semente \(seed) revelou \(letter ?? "nada")")
        }
    }

    // MARK: - Sorteio do solo

    func testBancoTemEntradasJogaveisEDezCategorias() {
        let bank = HangmanBank.load()
        XCTAssertFalse(bank.isEmpty, "forca.json fora do bundle do app")
        XCTAssertEqual(Set(bank.map { $0.categoryID }).count, 10)
        XCTAssertTrue(bank.allSatisfy { HangmanEngine.isPlayable($0.normalized) })
        XCTAssertTrue(bank.allSatisfy { (1...3).contains($0.level) })
        XCTAssertTrue(bank.allSatisfy { HangmanEngine.normalize($0.display) == $0.normalized })
    }

    func testSoloTemCincoCategoriasDistintasENiveis11223() throws {
        let bank = HangmanBank.load()
        for seed in UInt64(1)...200 {
            var generator = SeededGenerator(state: seed)
            let drawn = HangmanEngine.soloDeck(from: bank, generator: &generator)
            let deck = try XCTUnwrap(drawn, "semente \(seed)")
            XCTAssertEqual(deck.map { $0.level }, [1, 1, 2, 2, 3], "semente \(seed)")
            XCTAssertEqual(Set(deck.map { $0.categoryID }).count, 5, "semente \(seed): categorias repetidas")
            XCTAssertEqual(Set(deck.map { $0.id }).count, 5, "semente \(seed): palavra repetida")
        }
    }

    func testSoloSemCategoriaSuficienteDevolveNil() {
        let bank = [
            word("gato", level: 1, category: "bichos"),
            word("faca", level: 1, category: "casa"),
            word("cobra", level: 2, category: "bichos")
        ]
        var generator = SeededGenerator(state: 5)
        let drawn = HangmanEngine.soloDeck(from: bank, generator: &generator)
        XCTAssertNil(drawn)
    }

    func testPalavraDoDiaUsaIndiceDoNucleo() throws {
        let bank = HangmanBank.load()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let picked = try XCTUnwrap(HangmanEngine.dailyWord(from: bank, date: date))
        XCTAssertEqual(picked.id, bank[SubGameScoring.dailyIndex(count: bank.count, date: date)].id)
        XCTAssertNil(HangmanEngine.dailyWord(from: [], date: date))
    }

    // MARK: - Dia da palavra

    func testDiaDeBrasiliaNaVirada() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        var parts = DateComponents()
        parts.year = 2026
        parts.month = 12
        parts.day = 22
        parts.hour = 2
        parts.minute = 30
        let date = try XCTUnwrap(utc.date(from: parts))

        XCTAssertEqual(HangmanDailyStore.dayKey(for: date), "2026-12-21")
    }

    func testMarcaDoDiaImpedeSegundaPartidaNoMesmoDia() throws {
        let suiteName = "hangman.tests.\(UUID().uuidString)"
        let suite = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { suite.removePersistentDomain(forName: suiteName) }
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertFalse(HangmanDailyStore.hasPlayed(today: now, defaults: suite))
        HangmanDailyStore.markPlayed(on: now, defaults: suite)
        XCTAssertTrue(HangmanDailyStore.hasPlayed(today: now, defaults: suite))
        XCTAssertFalse(HangmanDailyStore.hasPlayed(today: now.addingTimeInterval(86_400 * 2), defaults: suite))
    }

    // MARK: - Resumo parcial (sair no meio)

    private func wordResult(_ display: String, won: Bool, points: Int) -> HangmanWordResult {
        HangmanWordResult(
            word: word(display),
            won: won,
            wrongCount: won ? 0 : 6,
            hintUsed: false,
            revealUsed: false,
            points: points
        )
    }

    func testResumoParcialDaForcaSomaSoAsPalavrasResolvidas() {
        let none = HangmanEngine.partialSummary(results: [])
        XCTAssertEqual(none.roundsResolved, 0)
        XCTAssertEqual(none.score, 0)
        XCTAssertEqual(none.max, 0)

        let results = [
            wordResult("gato", won: true, points: 100),
            wordResult("pato", won: false, points: 0),
        ]
        let summary = HangmanEngine.partialSummary(results: results)
        XCTAssertEqual(summary.score, 100)
        XCTAssertEqual(summary.max, 200, "2 palavras resolvidas x 100")
        XCTAssertEqual(summary.roundsResolved, 2)
    }

    func testResumoDoSoloCompletoBateComSoloMaxScore() {
        let results = (0..<5).map { wordResult("palavra\($0)", won: true, points: 100) }
        let summary = HangmanEngine.partialSummary(results: results)
        XCTAssertEqual(summary.max, HangmanEngine.soloMaxScore)
        XCTAssertEqual(summary.roundsResolved, 5)
    }
}
