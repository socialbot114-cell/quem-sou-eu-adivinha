import Foundation

/// Evento que alimenta o progresso. Os sub-jogos enviam um por rodada, um por partida e um por desafio do dia.
enum ProgressEvent {
    case roundFinished(kind: SubGameKind, itemID: String, correct: Bool, score: Int, usedHints: Int)
    case gameFinished(kind: SubGameKind, score: Int, maxScore: Int)
    case dailyCompleted(kind: SubGameKind)
}

/// Conquista do catálogo. `progress` vai de 0 a 1; `unlockedAt` fica preenchido na primeira vez e não muda depois.
struct Achievement: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let unlockedAt: Date?
    let progress: Double
}

/// Missão da semana. `current` pode passar de `target`; `progress` é limitado a 1.
struct Mission: Identifiable, Equatable {
    let id: String
    let title: String
    let target: Int
    let current: Int
    let progress: Double

    var isCompleted: Bool {
        current >= target
    }
}

/// Sequência de dias com jogada. `days` são os dias com jogada nos últimos 28 dias, em ordem crescente, à meia-noite de Brasília.
struct StreakInfo: Equatable {
    let current: Int
    let best: Int
    let days: [Date]
    let graceAvailable: Bool
}

/// Item errado que vale revisar. Um por par (jogo, item); acertar de novo remove a entrada.
struct MistakeEntry: Identifiable, Equatable, Codable {
    let kind: SubGameKind
    let itemID: String
    let date: Date

    var id: String {
        "\(kind.rawValue)|\(itemID)"
    }

    init(kind: SubGameKind, itemID: String, date: Date) {
        self.kind = kind
        self.itemID = itemID
        self.date = date
    }

    private enum CodingKeys: String, CodingKey {
        case kind, itemID, date
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = try container.decode(String.self, forKey: .kind)
        guard let parsed = SubGameKind(rawValue: raw) else {
            throw DecodingError.dataCorruptedError(
                forKey: .kind,
                in: container,
                debugDescription: "Jogo desconhecido: \(raw)"
            )
        }
        self.kind = parsed
        self.itemID = try container.decode(String.self, forKey: .itemID)
        self.date = try container.decode(Date.self, forKey: .date)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind.rawValue, forKey: .kind)
        try container.encode(itemID, forKey: .itemID)
        try container.encode(date, forKey: .date)
    }
}

/// Temporada do calendário (Carnaval, Festa Junina, Copa, Natal) no ano corrente.
struct SeasonBadge: Identifiable, Equatable {
    let id: String
    let title: String
    let symbol: String
    let startsOn: Date
    let endsOn: Date
    let isActive: Bool
    let earned: Bool
}

/// Partida de um sub-jogo, usada no resumo da semana.
struct GameRecord: Equatable {
    let kind: SubGameKind
    let score: Int
    let maxScore: Int
}

/// Resumo da semana (segunda a domingo, Brasília).
struct WeeklySummary: Equatable {
    let games: Int
    let hits: Int
    let rate: Double
    let bestGame: GameRecord?
    let activeDays: Int
}

/// Contadores da semana corrente. Zeram quando a semana muda.
/// Chaves de dicionário são `SubGameKind.rawValue`.
struct WeekCounters: Codable, Equatable {
    var weekStart: Int? = nil
    var rounds: Int = 0
    var correct: Int = 0
    var correctNoHint: Int = 0
    var correctByKind: [String: Int] = [:]
    var games: Int = 0
    var gamesByKind: [String: Int] = [:]
    var bestGameKind: String? = nil
    var bestGameScore: Int = 0
    var bestGameMax: Int = 0
}

/// Contadores da vida toda, usados para desbloquear conquistas.
/// `roundsInGame` e `wrongInGame` são acumuladores da partida em andamento por jogo; zeram ao terminar a partida.
struct LifetimeStats: Codable, Equatable {
    var games: Int = 0
    var gamesByKind: [String: Int] = [:]
    var cleanGamesByKind: [String: Int] = [:]
    var perfectGames: Int = 0
    var bestGameScore: Int = 0
    var correct: Int = 0
    var correctByKind: [String: Int] = [:]
    var correctNoHint: Int = 0
    var correctRun: Int = 0
    var bestCorrectRun: Int = 0
    var dailyCompleted: Int = 0
    var dailyKinds: Set<String> = []
    var kindsPlayed: Set<String> = []
    var mistakesResolved: Int = 0
    var roundsInGame: [String: Int] = [:]
    var wrongInGame: [String: Int] = [:]
    var seasonKeys: Set<String> = []
    var bestStreak: Int = 0
}

/// Tudo o que é gravado no UserDefaults. A chave é versionada (`progress2.state.v1`).
struct ProgressState: Codable {
    var xp: Int = 0
    var streak: ProgressRules.StreakState = ProgressRules.StreakState()
    var activeDays: [Int] = []
    var week: WeekCounters = WeekCounters()
    var mistakes: [MistakeEntry] = []
    var stats: LifetimeStats = LifetimeStats()
    var unlocked: [String: Date] = [:]
}
