import Foundation

/// Curiosidades verificadas por personagem, lidas de KnowledgeBase/curiosidades.json.
/// Cada texto tem uma fonte na Wikipédia e é validado por scripts/build_curiosities.py.
/// Sem fato para o id (ou sem arquivo válido), `fact(forCharacterID:)` devolve nil e a tela não mostra nada.
enum CuriosityStore {
    private struct Item: Decodable {
        let texto: String
        let fonte: String
    }

    private struct Payload: Decodable {
        let version: Int
        let items: [String: Item]
    }

    private static let lock = NSLock()
    private static var cache: [String: String]?

    /// Texto da curiosidade do personagem, ou nil quando não há fato verificado para ele.
    static func fact(forCharacterID id: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        if cache == nil {
            cache = loadFacts(from: Bundle.main)
        }
        return cache?[id]
    }

    /// Converte o JSON em id -> texto. Devolve nil quando o formato não é a versão 1.
    static func texts(from data: Data) -> [String: String]? {
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data), payload.version == 1 else {
            return nil
        }
        var result: [String: String] = [:]
        for (id, item) in payload.items where !item.texto.isEmpty {
            result[id] = item.texto
        }
        return result
    }

    /// Sem arquivo ou com dados inválidos, o cache fica vazio: nenhuma curiosidade é exibida.
    private static func loadFacts(from bundle: Bundle) -> [String: String] {
        guard let url = bundle.url(forResource: "curiosidades", withExtension: "json", subdirectory: "KnowledgeBase"),
              let data = try? Data(contentsOf: url) else {
            return [:]
        }
        return texts(from: data) ?? [:]
    }
}
