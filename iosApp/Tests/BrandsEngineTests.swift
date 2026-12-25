import XCTest
@testable import QuemSouEu

final class BrandsEngineTests: XCTestCase {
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

    private func brand(_ id: String, nivel: Int, categoria: String = "tecnologia") -> BrandsBrand {
        BrandsBrand(
            id: id,
            nome: id.uppercased(),
            aliases: [],
            categoria: categoria,
            nivel: nivel,
            pistas: ["pista 1", "pista 2", "pista 3", "pista 4"]
        )
    }

    /// Pontos de um acerto com as penalidades dadas, pela regra comum (piso de 10).
    private func score(wrong: Int, paidClues: Int, letter: Bool) -> Int {
        SubGameScoring.roundScore(
            penalty: BrandsEngine.penalty(wrongGuesses: wrong, paidClues: paidClues, letterUsed: letter),
            correct: true
        )
    }

    // MARK: - Pontuação

    func testScoreMatchesTheSpecExamples() {
        XCTAssertEqual(score(wrong: 0, paidClues: 0, letter: false), 100)
        XCTAssertEqual(score(wrong: 1, paidClues: 0, letter: false), 75)
        XCTAssertEqual(score(wrong: 0, paidClues: 2, letter: false), 70)
        XCTAssertEqual(score(wrong: 1, paidClues: 2, letter: false), 45)
        // Pistas 2 a 4, letra e dois erros: 100 - 45 - 50 - 20 = -15, com piso de 10.
        XCTAssertEqual(score(wrong: 2, paidClues: 3, letter: true), 10)
    }

    func testPaidCluesStopAtThree() {
        XCTAssertEqual(BrandsEngine.penalty(wrongGuesses: 0, paidClues: 9, letterUsed: false), 45)
        XCTAssertEqual(BrandsEngine.penalty(wrongGuesses: 0, paidClues: -2, letterUsed: false), 0)
    }

    func testPartialSummaryCountsOnlyResolvedRounds() {
        let results = [
            BrandsRoundResult(points: 100, correct: true),
            BrandsRoundResult(points: 75, correct: true),
            BrandsRoundResult(points: 0, correct: false)
        ]
        let summary = BrandsEngine.partialSummary(results: results)
        XCTAssertEqual(summary.score, 175)
        XCTAssertEqual(summary.max, 300)
        XCTAssertEqual(summary.roundsResolved, 3)
    }

    func testLevelForRoundMatchesTheSpec() {
        XCTAssertEqual([1, 2, 3].map { BrandsEngine.level(forRound: $0) }, [1, 1, 1])
        XCTAssertEqual([4, 5, 6, 7].map { BrandsEngine.level(forRound: $0) }, [2, 2, 2, 2])
        XCTAssertEqual([8, 9, 10].map { BrandsEngine.level(forRound: $0) }, [3, 3, 3])
    }

    func testFirstLetterIsUppercaseAndAccentAware() {
        XCTAssertEqual(BrandsEngine.firstLetter(of: "itaú"), "I")
        XCTAssertEqual(BrandsEngine.firstLetter(of: "Pão de Açúcar"), "P")
    }

    // MARK: - Distratores

