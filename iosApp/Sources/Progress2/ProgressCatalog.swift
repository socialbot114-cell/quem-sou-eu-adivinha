import Foundation

/// Meta de uma missão semanal. Cada caso lê um contador da semana (ver `ProgressRules.missionValue`).
enum MissionGoal: String, CaseIterable {
    case flagHits, movieHits, brandHits, cleanHits, hangmanGames, activeDays
}

struct MissionDefinition: Equatable {
    let id: String
    let title: String
    let goal: MissionGoal
    let target: Int
}

/// Conquista do catálogo. `value` lê a vida toda; a conquista vale quando `value >= target`.
struct AchievementDefinition {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let target: Int
    let value: (LifetimeStats) -> Int
}

/// Catálogo de missões e conquistas. Dados fixos, sem estado.
enum ProgressCatalog {
    /// Pool de missões. Cada semana usa três, em janela que anda uma posição por semana.
    static let missionPool: [MissionDefinition] = [
        MissionDefinition(id: "flags-10", title: "Acerte 10 bandeiras", goal: .flagHits, target: 10),
        MissionDefinition(id: "hangman-3", title: "Complete 3 partidas da Forca", goal: .hangmanGames, target: 3),
        MissionDefinition(id: "days-4", title: "Jogue 4 dias", goal: .activeDays, target: 4),
        MissionDefinition(id: "movies-8", title: "Acerte 8 filmes", goal: .movieHits, target: 8),
        MissionDefinition(id: "brands-8", title: "Acerte 8 marcas", goal: .brandHits, target: 8),
        MissionDefinition(id: "clean-5", title: "Acerte 5 rodadas sem dica", goal: .cleanHits, target: 5),
    ]

