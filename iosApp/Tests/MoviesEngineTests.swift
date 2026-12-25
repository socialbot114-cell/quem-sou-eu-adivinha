import XCTest
@testable import QuemSouEu

final class MoviesEngineTests: XCTestCase {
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

    private func catalogFilm(_ id: String) throws -> MoviesFilm {
        let catalog = try MoviesCatalog.load()
        return try XCTUnwrap(catalog.first(where: { $0.id == id }), "\(id) fora do banco")
    }

    // MARK: - Pontuação

    func testPenaltyMatchesSpecExamples() {
        // Só a linha 1 e dois erros: 100 - 40 = 60.
        XCTAssertEqual(SubGameScoring.roundScore(penalty: MoviesEngine.penalty(wrongGuesses: 2, extraLines: 0, genreShown: false, decadeShown: false), correct: true), 60)
        // Linhas 2 e 3 mais gênero: 100 - 10 - 10 - 15 = 65.
        XCTAssertEqual(SubGameScoring.roundScore(penalty: MoviesEngine.penalty(wrongGuesses: 0, extraLines: 2, genreShown: true, decadeShown: false), correct: true), 65)
        // Linha 2, década e um erro: 100 - 10 - 15 - 20 = 55.
        XCTAssertEqual(SubGameScoring.roundScore(penalty: MoviesEngine.penalty(wrongGuesses: 1, extraLines: 1, genreShown: false, decadeShown: true), correct: true), 55)
    }

