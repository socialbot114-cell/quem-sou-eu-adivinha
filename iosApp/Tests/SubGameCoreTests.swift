import XCTest
@testable import QuemSouEu

final class SubGameCoreTests: XCTestCase {

    // MARK: - roundScore

    func testAcertoSemPenalidadeVale100() {
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 0, correct: true), 100)
    }

    func testAcertoDescontaAPenalidade() {
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 25, correct: true), 75)
        XCTAssertEqual(SubGameScoring.roundScore(base: 200, penalty: 50, correct: true), 150)
    }

    func testAcertoNuncaFicaAbaixoDoPiso() {
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 95, correct: true), 10)
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 500, correct: true), 10)
    }

    func testErroOuPulouValeZero() {
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 0, correct: false), 0)
        XCTAssertEqual(SubGameScoring.roundScore(penalty: 25, correct: false), 0)
    }

    // MARK: - dailyIndex

    func testDailyIndexFicaNaFaixa() {
        var dates: [Date] = []
        for day in 1...31 {
            dates.append(saoPauloDate(2026, 1, day))
        }
        dates.append(saoPauloDate(2025, 6, 15))
        dates.append(saoPauloDate(2027, 3, 1))

        for count in [1, 2, 120, 650] {
            for date in dates {
                let index = SubGameScoring.dailyIndex(count: count, date: date)
                XCTAssertTrue((0..<count).contains(index), "count \(count), índice \(index)")
            }
        }
    }

    func testDailyIndexEhDeterministicoNoMesmoDia() {
        let morning = saoPauloDate(2026, 7, 4, hour: 9)
        let night = saoPauloDate(2026, 7, 4, hour: 23)
        let first = SubGameScoring.dailyIndex(count: 650, date: morning)

        XCTAssertEqual(first, SubGameScoring.dailyIndex(count: 650, date: morning))
        XCTAssertEqual(first, SubGameScoring.dailyIndex(count: 650, date: night))
    }

    func testDailyIndexSegueDiasVezes311() {
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2026, 1, 1)), 0)
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2026, 1, 2)), 311)
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2026, 1, 3)), 622)
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2026, 1, 4)), 283)
    }

    func testDailyIndexUsaODiaDeSaoPauloNaVirada() {
        // 2025-12-31 23:30 em São Paulo é o dia -1: (-311) mod 650 = 339.
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2025, 12, 31, hour: 23, minute: 30)), 339)
        // 2026-01-01 00:30 em São Paulo é o dia 0.
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2026, 1, 1, hour: 0, minute: 30)), 0)
    }

    func testDailyIndexNaoFicaNegativoAntesDe2026() {
        // 2025-01-01 é o dia -365: (-365 × 311) mod 650 = 235.
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 650, date: saoPauloDate(2025, 1, 1)), 235)
    }

    func testDailyIndexComContagemZeroDevolveZero() {
        XCTAssertEqual(SubGameScoring.dailyIndex(count: 0, date: saoPauloDate(2026, 1, 2)), 0)
    }

    // MARK: - SubGameStats

    @MainActor
    func testEstatisticasComecamZeradas() {
        let stats = SubGameStats(defaults: isolatedDefaults())

        for kind in SubGameKind.allCases {
            XCTAssertEqual(stats.played(kind), 0)
            XCTAssertEqual(stats.best(kind), 0)
            XCTAssertEqual(stats.streak(kind), 0)
        }
    }

    @MainActor
    func testRecordContaJogadasEGuardaAMelhorPontuacao() {
        let stats = SubGameStats(defaults: isolatedDefaults())

        stats.record(kind: .flags, score: 50, correct: true)
        stats.record(kind: .flags, score: 80, correct: true)
        stats.record(kind: .flags, score: 0, correct: false)

        XCTAssertEqual(stats.played(.flags), 3)
        XCTAssertEqual(stats.best(.flags), 80)
    }

    @MainActor
    func testMelhorPontuacaoNaoDesce() {
        let stats = SubGameStats(defaults: isolatedDefaults())

        stats.record(kind: .hangman, score: 80, correct: true)
        stats.record(kind: .hangman, score: 20, correct: true)

        XCTAssertEqual(stats.best(.hangman), 80)
    }

    @MainActor
    func testSequenciaCresceComAcertoEZeraNoErro() {
        let stats = SubGameStats(defaults: isolatedDefaults())

        stats.record(kind: .movies, score: 60, correct: true)
        stats.record(kind: .movies, score: 60, correct: true)
        XCTAssertEqual(stats.streak(.movies), 2)

        stats.record(kind: .movies, score: 0, correct: false)
        XCTAssertEqual(stats.streak(.movies), 0)

        stats.record(kind: .movies, score: 40, correct: true)
        XCTAssertEqual(stats.streak(.movies), 1)
    }

    @MainActor
    func testEstatisticasSaoSeparadasPorTipo() {
        let stats = SubGameStats(defaults: isolatedDefaults())

        stats.record(kind: .hangman, score: 90, correct: true)
        stats.record(kind: .flags, score: 0, correct: false)

        XCTAssertEqual(stats.played(.hangman), 1)
        XCTAssertEqual(stats.best(.hangman), 90)
        XCTAssertEqual(stats.streak(.hangman), 1)

        XCTAssertEqual(stats.played(.flags), 1)
        XCTAssertEqual(stats.best(.flags), 0)
        XCTAssertEqual(stats.streak(.flags), 0)

        XCTAssertEqual(stats.played(.brands), 0)
    }

    @MainActor
    func testValoresPersistemEntreInstancias() {
        let defaults = isolatedDefaults()
        let first = SubGameStats(defaults: defaults)
        first.record(kind: .hangman, score: 70, correct: true)
        first.record(kind: .hangman, score: 40, correct: true)

        let second = SubGameStats(defaults: defaults)

        XCTAssertEqual(second.played(.hangman), 2)
        XCTAssertEqual(second.best(.hangman), 70)
        XCTAssertEqual(second.streak(.hangman), 2)
    }

    @MainActor
    func testGravaNaChaveDoStorage() {
        let defaults = isolatedDefaults()
        let stats = SubGameStats(defaults: defaults)

        stats.record(kind: .flags, score: 10, correct: true)

        XCTAssertNotNil(defaults.data(forKey: "subgame.stats.v1"))
    }

    @MainActor
    func testDadosCorrompidosViramPadrao() {
        let defaults = isolatedDefaults()
        defaults.set(Data("isto não é json".utf8), forKey: "subgame.stats.v1")

        let stats = SubGameStats(defaults: defaults)

        XCTAssertEqual(stats.played(.flags), 0)
        XCTAssertEqual(stats.best(.flags), 0)
        XCTAssertEqual(stats.streak(.flags), 0)
    }

    // MARK: - Auxiliares

    /// UserDefaults com nome próprio para cada teste. Não toca o domínio padrão do app; é apagado ao fim do teste.
    private func isolatedDefaults() -> UserDefaults {
        let suite = "SubGameCoreTests.\(UUID().uuidString)"
        addTeardownBlock {
            let leftover = UserDefaults(suiteName: suite)
            leftover?.removePersistentDomain(forName: suite)
        }
        guard let defaults = UserDefaults(suiteName: suite) else {
            fatalError("UserDefaults de teste indisponível para \(suite)")
        }
        return defaults
    }

    /// Meio-dia (ou a hora dada) no fuso America/Sao_Paulo, o mesmo fuso usado por `dailyIndex`.
    private func saoPauloDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current

        var parts = DateComponents()
        parts.year = year
        parts.month = month
        parts.day = day
        parts.hour = hour
        parts.minute = minute

        guard let date = calendar.date(from: parts) else {
            fatalError("Data de teste inválida: \(year)-\(month)-\(day)")
        }
        return date
    }
}
