import Foundation

/// Uma pontuação de partida no ranking local.
struct RankingEntry: Codable, Equatable, Identifiable {
    let id: UUID
    let score: Int
    let maxScore: Int
    let date: Date
}

/// Ranking local por jogo: top 10 pontuações com data e melhor sequência de acertos.
///
/// - Opt-in: enquanto `isEnabled` for falso, nenhum evento é gravado.
/// - Só neste aparelho, em UserDefaults. Partidas com pontuação zero não entram.
/// - Alimentado por `ProgressFeedback.handle`, que recebe cada `ProgressEvent` do `ProgressHub`.
@MainActor
final class RankingStore: ObservableObject {
    static let shared = RankingStore()

    static let storageKey = "ranking.local.v1"
    static let enabledKey = "ranking.enabled"
    static let limit = 10

    struct Board: Codable, Equatable {
        var entries: [RankingEntry] = []
        var bestStreak: Int = 0
        var currentRun: Int = 0
    }

    /// Chaves são `SubGameKind.rawValue`.
    @Published private(set) var boards: [String: Board]
    @Published private(set) var isEnabled: Bool
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.boards = Self.load(from: defaults)
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
    }

    func board(_ kind: SubGameKind) -> Board {
        boards[kind.rawValue] ?? Board()
    }

    func setEnabled(_ on: Bool) {
        isEnabled = on
        defaults.set(on, forKey: Self.enabledKey)
    }

    /// Apaga os recordes de todos os jogos. Não muda a opção ligada ou desligada.
    func clear() {
        boards = [:]
        save()
    }

    /// Trata um evento do progresso. Uma rodada atualiza a sequência; uma partida entra no ranking.
    func ingest(_ event: ProgressEvent, at date: Date) {
        guard isEnabled else { return }

        switch event {
        case let .roundFinished(kind, _, correct, _, _):
            var updated = board(kind)
            updated.currentRun = correct ? updated.currentRun + 1 : 0
            updated.bestStreak = max(updated.bestStreak, updated.currentRun)
            boards[kind.rawValue] = updated
            save()

        case let .gameFinished(kind, score, maxScore):
            guard score > 0 else { return }
            var updated = board(kind)
            let entry = RankingEntry(id: UUID(), score: score, maxScore: maxScore, date: date)
            updated.entries = Self.insert(entry, into: updated.entries)
            boards[kind.rawValue] = updated
            save()

        case .dailyCompleted:
            return
        }
    }

    /// Acrescenta a pontuação, ordena da maior para a menor e corta em `limit`.
    /// Empate de pontuação: fica quem chegou antes.
    static func insert(_ entry: RankingEntry, into entries: [RankingEntry]) -> [RankingEntry] {
        var next = entries
        next.append(entry)
        next.sort { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            return lhs.date < rhs.date
        }
        return Array(next.prefix(limit))
    }

    static func shortName(_ kind: SubGameKind) -> String {
        switch kind {
        case .flags: return "Bandeiras"
        case .hangman: return "Forca"
        case .movies: return "Filmes"
        case .brands: return "Marcas"
        }
    }

    // MARK: - Persistência

    private func save() {
        guard let data = try? JSONEncoder().encode(boards) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    /// Dado ausente ou ilegível vira ranking vazio, sem alerta.
    private static func load(from defaults: UserDefaults) -> [String: Board] {
        guard
            let data = defaults.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([String: Board].self, from: data)
        else {
            return [:]
        }
        return decoded
    }
}

/// Ponto único que o `ProgressHub` chama a cada evento. Alimenta o ranking local e o pedido de avaliação.
@MainActor
enum ProgressFeedback {
    static func handle(_ event: ProgressEvent, at date: Date, defaults: UserDefaults = .standard) {
        RankingStore.shared.ingest(event, at: date)

        // Partida concluída com pelo menos um acerto conta como vitória para o pedido de avaliação.
        guard case let .gameFinished(_, score, _) = event, score > 0 else { return }
        ReviewPrompter.incrementWin(defaults: defaults)
        ReviewPrompter.maybeRequest(now: date, defaults: defaults)
    }
}
