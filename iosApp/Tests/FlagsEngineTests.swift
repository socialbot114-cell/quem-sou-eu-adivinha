import XCTest
@testable import QuemSouEu

final class FlagsEngineTests: XCTestCase {
    /// Gerador de semente fixa (SplitMix64): a mesma semente sempre sorteia a mesma partida.
    private struct SeededGenerator: RandomNumberGenerator {
        private var state: UInt64

        init(seed: UInt64) {
            state = seed
        }

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private let seeds: ClosedRange<UInt64> = 1...30

    private func country(
        _ id: String,
        nivel: Int,
        categoria: String = "europa",
        alternativas: [String] = []
    ) -> FlagsCountry {
        FlagsCountry(
            id: id,
            nome: id.uppercased(),
            aliases: [],
            categoria: categoria,
            nivel: nivel,
            pistas: ["pista 1", "pista 2", "pista 3"],
            alternativas: alternativas,
            extras: FlagsExtras(
                iso: id.uppercased(),
                categoriaOriginal: categoria,
                capital: "Capital",
                coresDaBandeira: ["azul"],
                dica: nil
            )
        )
    }

    private func byId(_ catalog: [FlagsCountry]) -> [String: FlagsCountry] {
        var index: [String: FlagsCountry] = [:]
        for item in catalog {
            index[item.id] = item
        }
        return index
    }

    // MARK: - Partida no catálogo real

    func testEveryRoundHasFourUniqueOptionsIncludingTheAnswer() throws {
        let catalog = try FlagsCatalog.load()
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let rounds = FlagsEngine.makeMatch(from: catalog, using: &generator)
            XCTAssertEqual(rounds.count, FlagsEngine.roundCount, "seed \(seed)")
            for round in rounds {
                let ids = round.options.map { $0.id }
                XCTAssertEqual(ids.count, FlagsEngine.optionCount, "seed \(seed), rodada \(round.number)")
                XCTAssertEqual(Set(ids).count, ids.count, "opções repetidas, seed \(seed), rodada \(round.number)")
                XCTAssertTrue(ids.contains(round.answer.id), "resposta fora das opções, seed \(seed), rodada \(round.number)")
            }
        }
    }

