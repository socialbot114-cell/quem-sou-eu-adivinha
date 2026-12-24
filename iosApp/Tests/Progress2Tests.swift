import XCTest
@testable import QuemSouEu

final class Progress2Tests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName = ""
    private let calendar = ProgressRules.brasilia()

    /// Relógio ajustável para o hub. Quem altera `date` simula o passar do tempo.
    private final class TestClock {
        var date: Date

        init(_ date: Date) {
            self.date = date
        }
    }

    override func setUp() {
        super.setUp()
        suiteName = "Progress2Tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = ""
        super.tearDown()
    }

    /// Data no fuso de Brasília (meio-dia por padrão).
    private func brasilia(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// Número do dia de Brasília. 2026-09-07 é segunda-feira (conferido em `testSegundaEhInicioDaSemana`).
    private func dayNumber(_ year: Int, _ month: Int, _ day: Int) -> Int {
        ProgressRules.dayNumber(for: brasilia(year, month, day), calendar: calendar)
    }

    @MainActor
    private func achievement(_ hub: ProgressHub, _ id: String) -> Achievement? {
        hub.achievements.first(where: { $0.id == id })
    }

    // MARK: - Calendário

    func testSegundaEhInicioDaSemana() {
        let monday = dayNumber(2026, 9, 7)
        XCTAssertEqual(calendar.component(.weekday, from: brasilia(2026, 9, 7)), 2)
        XCTAssertEqual(ProgressRules.weekStart(ofDay: monday + 6, calendar: calendar), monday)
        XCTAssertEqual(ProgressRules.weekStart(ofDay: monday + 7, calendar: calendar), monday + 7)
    }

    func testTemporadasPelaDataEJanelaDaCopa() {
        XCTAssertEqual(
            ProgressRules.activeSeasonKeys(on: brasilia(2026, 6, 15), calendar: calendar),
            ["festa-junina-2026", "copa-2026"]
        )
        XCTAssertEqual(ProgressRules.activeSeasonKeys(on: brasilia(2026, 9, 7), calendar: calendar), [])
        let copa = ProgressRules.seasons.first(where: { $0.id == "copa" })!
        let window = ProgressRules.seasonWindow(copa, year: 2026, calendar: calendar)
        XCTAssertEqual(calendar.component(.month, from: window.end), 7)
        XCTAssertEqual(calendar.component(.day, from: window.end), 31)
    }

    // MARK: - Nível e XP

    func testNivelSobeACada100XP() {
        XCTAssertEqual(ProgressRules.level(forXP: 0), 0)
        XCTAssertEqual(ProgressRules.level(forXP: 99), 0)
        XCTAssertEqual(ProgressRules.level(forXP: 100), 1)
        XCTAssertEqual(ProgressRules.level(forXP: 1_000), 10)
        XCTAssertEqual(ProgressRules.levelProgress(forXP: 150), 0.5, accuracy: 0.0001)
    }

    func testTituloPorFaixaDeNivel() {
        XCTAssertEqual(ProgressRules.title(forLevel: 0), "Curioso")
        XCTAssertEqual(ProgressRules.title(forLevel: 4), "Curioso")
        XCTAssertEqual(ProgressRules.title(forLevel: 5), "Explorador")
        XCTAssertEqual(ProgressRules.title(forLevel: 9), "Explorador")
        XCTAssertEqual(ProgressRules.title(forLevel: 10), "Detetive")
        XCTAssertEqual(ProgressRules.title(forLevel: 19), "Detetive")
        XCTAssertEqual(ProgressRules.title(forLevel: 20), "Mestre")
    }

    func testXPPorEvento() {
        XCTAssertEqual(ProgressRules.xp(for: .roundFinished(kind: .flags, itemID: "br", correct: true, score: 100, usedHints: 0)), 10)
        XCTAssertEqual(ProgressRules.xp(for: .roundFinished(kind: .flags, itemID: "br", correct: false, score: 0, usedHints: 0)), 0)
        XCTAssertEqual(ProgressRules.xp(for: .gameFinished(kind: .hangman, score: 300, maxScore: 500)), 20)
        XCTAssertEqual(ProgressRules.xp(for: .dailyCompleted(kind: .movies)), 30)
    }

    @MainActor
    func testHubSobeDeNivelComOXPDasRodadas() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        for index in 0..<50 {
            hub.record(.roundFinished(kind: .flags, itemID: "pais-\(index)", correct: true, score: 100, usedHints: 0))
        }
        XCTAssertEqual(hub.xp, 500)
        XCTAssertEqual(hub.level, 5)
        XCTAssertEqual(hub.title, "Explorador")
        XCTAssertEqual(hub.levelProgress, 0, accuracy: 0.0001)
    }

    @MainActor
    func testXPDeRodadaPartidaEDesafioDoDia() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        hub.record(.roundFinished(kind: .flags, itemID: "br", correct: true, score: 100, usedHints: 0))
        hub.record(.roundFinished(kind: .flags, itemID: "fr", correct: false, score: 0, usedHints: 0))
        hub.record(.gameFinished(kind: .flags, score: 100, maxScore: 200))
        hub.record(.dailyCompleted(kind: .hangman))
        // 10 (acerto) + 0 (erro) + 20 (partida) + 30 (desafio do dia)
        XCTAssertEqual(hub.xp, 60)
    }

    // MARK: - Sequência com folga

    func testFolgaDaSemanaCobreUmDiaSemQuebrar() {
        let monday = dayNumber(2026, 9, 7)
        var state = ProgressRules.StreakState()
        state = ProgressRules.applyPlay(state, day: monday, calendar: calendar)
        state = ProgressRules.applyPlay(state, day: monday + 1, calendar: calendar)
        // Quarta sem jogar: a folga da semana cobre o dia e a sequência vai a 3.
        state = ProgressRules.applyPlay(state, day: monday + 3, calendar: calendar)
        XCTAssertEqual(state.run, 3)
        XCTAssertEqual(ProgressRules.currentStreak(state, today: monday + 4, calendar: calendar), 3)
        XCTAssertFalse(ProgressRules.isGraceAvailable(forDay: monday + 4, in: state, calendar: calendar))
        // Sexta sem jogar, com a folga já usada nesta semana: a sequência quebra no sábado.
        XCTAssertEqual(ProgressRules.currentStreak(state, today: monday + 5, calendar: calendar), 0)
    }

    func testDoisDiasSemJogarQuebramASequencia() {
        let monday = dayNumber(2026, 9, 7)
        var state = ProgressRules.StreakState()
        for offset in 0...2 {
            state = ProgressRules.applyPlay(state, day: monday + offset, calendar: calendar)
        }
        // Quinta sem jogar: a folga ainda cobre (sequência 3 na sexta).
        XCTAssertEqual(ProgressRules.currentStreak(state, today: monday + 4, calendar: calendar), 3)
        // Quinta e sexta sem jogar: dois dias seguidos quebram, mesmo com a folga disponível.
        XCTAssertEqual(ProgressRules.currentStreak(state, today: monday + 5, calendar: calendar), 0)
        state = ProgressRules.applyPlay(state, day: monday + 5, calendar: calendar)
        XCTAssertEqual(state.run, 1)
    }

    func testFolgaVoltaNaSemanaSeguinte() {
        let monday = dayNumber(2026, 9, 7)
        var state = ProgressRules.StreakState()
        for day in [monday, monday + 2, monday + 3, monday + 4, monday + 5, monday + 6] {
            state = ProgressRules.applyPlay(state, day: day, calendar: calendar)
        }
        // A terça sem jogar usou a folga desta semana.
        XCTAssertEqual(state.run, 6)
        XCTAssertFalse(ProgressRules.isGraceAvailable(forDay: monday + 6, in: state, calendar: calendar))
        // Na semana seguinte a folga volta: segunda sem jogar, terça joga e a sequência continua.
        XCTAssertTrue(ProgressRules.isGraceAvailable(forDay: monday + 7, in: state, calendar: calendar))
        state = ProgressRules.applyPlay(state, day: monday + 8, calendar: calendar)
        XCTAssertEqual(state.run, 7)
    }

    @MainActor
    func testHubMantemSequenciaComFolgaERestauraAoReabrir() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        hub.record(.gameFinished(kind: .hangman, score: 10, maxScore: 100))
        clock.date = brasilia(2026, 9, 9) // quarta; terça foi o dia sem jogar
        hub.record(.gameFinished(kind: .hangman, score: 40, maxScore: 100))
        XCTAssertEqual(hub.streak.current, 2)
        XCTAssertEqual(hub.streak.best, 2)
        XCTAssertFalse(hub.streak.graceAvailable)
        XCTAssertEqual(hub.streak.days.count, 2)

        let restored = ProgressHub(defaults: defaults, now: { clock.date })
        XCTAssertEqual(restored.xp, hub.xp)
        XCTAssertEqual(restored.streak.current, 2)
        XCTAssertEqual(restored.weeklySummary.bestGame, GameRecord(kind: .hangman, score: 40, maxScore: 100))

        clock.date = brasilia(2026, 9, 12) // sábado; quinta e sexta sem jogar
        restored.refresh()
        XCTAssertEqual(restored.streak.current, 0)
    }

    // MARK: - Missões semanais

    func testMissoesTrocamNaSegunda() {
        let monday = dayNumber(2026, 9, 7)
        let thisWeek = ProgressRules.weeklyMissionDefinitions(weekStart: monday).map { $0.id }
        let nextWeek = ProgressRules.weeklyMissionDefinitions(weekStart: monday + 7).map { $0.id }
        XCTAssertEqual(thisWeek.count, 3)
        XCTAssertEqual(Set(thisWeek).count, 3)
        XCTAssertNotEqual(thisWeek, nextWeek)
    }

    @MainActor
    func testMissoesESemanaZeramNaSegundaFeira() {
        let clock = TestClock(brasilia(2026, 9, 6, hour: 22)) // domingo
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        for index in 0..<10 {
            hub.record(.roundFinished(kind: .flags, itemID: "pais-\(index)", correct: true, score: 100, usedHints: 0))
        }
        XCTAssertEqual(hub.weeklySummary.hits, 10)
        XCTAssertEqual(hub.weeklySummary.activeDays, 1)
        let sundayIDs = hub.missions.map { $0.id }

        clock.date = brasilia(2026, 9, 7, hour: 8) // segunda
        hub.refresh()
        XCTAssertEqual(hub.weeklySummary.hits, 0)
        XCTAssertEqual(hub.weeklySummary.games, 0)
        XCTAssertTrue(hub.missions.allSatisfy { $0.current == 0 })
        XCTAssertNotEqual(hub.missions.map { $0.id }, sundayIDs)
    }

    // MARK: - Erros para revisar

    @MainActor
    func testErroNaoDuplicaERemoveAoAcertarDeNovo() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        hub.record(.roundFinished(kind: .flags, itemID: "br", correct: false, score: 0, usedHints: 0))
        clock.date = brasilia(2026, 9, 7, hour: 13)
        hub.record(.roundFinished(kind: .flags, itemID: "br", correct: false, score: 0, usedHints: 0))
        XCTAssertEqual(hub.mistakes.count, 1)

        // O mesmo item em outro jogo não é duplicata.
        hub.record(.roundFinished(kind: .movies, itemID: "br", correct: false, score: 0, usedHints: 0))
        XCTAssertEqual(hub.mistakes.count, 2)

        // Acertar de novo remove só o erro daquele jogo.
        hub.record(.roundFinished(kind: .flags, itemID: "br", correct: true, score: 100, usedHints: 0))
        XCTAssertEqual(hub.mistakes.count, 1)
        XCTAssertEqual(hub.mistakes.first?.kind, SubGameKind.movies)
        XCTAssertNotNil(achievement(hub, "revisor-1")?.unlockedAt)
    }

    @MainActor
    func testErrosTemLimiteDe200ComOMaisRecenteNoTopo() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        for index in 0..<205 {
            hub.record(.roundFinished(kind: .brands, itemID: "marca-\(index)", correct: false, score: 0, usedHints: 0))
        }
        XCTAssertEqual(hub.mistakes.count, 200)
        XCTAssertEqual(hub.mistakes.first?.itemID, "marca-204")
        XCTAssertFalse(hub.mistakes.contains(where: { $0.itemID == "marca-0" }))
    }

    // MARK: - Conquistas

    @MainActor
    func testCatalogoTemPeloMenos24ConquistasUnicas() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        let ids = hub.achievements.map { $0.id }
        XCTAssertGreaterThanOrEqual(ids.count, 24)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertTrue(hub.achievements.allSatisfy { $0.unlockedAt == nil })
    }

    @MainActor
    func testConquistaDesbloqueiaUmaVezComAPrimeiraData() {
        let clock = TestClock(brasilia(2026, 9, 7, hour: 10))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        let firstDay = clock.date
        hub.record(.gameFinished(kind: .flags, score: 50, maxScore: 100))
        XCTAssertEqual(achievement(hub, "primeira-partida")?.unlockedAt, firstDay)
        XCTAssertEqual(achievement(hub, "primeira-partida")?.progress ?? -1, 1, accuracy: 0.0001)

        clock.date = brasilia(2026, 9, 8, hour: 10)
        hub.record(.gameFinished(kind: .flags, score: 60, maxScore: 100))
        // A data da primeira vez não muda, e a conquista de 10 partidas ainda não vale.
        XCTAssertEqual(achievement(hub, "primeira-partida")?.unlockedAt, firstDay)
        XCTAssertEqual(achievement(hub, "dez-partidas")?.progress ?? -1, 0.2, accuracy: 0.0001)
        XCTAssertNil(achievement(hub, "dez-partidas")?.unlockedAt)
    }

    @MainActor
    func testSequenciaDeDezAcertosDesbloqueiaSemErroNoMeio() {
        let clock = TestClock(brasilia(2026, 9, 7))
        let hub = ProgressHub(defaults: defaults, now: { clock.date })
        for index in 0..<9 {
            hub.record(.roundFinished(kind: .flags, itemID: "a-\(index)", correct: true, score: 100, usedHints: 0))
        }
        hub.record(.roundFinished(kind: .flags, itemID: "erro", correct: false, score: 0, usedHints: 0))
        for index in 0..<9 {
            hub.record(.roundFinished(kind: .flags, itemID: "b-\(index)", correct: true, score: 100, usedHints: 0))
        }
        XCTAssertNil(achievement(hub, "sequencia-10")?.unlockedAt)
        hub.record(.roundFinished(kind: .flags, itemID: "b-9", correct: true, score: 100, usedHints: 0))
        XCTAssertNotNil(achievement(hub, "sequencia-10")?.unlockedAt)
    }
}
