import Foundation

/// Envelope de Resources/SubGames/forca.json (formato real, version 1).
/// Cada item traz `nome` (com acento), `categoria` (id), `nivel` (1 a 3), `pistas` (a primeira é a dica)
/// e `extras.normalizada` (maiúscula sem acento). Chaves extras do arquivo são ignoradas.
struct HangmanBankFile: Decodable {
    let version: Int
    let items: [HangmanBankItem]
}

struct HangmanBankItem: Decodable {
    let id: String
    let nome: String
    let categoria: String
    let nivel: Int
    let pistas: [String]
    let extras: Extras?

    struct Extras: Decodable {
        let normalizada: String?
    }
}

/// Palavra pronta para o motor. `display` mantém acento; `normalized` é a forma usada na comparação.
struct HangmanWord: Equatable, Identifiable {
    let id: String
    let display: String
    let normalized: String
    let categoryID: String
    let level: Int
    let hint: String

    var categoryName: String {
        HangmanBank.categoryName(for: categoryID)
    }
}

/// Carrega o banco do bundle do app. Arquivo ausente ou inválido vira lista vazia.
enum HangmanBank {
    static let fileName = "forca"
    static let folder = "SubGames"

    /// Palavras válidas, ordenadas por `id` (a ordem entra no índice da palavra do dia).
    /// `override` é o JSON do pacote de conteúdo (ContentPack); se ele vier vazio, vale o do bundle.
    static func load(bundle: Bundle = .main, override: URL? = nil) -> [HangmanWord] {
        if let override = override {
            let words = parse(override)
            if !words.isEmpty {
                return words
            }
        }
        guard let url = bundle.url(forResource: fileName, withExtension: "json", subdirectory: folder)
                ?? bundle.url(forResource: fileName, withExtension: "json") else {
            return []
        }
        return parse(url)
    }

    private static func parse(_ url: URL) -> [HangmanWord] {
        guard let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(HangmanBankFile.self, from: data) else {
            return []
        }
        return file.items
            .sorted { $0.id < $1.id }
            .compactMap { makeWord($0) }
    }

    /// Descarta entrada sem dica, com nível fora de 1 a 3 ou com forma normalizada que não é palavra jogável.
    static func makeWord(_ item: HangmanBankItem) -> HangmanWord? {
        guard (1...3).contains(item.nivel),
              let hint = item.pistas.first?.trimmingCharacters(in: .whitespacesAndNewlines),
              !hint.isEmpty else {
            return nil
        }
        let normalized = HangmanEngine.normalize(item.extras?.normalizada ?? item.nome)
        guard HangmanEngine.isPlayable(normalized) else { return nil }
        return HangmanWord(
            id: item.id,
            display: item.nome,
            normalized: normalized,
            categoryID: item.categoria,
            level: item.nivel,
            hint: hint
        )
    }

    /// Nome de exibição das categorias do banco. Id desconhecido vira texto legível a partir do id.
    static func categoryName(for id: String) -> String {
        names[id] ?? id.replacingOccurrences(of: "-", with: " ").capitalized
    }

    private static let names: [String: String] = [
        "comida": "Comida",
        "bichos": "Bichos",
        "musica-folclore": "Música e folclore",
        "profissoes": "Profissões",
        "expressoes-girias-regionais": "Gírias e expressões",
        "cidades-brasil": "Cidades do Brasil",
        "casa": "Casa",
        "esportes": "Esportes",
        "corpo": "Corpo",
        "natureza": "Natureza"
    ]
}
