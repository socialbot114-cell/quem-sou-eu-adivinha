import Foundation

/// Item de bandeiras no esquema único (docs/roadmap-2.2.0/ESQUEMA_UNICO.md, seção 1).
/// `extras` traz só os campos do jogo; o motor comum não os lê.
struct FlagsCountry: Codable, Identifiable, Equatable {
    let id: String
    let nome: String
    let aliases: [String]
    let categoria: String
    let nivel: Int
    /// Ordem de revelação: pistas[0] é grátis, pistas[1] e pistas[2] são pagas.
    let pistas: [String]
    /// Similares (códigos de outros países). Pode trazer países de outro nível: o motor filtra.
    let alternativas: [String]
    let extras: FlagsExtras
}

/// Campos específicos de bandeiras, com os nomes originais da origem.
struct FlagsExtras: Codable, Equatable {
    /// Código ISO 3166-1 alfa-2 em maiúsculas (BR). Origem da bandeira em emoji.
    let iso: String
    let categoriaOriginal: String
    let capital: String
    /// Cores da bandeira, base da descrição neutra para o VoiceOver.
    let coresDaBandeira: [String]
    /// Ressalva sobre a capital, quando há mais de uma. Nunca entra nas pistas.
    let dica: String?

    enum CodingKeys: String, CodingKey {
        case iso
        case categoriaOriginal = "categoria_original"
        case capital
        case coresDaBandeira
        case dica
    }
}

/// Envelope do arquivo: {"version": 1, "origem": ..., "items": [...]}.
struct FlagsFile: Decodable {
    let version: Int
    let origem: String
    let items: [FlagsCountry]
}

enum FlagsCatalogError: Error, Equatable {
    case missingFile
    case invalidData
    case unsupportedVersion(Int)
    /// Algum nível tem menos países do que as opções pedem.
    case incomplete
}

/// Carrega o banco de bandeiras. `override` é o JSON do pacote de conteúdo (ContentPack): se ele não decodificar, vale o do bundle.
/// Quem precisa guarda o resultado.
enum FlagsCatalog {
    static let fileName = "bandeiras"
    static let subdirectory = "SubGames"
    static let schemaVersion = 1

    static func load(bundle: Bundle = .main, override: URL? = nil) throws -> [FlagsCountry] {
        if let override = override, let items = try? decode(at: override) {
            return items
        }
        guard let url = bundle.url(forResource: fileName, withExtension: "json", subdirectory: subdirectory) else {
            throw FlagsCatalogError.missingFile
        }
        return try decode(at: url)
    }

    private static func decode(at url: URL) throws -> [FlagsCountry] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw FlagsCatalogError.missingFile
        }
        let file: FlagsFile
        do {
            file = try JSONDecoder().decode(FlagsFile.self, from: data)
        } catch {
            throw FlagsCatalogError.invalidData
        }
        guard file.version == schemaVersion else {
            throw FlagsCatalogError.unsupportedVersion(file.version)
        }
        // Cada nível precisa de ao menos uma resposta e três distratores. O conversor já barra isso; aqui é a última defesa.
        for level in 1...3 {
            let count = file.items.filter { $0.nivel == level }.count
            if count < FlagsEngine.optionCount {
                throw FlagsCatalogError.incomplete
            }
        }
        return file.items
    }
}

/// Bandeiras acertadas no jogo normal (o treino não conta). Guardadas em UserDefaults, chave `progress2.flags.mastered`.
enum FlagsMastery {
    static let key = "progress2.flags.mastered"

    static func load(defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }

    static func markCorrect(_ id: String, defaults: UserDefaults = .standard) {
        var current = load(defaults: defaults)
        guard current.insert(id).inserted else {
            return
        }
        defaults.set(Array(current).sorted(), forKey: key)
    }
}