    static let achievements: [AchievementDefinition] = [
        // Partidas
        AchievementDefinition(id: "primeira-partida", title: "Primeira partida", detail: "Termine uma partida em qualquer jogo.", symbol: "flag.checkered", target: 1, value: { $0.games }),
        AchievementDefinition(id: "dez-partidas", title: "Dez partidas", detail: "Termine 10 partidas.", symbol: "gamecontroller", target: 10, value: { $0.games }),
        AchievementDefinition(id: "cinquenta-partidas", title: "Cinquenta partidas", detail: "Termine 50 partidas.", symbol: "medal", target: 50, value: { $0.games }),
        AchievementDefinition(id: "todos-os-jogos", title: "Curioso de todos os jogos", detail: "Jogue os quatro sub-jogos.", symbol: "square.grid.2x2", target: SubGameKind.allCases.count, value: { $0.kindsPlayed.count }),
        AchievementDefinition(id: "partida-perfeita", title: "Partida perfeita", detail: "Feche uma partida com a pontuação máxima.", symbol: "rosette", target: 1, value: { $0.perfectGames }),

        // Acertos e sequências
        AchievementDefinition(id: "primeiro-acerto", title: "Primeiro acerto", detail: "Acerte uma rodada.", symbol: "checkmark.circle", target: 1, value: { $0.correct }),
        AchievementDefinition(id: "cem-acertos", title: "Cem acertos", detail: "Acerte 100 rodadas no total.", symbol: "star", target: 100, value: { $0.correct }),
        AchievementDefinition(id: "sequencia-5", title: "Cinco seguidos", detail: "Acerte 5 rodadas seguidas.", symbol: "bolt", target: 5, value: { $0.bestCorrectRun }),
        AchievementDefinition(id: "sequencia-10", title: "Dez seguidos", detail: "Acerte 10 rodadas seguidas.", symbol: "bolt.fill", target: 10, value: { $0.bestCorrectRun }),

        // Por jogo
        AchievementDefinition(id: "bandeiras-10", title: "Dez bandeiras", detail: "Acerte 10 bandeiras.", symbol: "flag", target: 10, value: { perKind($0.correctByKind, .flags) }),
        AchievementDefinition(id: "bandeiras-100", title: "100 bandeiras certas", detail: "Acerte 100 bandeiras.", symbol: "flag.fill", target: 100, value: { perKind($0.correctByKind, .flags) }),
        AchievementDefinition(id: "filmes-10", title: "Dez filmes", detail: "Acerte 10 filmes.", symbol: "film", target: 10, value: { perKind($0.correctByKind, .movies) }),
        AchievementDefinition(id: "filmes-100", title: "100 filmes certos", detail: "Acerte 100 filmes.", symbol: "film.fill", target: 100, value: { perKind($0.correctByKind, .movies) }),
        AchievementDefinition(id: "marcas-10", title: "Dez marcas", detail: "Acerte 10 marcas.", symbol: "tag", target: 10, value: { perKind($0.correctByKind, .brands) }),
        AchievementDefinition(id: "marcas-100", title: "100 marcas certas", detail: "Acerte 100 marcas.", symbol: "tag.fill", target: 100, value: { perKind($0.correctByKind, .brands) }),
        AchievementDefinition(id: "forca-sem-erros", title: "Forca sem erros", detail: "Termine uma Forca sem nenhum erro.", symbol: "checkmark.seal", target: 1, value: { perKind($0.cleanGamesByKind, .hangman) }),
        AchievementDefinition(id: "forca-cinco-limpas", title: "Cinco Forcas limpas", detail: "Termine 5 Forcas sem erros.", symbol: "checkmark.seal.fill", target: 5, value: { perKind($0.cleanGamesByKind, .hangman) }),

        // Dicas
        AchievementDefinition(id: "sem-dica-5", title: "Sem dicas", detail: "Acerte 5 rodadas sem usar dica.", symbol: "lightbulb.slash", target: 5, value: { $0.correctNoHint }),
        AchievementDefinition(id: "sem-dica-50", title: "Mestre sem dicas", detail: "Acerte 50 rodadas sem usar dica.", symbol: "lightbulb", target: 50, value: { $0.correctNoHint }),

        // Desafio do dia
        AchievementDefinition(id: "diaria-1", title: "Palavra do dia", detail: "Conclua um desafio do dia.", symbol: "calendar.badge.checkmark", target: 1, value: { $0.dailyCompleted }),
        AchievementDefinition(id: "diaria-7", title: "Sete desafios do dia", detail: "Conclua 7 desafios do dia.", symbol: "calendar", target: 7, value: { $0.dailyCompleted }),
        AchievementDefinition(id: "diaria-todos", title: "Dia completo", detail: "Conclua o desafio do dia nos quatro jogos.", symbol: "calendar.circle", target: SubGameKind.allCases.count, value: { $0.dailyKinds.count }),

        // Sequência de dias
        AchievementDefinition(id: "dias-7", title: "Sete dias seguidos", detail: "Jogue 7 dias seguidos. A folga semanal não quebra a sequência.", symbol: "flame", target: 7, value: { $0.bestStreak }),
        AchievementDefinition(id: "dias-30", title: "Trinta dias seguidos", detail: "Jogue 30 dias seguidos.", symbol: "flame.fill", target: 30, value: { $0.bestStreak }),

        // Revisão de erros
        AchievementDefinition(id: "revisor-1", title: "Primeiro erro revisado", detail: "Acerte de novo um item que você tinha errado.", symbol: "arrow.counterclockwise", target: 1, value: { $0.mistakesResolved }),
        AchievementDefinition(id: "revisor-10", title: "Revisão de dez", detail: "Acerte de novo 10 itens que você tinha errado.", symbol: "arrow.triangle.2.circlepath", target: 10, value: { $0.mistakesResolved }),

        // Temporadas
        AchievementDefinition(id: "carnaval", title: "Carnaval", detail: "Jogue durante o Carnaval.", symbol: "sparkles", target: 1, value: { seasonEarned("carnaval", $0) }),
        AchievementDefinition(id: "festa-junina", title: "Festa Junina", detail: "Jogue durante a Festa Junina.", symbol: "party.popper", target: 1, value: { seasonEarned("festa-junina", $0) }),
        AchievementDefinition(id: "copa", title: "Copa", detail: "Jogue durante a Copa.", symbol: "soccerball", target: 1, value: { seasonEarned("copa", $0) }),
        AchievementDefinition(id: "natal", title: "Natal", detail: "Jogue em dezembro, no mês do Natal.", symbol: "gift", target: 1, value: { seasonEarned("natal", $0) }),
    ]
}

/// Valor de um contador por jogo (0 se nunca houve).
fileprivate func perKind(_ counts: [String: Int], _ kind: SubGameKind) -> Int {
    counts[kind.rawValue] ?? 0
}

/// 1 se a temporada já foi jogada em algum ano, 0 caso contrário.
fileprivate func seasonEarned(_ id: String, _ stats: LifetimeStats) -> Int {
    stats.seasonKeys.contains { $0.hasPrefix(id + "-") } ? 1 : 0
}