    func testNoCountryIsTheAnswerTwiceInAMatch() throws {
        let catalog = try FlagsCatalog.load()
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let answers = FlagsEngine.makeMatch(from: catalog, using: &generator).map { $0.answer.id }
            XCTAssertEqual(Set(answers).count, answers.count, "país repetido na partida, seed \(seed)")
        }
    }

    func testRoundsFollowTheDifficultyBands() throws {
        let catalog = try FlagsCatalog.load()
        var generator = SeededGenerator(seed: 7)
        let rounds = FlagsEngine.makeMatch(from: catalog, using: &generator)

        XCTAssertEqual(rounds.map { $0.level }, [1, 1, 1, 2, 2, 2, 2, 3, 3, 3])
        for round in rounds {
            XCTAssertEqual(round.answer.nivel, round.level, "rodada \(round.number) fora do nível")
            XCTAssertTrue(round.options.allSatisfy { $0.nivel == round.level }, "distrator de outro nível, rodada \(round.number)")
        }
    }

    func testLevelForRoundMatchesTheSpec() {
        XCTAssertEqual([1, 2, 3].map { FlagsEngine.level(forRound: $0) }, [1, 1, 1])
        XCTAssertEqual([4, 5, 6, 7].map { FlagsEngine.level(forRound: $0) }, [2, 2, 2, 2])
        XCTAssertEqual([8, 9, 10].map { FlagsEngine.level(forRound: $0) }, [3, 3, 3])
    }

    // MARK: - Distratores

    func testSimilarCountriesComeFirstAndOtherLevelsAreIgnored() {
        let catalog = [
            country("a", nivel: 1, alternativas: ["b", "g"]),
            country("b", nivel: 1, categoria: "asia"),
            country("c", nivel: 1),
            country("d", nivel: 1),
            country("e", nivel: 1),
            country("f", nivel: 1, categoria: "africa"),
            country("g", nivel: 2)
        ]
        let index = byId(catalog)
        let answer = catalog[0]
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let wrong = FlagsEngine.distractors(for: answer, in: catalog, byId: index, using: &generator).map { $0.id }
            XCTAssertTrue(wrong.contains("b"), "similar fora dos distratores, seed \(seed)")
            XCTAssertFalse(wrong.contains("g"), "similar de outro nível entrou, seed \(seed)")
            XCTAssertFalse(wrong.contains("a"), "a própria resposta entrou, seed \(seed)")
            XCTAssertEqual(Set(wrong).count, wrong.count, "distrator repetido, seed \(seed)")
            XCTAssertEqual(wrong.count, FlagsEngine.optionCount - 1)
        }
    }

    func testSameContinentComesBeforeTheRestOfTheLevel() {
        let catalog = [
            country("a", nivel: 1),
            country("c", nivel: 1),
            country("f", nivel: 1, categoria: "africa"),
            country("h", nivel: 1, categoria: "africa"),
            country("i", nivel: 1, categoria: "asia")
        ]
        let index = byId(catalog)
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let wrong = FlagsEngine.distractors(for: catalog[0], in: catalog, byId: index, using: &generator).map { $0.id }
            XCTAssertTrue(wrong.contains("c"), "mesmo continente ficou de fora, seed \(seed)")
            XCTAssertEqual(wrong.count, 3)
        }
    }

    // MARK: - Pontuação, emoji e texto

    func testPenaltyFollowsTheSpec() {
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 0, paidHintsUsed: 0), 0)
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 1, paidHintsUsed: 0), 25)
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 0, paidHintsUsed: 1), 15, "dica 2")
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 0, paidHintsUsed: 2), 30, "dicas 2 e 3")
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 0, paidHintsUsed: 3), 50, "dicas 2 e 3 e letra")
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 1, paidHintsUsed: 2), 55)
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 2, paidHintsUsed: 3), 100)
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: 0, paidHintsUsed: 9), 50, "uso acima do limite")
        XCTAssertEqual(FlagsEngine.penalty(wrongGuesses: -1, paidHintsUsed: -1), 0, "valores negativos")
    }

    func testFlagEmojiUsesRegionalIndicators() {
        let brazil = FlagsEngine.flagEmoji(iso: "br")
        XCTAssertEqual(brazil?.unicodeScalars.map { $0.value }, [0x1F1E7, 0x1F1F7])
        XCTAssertEqual(FlagsEngine.flagEmoji(iso: "US")?.unicodeScalars.map { $0.value }, [0x1F1FA, 0x1F1F8])
        XCTAssertNil(FlagsEngine.flagEmoji(iso: ""))
        XCTAssertNil(FlagsEngine.flagEmoji(iso: "BRA"))
        XCTAssertNil(FlagsEngine.flagEmoji(iso: "B1"))
    }

    func testColorDescriptionNamesColorsWithoutTheCountry() {
        XCTAssertEqual(
            FlagsEngine.colorDescription(["verde", "amarelo", "azul", "branco"]),
            "Cores: verde, amarelo, azul e branco."
        )
        XCTAssertEqual(FlagsEngine.colorDescription(["azul"]), "Cor: azul.")
        XCTAssertEqual(FlagsEngine.colorDescription([]), "Cores não informadas.")
    }

    func testFirstLetterIsUppercased() {
        XCTAssertEqual(FlagsEngine.firstLetter(of: "brasil"), "B")
        XCTAssertEqual(FlagsEngine.firstLetter(of: "Ilhas Salomão"), "I")
        XCTAssertEqual(FlagsEngine.firstLetter(of: ""), "")
    }

    // MARK: - Resumo parcial (sair no meio)

    func testResumoParcialSemRodadaResolvidaEZero() {
        let summary = FlagsEngine.partialSummary(results: [])
        XCTAssertEqual(summary.score, 0)
        XCTAssertEqual(summary.max, 0)
        XCTAssertEqual(summary.roundsResolved, 0)
    }

    func testResumoParcialSomaSoAsRodadasResolvidas() {
        let results = [
            FlagsRoundResult(points: 100, correct: true),
            FlagsRoundResult(points: 0, correct: false),
            FlagsRoundResult(points: 60, correct: true),
        ]
        let summary = FlagsEngine.partialSummary(results: results)
        XCTAssertEqual(summary.score, 160)
        XCTAssertEqual(summary.max, 300, "3 rodadas resolvidas x 100")
        XCTAssertEqual(summary.roundsResolved, 3)
    }

    func testResumoComDezRodadasBateComOMaximoDaPartida() {
        let results = Array(repeating: FlagsRoundResult(points: 100, correct: true), count: FlagsEngine.roundCount)
        let summary = FlagsEngine.partialSummary(results: results)
        XCTAssertEqual(summary.max, FlagsEngine.roundCount * FlagsEngine.maxRoundScore)
        XCTAssertEqual(summary.score, summary.max)
    }
}
