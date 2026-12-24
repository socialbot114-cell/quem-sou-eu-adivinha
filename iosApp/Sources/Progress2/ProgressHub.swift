import Combine
import Foundation

/// Motor local de progresso: XP e nível, conquistas, missões semanais, sequência de dias,
/// erros para revisar, temporadas e resumo da semana. Fica só no aparelho, em UserDefaults, chave versionada.
/// Dia e semana seguem o fuso America/Sao_Paulo.
@MainActor
final class ProgressHub: ObservableObject {
    static let shared = ProgressHub()

    static let storageKey = "progress2.state.v1"

    @Published private(set) var xp: Int = 0
    @Published private(set) var level: Int = 0
    @Published private(set) var title: String = "Curioso"
    @Published private(set) var levelProgress: Double = 0
    @Published private(set) var achievements: [Achievement] = []
    @Published private(set) var missions: [Mission] = []
    @Published private(set) var streak: StreakInfo = StreakInfo(current: 0, best: 0, days: [], graceAvailable: true)
    @Published private(set) var mistakes: [MistakeEntry] = []
    @Published private(set) var seasonBadges: [SeasonBadge] = []
    @Published private(set) var weeklySummary: WeeklySummary = WeeklySummary(games: 0, hits: 0, rate: 0, bestGame: nil, activeDays: 0)

