import Foundation

/// Funções puras do progresso: nível, dias e semanas, sequência com folga, temporadas e missões.
/// Sem estado e sem UserDefaults. Todo cálculo de dia usa o fuso America/Sao_Paulo.
/// Dia = número de dias desde 2026-01-01 (Brasília). Semana = segunda-feira, em número de dia.
enum ProgressRules {
    static let xpPerLevel = 100
    static let xpPerCorrectRound = 10
    static let xpPerGame = 20
    static let xpPerDaily = 30
    static let maxMistakes = 200
    static let maxActiveDays = 60
    static let maxGraceWeeks = 8
    static let missionsPerWeek = 3

    // MARK: - Calendário e dias

    static func brasilia() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current
        return calendar
    }

    private static func anchorDay(_ calendar: Calendar) -> Date {
        let anchor = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))
        return calendar.startOfDay(for: anchor ?? Date(timeIntervalSince1970: 0))
    }

    /// Número do dia de Brasília: 0 em 2026-01-01, negativo antes dessa data.
    static func dayNumber(for date: Date, calendar: Calendar) -> Int {
        let target = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: anchorDay(calendar), to: target).day ?? 0
    }

    /// Data à meia-noite de Brasília correspondente ao número do dia.
    static func date(forDay day: Int, calendar: Calendar) -> Date {
        let anchor = anchorDay(calendar)
        return calendar.date(byAdding: .day, value: day, to: anchor) ?? anchor
    }

    /// Segunda-feira da semana que contém o dia (semana de segunda a domingo).
    static func weekStart(ofDay day: Int, calendar: Calendar) -> Int {
        let weekday = calendar.component(.weekday, from: date(forDay: day, calendar: calendar))
        // weekday: domingo = 1, segunda = 2, ..., sábado = 7. Dias desde a segunda: (weekday + 5) % 7.
        return day - (weekday + 5) % 7
    }

    /// Quantidade de dias com jogada dentro da semana que começa em `weekStart`.
    static func activeDaysCount(in days: [Int], weekStart: Int) -> Int {
        days.filter { $0 >= weekStart && $0 < weekStart + 7 }.count
    }

    // MARK: - Nível

    static func level(forXP xp: Int) -> Int {
        max(0, xp) / xpPerLevel
    }

    /// Fração (0 a 1) do caminho até o próximo nível.
    static func levelProgress(forXP xp: Int) -> Double {
        Double(max(0, xp) % xpPerLevel) / Double(xpPerLevel)
    }

    static func title(forLevel level: Int) -> String {
        if level < 5 { return "Curioso" }
        if level < 10 { return "Explorador" }
        if level < 20 { return "Detetive" }
        return "Mestre"
    }

    /// XP de um evento: acerto 10 (erro 0), partida concluída 20, desafio do dia 30. Sem bônus de dificuldade.
    static func xp(for event: ProgressEvent) -> Int {
        switch event {
        case .roundFinished(_, _, let correct, _, _):
            return correct ? xpPerCorrectRound : 0
        case .gameFinished:
            return xpPerGame
        case .dailyCompleted:
            return xpPerDaily
        }
    }

    // MARK: - Sequência com folga

    /// Estado da sequência. `run` é a sequência até `lastDay`. `graceWeeks` guarda as segundas-feiras
    /// das semanas em que a folga já foi usada.
    struct StreakState: Codable, Equatable {
        var run: Int = 0
        var best: Int = 0
        var lastDay: Int? = nil
        var graceWeeks: [Int] = []
    }

    /// True se a semana do dia ainda tem a folga (uma por semana).
    static func isGraceAvailable(forDay day: Int, in state: StreakState, calendar: Calendar) -> Bool {
        !state.graceWeeks.contains(weekStart(ofDay: day, calendar: calendar))
    }

    /// Registra uma jogada no dia. Um dia sem jogar é coberto pela folga da semana, se ainda houver.
    /// Dois dias sem jogar seguidos quebram a sequência. Dia igual ou anterior ao último não muda nada.
    static func applyPlay(_ state: StreakState, day: Int, calendar: Calendar) -> StreakState {
        guard let last = state.lastDay else {
            return StreakState(run: 1, best: max(state.best, 1), lastDay: day, graceWeeks: state.graceWeeks)
        }
        let gap = day - last
        guard gap > 0 else { return state }

        var next = state
        if gap == 1 {
            next.run = state.run + 1
        } else if gap == 2 && isGraceAvailable(forDay: last + 1, in: state, calendar: calendar) {
            next.run = state.run + 1
            let week = weekStart(ofDay: last + 1, calendar: calendar)
            next.graceWeeks = trimmedGraceWeeks(state.graceWeeks + [week])
        } else {
            next.run = 1
        }
        next.lastDay = day
        next.best = max(state.best, next.run)
        return next
    }

    /// Sequência em `today`. Vale se a última jogada foi hoje ou ontem. Se faltou só um dia (anteontem a ontem),
    /// vale enquanto a folga da semana daquele dia estiver disponível.
    static func currentStreak(_ state: StreakState, today: Int, calendar: Calendar) -> Int {
        guard let last = state.lastDay else { return 0 }
        let trailing = today - last
        if trailing <= 1 { return state.run }
        if trailing == 2 && isGraceAvailable(forDay: last + 1, in: state, calendar: calendar) {
            return state.run
        }
        return 0
    }

    private static func trimmedGraceWeeks(_ weeks: [Int]) -> [Int] {
        Array(weeks.sorted().suffix(maxGraceWeeks))
    }

    // MARK: - Temporadas

    struct SeasonDefinition: Equatable {
        let id: String
        let title: String
        let symbol: String
        let firstMonth: Int
        let lastMonth: Int
    }

    static let seasons: [SeasonDefinition] = [
        SeasonDefinition(id: "carnaval", title: "Carnaval", symbol: "sparkles", firstMonth: 2, lastMonth: 2),
        SeasonDefinition(id: "festa-junina", title: "Festa Junina", symbol: "party.popper", firstMonth: 6, lastMonth: 6),
        SeasonDefinition(id: "copa", title: "Copa", symbol: "soccerball", firstMonth: 6, lastMonth: 7),
        SeasonDefinition(id: "natal", title: "Natal", symbol: "gift", firstMonth: 12, lastMonth: 12),
    ]

    /// Chave gravada quando há jogada numa temporada, por exemplo "carnaval-2026".
    static func seasonKey(id: String, year: Int) -> String {
        "\(id)-\(year)"
    }

    /// Chaves das temporadas em que a data cai (pelo mês, em Brasília).
    static func activeSeasonKeys(on date: Date, calendar: Calendar) -> [String] {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return seasons
            .filter { month >= $0.firstMonth && month <= $0.lastMonth }
            .map { seasonKey(id: $0.id, year: year) }
    }

    /// Início (dia 1 do primeiro mês) e fim (último dia do último mês) da temporada no ano.
    static func seasonWindow(_ season: SeasonDefinition, year: Int, calendar: Calendar) -> (start: Date, end: Date) {
        let fallback = Date(timeIntervalSince1970: 0)
        let start = calendar.date(from: DateComponents(year: year, month: season.firstMonth, day: 1)) ?? fallback
        let nextYear = season.lastMonth == 12 ? year + 1 : year
        let nextMonth = season.lastMonth == 12 ? 1 : season.lastMonth + 1
        let firstAfter = calendar.date(from: DateComponents(year: nextYear, month: nextMonth, day: 1)) ?? start
        let end = calendar.date(byAdding: .day, value: -1, to: firstAfter) ?? firstAfter
        return (start: start, end: end)
    }

    // MARK: - Missões semanais

    /// As três missões da semana. A janela de três anda uma posição por semana no catálogo (7 dias mod 6 = 1),
    /// então as missões trocam toda segunda e a semana seguinte nunca repete o mesmo trio.
    static func weeklyMissionDefinitions(weekStart: Int) -> [MissionDefinition] {
        let pool = ProgressCatalog.missionPool
        let count = pool.count
        guard count > 0 else { return [] }
        let first = ((weekStart % count) + count) % count
        return (0..<min(missionsPerWeek, count)).map { offset -> MissionDefinition in
            pool[(first + offset) % count]
        }
    }

    static func missionValue(_ goal: MissionGoal, week: WeekCounters, activeDays: Int) -> Int {
        switch goal {
        case .flagHits:
            return week.correctByKind[SubGameKind.flags.rawValue] ?? 0
        case .movieHits:
            return week.correctByKind[SubGameKind.movies.rawValue] ?? 0
        case .brandHits:
            return week.correctByKind[SubGameKind.brands.rawValue] ?? 0
        case .cleanHits:
            return week.correctNoHint
        case .hangmanGames:
            return week.gamesByKind[SubGameKind.hangman.rawValue] ?? 0
        case .activeDays:
            return activeDays
        }
    }
}