    func testDistractorsStayInTheSectorAndPreferTheSameLevel() {
        let catalog = [
            brand("a", nivel: 1, categoria: "carros"),
            brand("b", nivel: 1, categoria: "carros"),
            brand("c", nivel: 2, categoria: "carros"),
            brand("d", nivel: 2, categoria: "carros"),
            brand("e", nivel: 3, categoria: "carros"),
            brand("f", nivel: 1, categoria: "moda"),
            brand("g", nivel: 1, categoria: "moda"),
            brand("h", nivel: 1, categoria: "moda")
        ]
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let wrong = BrandsEngine.distractors(for: catalog[0], in: catalog, using: &generator)
            XCTAssertEqual(wrong.count, 3, "seed \(seed)")
            XCTAssertTrue(wrong.allSatisfy { $0.categoria == "carros" }, "setor errado, seed \(seed)")
            XCTAssertTrue(wrong.contains { $0.id == "b" }, "mesmo nível ficou de fora, seed \(seed)")
            XCTAssertFalse(wrong.contains { $0.id == "a" }, "a própria resposta entrou, seed \(seed)")
            XCTAssertEqual(Set(wrong.map { $0.id }).count, wrong.count, "distrator repetido, seed \(seed)")
        }
    }

    // MARK: - Partida no banco real

    func testEveryMatchHasTenRoundsWithFourOptionsFromTheSector() throws {
        let catalog = try BrandsCatalog.load()
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let rounds = BrandsEngine.makeMatch(from: catalog, using: &generator)
            XCTAssertEqual(rounds.count, BrandsEngine.roundCount, "seed \(seed)")
            for round in rounds {
                let ids = round.options.map { $0.id }
                XCTAssertEqual(ids.count, BrandsEngine.optionCount, "seed \(seed), rodada \(round.number)")
                XCTAssertEqual(Set(ids).count, ids.count, "opções repetidas, seed \(seed), rodada \(round.number)")
                XCTAssertTrue(ids.contains(round.answer.id), "resposta fora das opções, seed \(seed), rodada \(round.number)")
                XCTAssertTrue(
                    round.options.allSatisfy { $0.categoria == round.answer.categoria },
                    "opção de outro setor, seed \(seed), rodada \(round.number)"
                )
            }
        }
    }

    func testAnswersAreNotRepeatedAndFollowTheDifficultyBands() throws {
        let catalog = try BrandsCatalog.load()
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let rounds = BrandsEngine.makeMatch(from: catalog, using: &generator)
            let answers = rounds.map { $0.answer.id }
            XCTAssertEqual(Set(answers).count, answers.count, "marca repetida na partida, seed \(seed)")
            for round in rounds {
                XCTAssertEqual(round.answer.nivel, round.level, "rodada \(round.number) fora do nível, seed \(seed)")
                XCTAssertEqual(round.level, BrandsEngine.level(forRound: round.number))
            }
        }
    }

    func testSameSeedGivesTheSameMatch() throws {
        let catalog = try BrandsCatalog.load()
        var first = SeededGenerator(seed: 7)
        var second = SeededGenerator(seed: 7)
        let a = BrandsEngine.makeMatch(from: catalog, using: &first)
        let b = BrandsEngine.makeMatch(from: catalog, using: &second)
        XCTAssertEqual(a, b)
    }

    // MARK: - Marca do dia

    func testDailyBrandIsTheSameForEveryoneOnTheDay() throws {
        let catalog = try BrandsCatalog.load()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        var first = SeededGenerator(seed: 1)
        var second = SeededGenerator(seed: 2)
        let roundA = BrandsEngine.dailyRound(from: catalog, date: date, using: &first)
        let roundB = BrandsEngine.dailyRound(from: catalog, date: date, using: &second)
        let a = try XCTUnwrap(roundA)
        let b = try XCTUnwrap(roundB)

        XCTAssertEqual(a.answer.id, b.answer.id)
        let ordered = catalog.sorted { $0.id < $1.id }
        XCTAssertEqual(a.answer.id, ordered[SubGameScoring.dailyIndex(count: ordered.count, date: date)].id)
        XCTAssertEqual(a.options.count, BrandsEngine.optionCount)
        XCTAssertTrue(a.options.contains(a.answer))
        XCTAssertTrue(a.options.allSatisfy { $0.categoria == a.answer.categoria })
    }

    func testDailyBrandIsNilForAnEmptyBank() {
        var generator = SeededGenerator(seed: 3)
        let round = BrandsEngine.dailyRound(from: [], using: &generator)
        XCTAssertNil(round)
    }

    func testDailyStoreRemembersTheBrasiliaDay() throws {
        let suite = "brands-daily-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
        }
        let day = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertFalse(BrandsDailyStore.hasPlayed(today: day, defaults: defaults))
        BrandsDailyStore.markPlayed(on: day, defaults: defaults)
        XCTAssertTrue(BrandsDailyStore.hasPlayed(today: day, defaults: defaults))
        XCTAssertFalse(BrandsDailyStore.hasPlayed(today: day.addingTimeInterval(3 * 86_400), defaults: defaults))
    }

    // MARK: - Dados reais (Resources/SubGames/logos.json)

    func testEveryBrandHasFourCluesAndTheBankHasOneHundred() throws {
        let catalog = try BrandsCatalog.load()
        XCTAssertGreaterThanOrEqual(catalog.count, 100)
        for brand in catalog {
            XCTAssertEqual(brand.pistas.count, BrandsCatalog.clueCount, brand.id)
            XCTAssertTrue(brand.pistas.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }, brand.id)
        }
    }

    /// Regressão da curadoria: nenhuma pista pode citar o nome ou um alias de 4 letras ou mais.
    /// A comparação ignora caixa, acento e pontuação, igual ao NearMiss.
    func testNoClueRevealsTheBrandName() throws {
        let catalog = try BrandsCatalog.load()
        for brand in catalog {
            for name in [brand.nome] + brand.aliases {
                let target = String(NearMiss.compact(name))
                guard target.count >= 4 else {
                    continue
                }
                for (position, clue) in brand.pistas.enumerated() {
                    let revealed = String(NearMiss.compact(clue)).contains(target)
                    XCTAssertFalse(revealed, "\(brand.id): pista \(position + 1) cita \"\(name)\"")
                }
            }
        }
    }

    func testEverySectorHasEnoughBrandsForThreeDistractors() throws {
        let catalog = try BrandsCatalog.load()
        let counts = Dictionary(grouping: catalog, by: { $0.categoria }).mapValues { $0.count }
        for (sector, count) in counts {
            XCTAssertGreaterThanOrEqual(count, BrandsEngine.optionCount, "setor \(sector) pequeno demais")
        }
    }
}