    private let defaults: UserDefaults
    private let now: () -> Date
    private let calendar: Calendar = ProgressRules.brasilia()
    private var state: ProgressState

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
        self.state = ProgressHub.load(from: defaults)
        refresh()
    }

    /// Registra um evento e atualiza tudo. Chamado pelos sub-jogos ao terminar uma rodada, uma partida ou um desafio do dia.
    func record(_ event: ProgressEvent) {
        let date = now()
        let day = ProgressRules.dayNumber(for: date, calendar: calendar)
        var next = state

        // Semana nova: zera os contadores semanais.
        let currentWeek = ProgressRules.weekStart(ofDay: day, calendar: calendar)
        if next.week.weekStart != currentWeek {
            next.week = WeekCounters(weekStart: currentWeek)
        }

        // Sequência e dias com jogada.
        next.streak = ProgressRules.applyPlay(next.streak, day: day, calendar: calendar)
        if !next.activeDays.contains(day) {
            let days = (next.activeDays + [day]).sorted()
            next.activeDays = Array(days.suffix(ProgressRules.maxActiveDays))
        }
        next.stats.bestStreak = max(next.stats.bestStreak, next.streak.best)

        // Temporadas do calendário em que a jogada caiu.
        for key in ProgressRules.activeSeasonKeys(on: date, calendar: calendar) {
            next.stats.seasonKeys.insert(key)
        }

        next.xp += ProgressRules.xp(for: event)

        switch event {
        case let .roundFinished(kind, itemID, correct, _, usedHints):
            let key = kind.rawValue
            next.stats.kindsPlayed.insert(key)
            next.stats.roundsInGame[key, default: 0] += 1
            next.week.rounds += 1
            if correct {
                next.stats.correct += 1
                next.stats.correctByKind[key, default: 0] += 1
                next.stats.correctRun += 1
                next.stats.bestCorrectRun = max(next.stats.bestCorrectRun, next.stats.correctRun)
                next.week.correct += 1
                next.week.correctByKind[key, default: 0] += 1
                if usedHints == 0 {
                    next.stats.correctNoHint += 1
                    next.week.correctNoHint += 1
                }
                if ProgressHub.removeMistake(kind: kind, itemID: itemID, from: &next.mistakes) {
                    next.stats.mistakesResolved += 1
                }
            } else {
                next.stats.correctRun = 0
                next.stats.wrongInGame[key, default: 0] += 1
                ProgressHub.addMistake(MistakeEntry(kind: kind, itemID: itemID, date: date), to: &next.mistakes)
            }

        case let .gameFinished(kind, score, maxScore):
            let key = kind.rawValue
            next.stats.games += 1
            next.stats.gamesByKind[key, default: 0] += 1
            next.stats.kindsPlayed.insert(key)
            let rounds = next.stats.roundsInGame[key] ?? 0
            let wrong = next.stats.wrongInGame[key] ?? 0
            if rounds > 0 && wrong == 0 {
                next.stats.cleanGamesByKind[key, default: 0] += 1
            }
            next.stats.roundsInGame[key] = nil
            next.stats.wrongInGame[key] = nil
            if maxScore > 0 && score >= maxScore {
                next.stats.perfectGames += 1
            }
            next.stats.bestGameScore = max(next.stats.bestGameScore, score)

            next.week.games += 1
            next.week.gamesByKind[key, default: 0] += 1
            if next.week.bestGameKind == nil || score > next.week.bestGameScore {
                next.week.bestGameKind = key
                next.week.bestGameScore = score
                next.week.bestGameMax = maxScore
            }

        case let .dailyCompleted(kind):
            next.stats.dailyCompleted += 1
            next.stats.dailyKinds.insert(kind.rawValue)
            next.stats.kindsPlayed.insert(kind.rawValue)
        }

        // Cada conquista desbloqueia uma vez, na primeira vez que o valor alcança a meta.
        for definition in ProgressCatalog.achievements where next.unlocked[definition.id] == nil {
            if definition.value(next.stats) >= definition.target {
                next.unlocked[definition.id] = date
            }
        }

        state = next
        save()
        refresh()
        ProgressFeedback.handle(event, at: date)
    }

    /// Recalcula o que a tela lê (sequência, missões, resumo e temporadas dependem do dia atual).
    /// Chamado ao gravar um evento e ao iniciar; a tela pode chamar de novo ao voltar ao primeiro plano.
    func refresh() {
        let date = now()
        let today = ProgressRules.dayNumber(for: date, calendar: calendar)
        let currentWeek = ProgressRules.weekStart(ofDay: today, calendar: calendar)
        let week: WeekCounters = state.week.weekStart == currentWeek ? state.week : WeekCounters(weekStart: currentWeek)
        let activeThisWeek = ProgressRules.activeDaysCount(in: state.activeDays, weekStart: currentWeek)

        xp = state.xp
        level = ProgressRules.level(forXP: state.xp)
        title = ProgressRules.title(forLevel: level)
        levelProgress = ProgressRules.levelProgress(forXP: state.xp)

        let recent = state.activeDays
            .filter { $0 >= today - 27 && $0 <= today }
            .map { ProgressRules.date(forDay: $0, calendar: calendar) }
        streak = StreakInfo(
            current: ProgressRules.currentStreak(state.streak, today: today, calendar: calendar),
            best: state.streak.best,
            days: recent,
            graceAvailable: ProgressRules.isGraceAvailable(forDay: today, in: state.streak, calendar: calendar)
        )

        missions = ProgressRules.weeklyMissionDefinitions(weekStart: currentWeek).map { (definition: MissionDefinition) -> Mission in
            let current = ProgressRules.missionValue(definition.goal, week: week, activeDays: activeThisWeek)
            let progress = min(1.0, Double(current) / Double(definition.target))
            return Mission(id: definition.id, title: definition.title, target: definition.target, current: current, progress: progress)
        }

        achievements = ProgressCatalog.achievements.map { (definition: AchievementDefinition) -> Achievement in
            let unlockedAt = state.unlocked[definition.id]
            let value = definition.value(state.stats)
            let progress: Double = unlockedAt != nil ? 1.0 : min(1.0, Double(value) / Double(definition.target))
            return Achievement(
                id: definition.id,
                title: definition.title,
                detail: definition.detail,
                symbol: definition.symbol,
                unlockedAt: unlockedAt,
                progress: progress
            )
        }

        let year = calendar.component(.year, from: date)
        let todayStart = calendar.startOfDay(for: date)
        seasonBadges = ProgressRules.seasons.map { (season: ProgressRules.SeasonDefinition) -> SeasonBadge in
            let window = ProgressRules.seasonWindow(season, year: year, calendar: calendar)
            return SeasonBadge(
                id: season.id,
                title: season.title,
                symbol: season.symbol,
                startsOn: window.start,
                endsOn: window.end,
                isActive: todayStart >= window.start && todayStart <= window.end,
                earned: state.stats.seasonKeys.contains(ProgressRules.seasonKey(id: season.id, year: year))
            )
        }

        var best: GameRecord? = nil
        if let raw = week.bestGameKind, let kind = SubGameKind(rawValue: raw) {
            best = GameRecord(kind: kind, score: week.bestGameScore, maxScore: week.bestGameMax)
        }
        let rate: Double = week.rounds > 0 ? Double(week.correct) / Double(week.rounds) : 0
        weeklySummary = WeeklySummary(
            games: week.games,
            hits: week.correct,
            rate: rate,
            bestGame: best,
            activeDays: activeThisWeek
        )

        mistakes = state.mistakes
    }

    // MARK: - Erros

    /// Um erro por par (jogo, item). Errar de novo move o item para o topo com a data nova.
    private static func addMistake(_ entry: MistakeEntry, to list: inout [MistakeEntry]) {
        list.removeAll { $0.id == entry.id }
        list.insert(entry, at: 0)
        if list.count > ProgressRules.maxMistakes {
            list = Array(list.prefix(ProgressRules.maxMistakes))
        }
    }

    /// Remove o erro do item. Devolve true se havia um erro gravado.
    private static func removeMistake(kind: SubGameKind, itemID: String, from list: inout [MistakeEntry]) -> Bool {
        let before = list.count
        list.removeAll { $0.kind == kind && $0.itemID == itemID }
        return list.count != before
    }

    // MARK: - Persistência

    private func save() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: ProgressHub.storageKey)
    }

    /// Dado ausente ou ilegível vira estado zerado, sem alerta.
    private static func load(from defaults: UserDefaults) -> ProgressState {
        guard let data = defaults.data(forKey: ProgressHub.storageKey),
              let decoded = try? JSONDecoder().decode(ProgressState.self, from: data) else {
            return ProgressState()
        }
        return decoded
    }
}