    func testScoreFloorIsTenAndWrongRoundIsZero() {
        let worst = MoviesEngine.penalty(wrongGuesses: 2, extraLines: 2, genreShown: true, decadeShown: true)
        XCTAssertEqual(SubGameScoring.roundScore(penalty: worst, correct: true), 10)
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 0, correct: false), 0)
    }

    func testPenaltyClampsOutOfRangeInputs() {
        XCTAssertEqual(MoviesEngine.penalty(wrongGuesses: -1, extraLines: 9, genreShown: false, decadeShown: false), 20)
    }

    func testPartialSummaryUsesResolvedRounds() {
        let results = [MoviesRoundResult(points: 60, correct: true), MoviesRoundResult(points: 0, correct: false)]
        let summary = MoviesEngine.partialSummary(results: results)
        XCTAssertEqual(summary.score, 60)
        XCTAssertEqual(summary.max, 200)
        XCTAssertEqual(summary.roundsResolved, 2)
    }

    // MARK: - Níveis e sorteio

    func testLevelsFollowRoundNumber() {
        let levels = (1...MoviesEngine.roundCount).map { MoviesEngine.level(forRound: $0) }
        XCTAssertEqual(levels, [1, 1, 1, 2, 2, 2, 3, 3])
    }

    func testEveryMatchHasEightUniqueFilmsInLevelOrder() throws {
        let catalog = try MoviesCatalog.load()
        for seed in seeds {
            var generator = SeededGenerator(seed: seed)
            let match = MoviesEngine.makeMatch(from: catalog, using: &generator)
            XCTAssertEqual(match.count, MoviesEngine.roundCount, "seed \(seed)")
            XCTAssertEqual(match.map { $0.level }, [1, 1, 1, 2, 2, 2, 3, 3], "seed \(seed)")
            XCTAssertEqual(Set(match.map { $0.film.id }).count, match.count, "seed \(seed): título repetido")
            XCTAssertEqual(match.map { $0.number }, Array(1...MoviesEngine.roundCount), "seed \(seed)")
        }
    }

    func testSameSeedGivesSameMatch() throws {
        let catalog = try MoviesCatalog.load()
        var first = SeededGenerator(seed: 7)
        var second = SeededGenerator(seed: 7)
        let matchA = MoviesEngine.makeMatch(from: catalog, using: &first)
        let matchB = MoviesEngine.makeMatch(from: catalog, using: &second)
        XCTAssertEqual(matchA, matchB)
    }

    // MARK: - Normalização

    func testKeyIgnoresCaseAccentPunctuationSpacesAndLeadingArticle() {
        XCTAssertEqual(MoviesEngine.key("O Tubarão"), MoviesEngine.key("tubarao"))
        XCTAssertEqual(MoviesEngine.key("  Tropa   de Elite "), MoviesEngine.key("TROPA DE ELITE"))
        XCTAssertEqual(MoviesEngine.key("E.T. - O Extraterrestre"), MoviesEngine.key("ET o extraterrestre"))
        XCTAssertEqual(MoviesEngine.key("A Lista de Schindler"), "listadeschindler")
        XCTAssertNotEqual(MoviesEngine.key("Tubarão"), MoviesEngine.key("Tubarões"))
    }

    func testArticleAloneIsKept() {
        XCTAssertEqual(MoviesEngine.key("O"), "o")
    }

    // MARK: - Palpites

    func testJudgeAcceptsAnswerAndAliasesInAnyForm() throws {
        let answer = try catalogFilm("cidade-de-deus")
        let catalog = try MoviesCatalog.load()
        XCTAssertEqual(MoviesEngine.judge("Cidade de Deus", answer: answer, catalog: catalog), .correct)
        XCTAssertEqual(MoviesEngine.judge("cidade de deus", answer: answer, catalog: catalog), .correct)
        XCTAssertEqual(MoviesEngine.judge("A Cidade de Deus", answer: answer, catalog: catalog), .correct)
    }

    func testJudgeReportsAnotherBankTitleAsWrong() throws {
        let answer = try catalogFilm("cidade-de-deus")
        let other = try catalogFilm("tropa-de-elite")
        let catalog = try MoviesCatalog.load()
        XCTAssertEqual(MoviesEngine.judge("Tropa de Elite", answer: answer, catalog: catalog), .wrong(other))
    }

    func testJudgeGivesNearMissForSpellingSlip() throws {
        let answer = try catalogFilm("cidade-de-deus")
        let catalog = try MoviesCatalog.load()
        guard case .nearMiss = MoviesEngine.judge("Cidade de Deos", answer: answer, catalog: catalog) else {
            return XCTFail("esperava quase-acerto")
        }
    }

    func testJudgeTextOutsideBankIsNotInList() throws {
        let answer = try catalogFilm("cidade-de-deus")
        let catalog = try MoviesCatalog.load()
        XCTAssertEqual(MoviesEngine.judge("Filme Inexistente Qualquer", answer: answer, catalog: catalog), .notInList)
        XCTAssertEqual(MoviesEngine.judge("   ", answer: answer, catalog: catalog), .notInList)
    }

    // MARK: - Sugestões

    func testSuggestionsNeedTwoLettersAndAreCapped() throws {
        let catalog = try MoviesCatalog.load()
        XCTAssertTrue(MoviesEngine.suggestions(for: "c", in: catalog, excluding: []).isEmpty)
        let many = MoviesEngine.suggestions(for: "de", in: catalog, excluding: [])
        XCTAssertEqual(many.count, MoviesEngine.suggestionLimit)
    }

    func testSuggestionsStartingWithQueryComeFirst() throws {
        let catalog = try MoviesCatalog.load()
        let found = MoviesEngine.suggestions(for: "tropa", in: catalog, excluding: [])
        XCTAssertEqual(found.first?.id, "tropa-de-elite")
    }

    func testSuggestionsSkipTriedTitles() throws {
        let catalog = try MoviesCatalog.load()
        let found = MoviesEngine.suggestions(for: "tropa", in: catalog, excluding: ["tropa-de-elite"])
        XCTAssertFalse(found.contains { $0.id == "tropa-de-elite" })
    }

    // MARK: - Filme do dia e rótulos

    func testDailyFilmIsStableForTheSameDay() throws {
        let catalog = try MoviesCatalog.load()
        var components = DateComponents()
        components.year = 2026
        components.month = 6
        components.day = 1
        components.hour = 12
        components.timeZone = TimeZone(identifier: "America/Sao_Paulo")
        let date = try XCTUnwrap(Calendar(identifier: .gregorian).date(from: components))
        let first = MoviesEngine.dailyFilm(from: catalog, date: date)
        let second = MoviesEngine.dailyFilm(from: Array(catalog.reversed()), date: date)
        XCTAssertNotNil(first)
        XCTAssertEqual(first, second, "a ordem do banco não deve mudar o filme do dia")
    }

    func testDecadeLabelUsesFirstYearOfDecade() {
        XCTAssertEqual(MoviesEngine.decadeLabel(ano: 2002), "anos 2000")
        XCTAssertEqual(MoviesEngine.decadeLabel(ano: 1936), "anos 1930")
    }

    func testDailyStoreMarksOnlyTheSameDay() throws {
        let suite = "movies-daily-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let today = Date()
        XCTAssertFalse(MoviesDailyStore.hasPlayed(today: today, defaults: defaults))
        MoviesDailyStore.markPlayed(on: today, defaults: defaults)
        XCTAssertTrue(MoviesDailyStore.hasPlayed(today: today, defaults: defaults))
        XCTAssertFalse(MoviesDailyStore.hasPlayed(today: today.addingTimeInterval(86_400 * 2), defaults: defaults))
    }

    // MARK: - Banco real

    func testCatalogHasDataForEveryRound() throws {
        let catalog = try MoviesCatalog.load()
        XCTAssertGreaterThanOrEqual(catalog.count, 150)
        for (level, minimum) in MoviesCatalog.minimumPerLevel {
            XCTAssertGreaterThanOrEqual(catalog.filter { $0.nivel == level }.count, minimum, "nível \(level)")
        }
    }

    func testEveryFilmHasThreeEmojiLinesInItsBand() throws {
        let catalog = try MoviesCatalog.load()
        let bands = [(3...4), (4...5), (5...6)]
        for item in catalog {
            XCTAssertEqual(item.pistas.count, MoviesEngine.clueLineCount, item.id)
            for (position, line) in item.pistas.enumerated() {
                let count = line.split(separator: " ").count
                XCTAssertTrue(bands[position].contains(count), "\(item.id): linha \(position + 1) com \(count) emojis")
            }
        }
    }

    func testEveryFilmHasYearWithinRangeAndGenreLabel() throws {
        let catalog = try MoviesCatalog.load()
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        for item in catalog {
            XCTAssertTrue((1900...currentYear).contains(item.extras.ano), "\(item.id): ano \(item.extras.ano)")
            XCTAssertFalse(item.extras.categoriaOriginal.isEmpty, item.id)
        }
    }
}
