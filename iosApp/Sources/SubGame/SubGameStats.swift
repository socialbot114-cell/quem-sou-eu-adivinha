import Combine
import Foundation

/// Contadores locais dos sub-jogos, por tipo: jogadas, melhor pontuação e sequência de acertos.
/// Cada chamada de `record` conta uma jogada; quem chama decide se é uma rodada ou uma partida.
/// Fica só no aparelho, em JSON na chave `subgame.stats.v1`. Nada sai do aparelho.
@MainActor
final class SubGameStats: ObservableObject {
    static let shared = SubGameStats()

    static let storageKey = "subgame.stats.v1"

    struct Entry: Codable, Equatable {
        var played: Int = 0
        var best: Int = 0
        var streak: Int = 0
    }

    @Published private var entries: [String: Entry]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.entries = SubGameStats.load(from: defaults)
    }

    /// Conta uma jogada. Acerto soma à sequência; erro a zera. A melhor pontuação só sobe.
    func record(kind: SubGameKind, score: Int, correct: Bool) {
        var entry = entries[kind.rawValue] ?? Entry()
        entry.played += 1
        entry.best = max(entry.best, score)
        entry.streak = correct ? entry.streak + 1 : 0
        entries[kind.rawValue] = entry
        save()
    }

    func streak(_ kind: SubGameKind) -> Int {
        entries[kind.rawValue]?.streak ?? 0
    }

    func best(_ kind: SubGameKind) -> Int {
        entries[kind.rawValue]?.best ?? 0
    }

    func played(_ kind: SubGameKind) -> Int {
        entries[kind.rawValue]?.played ?? 0
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: SubGameStats.storageKey)
    }

    /// Dado ausente ou corrompido vira estado zerado, sem alerta.
    private static func load(from defaults: UserDefaults) -> [String: Entry] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) else {
            return [:]
        }
        return decoded
    }
}
