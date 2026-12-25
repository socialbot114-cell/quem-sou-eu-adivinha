import Foundation

/// Título no esquema único (docs/roadmap-2.2.0/ESQUEMA_UNICO.md, seção 1).
/// `pistas` traz as três linhas de emoji, na ordem de revelação. `extras` traz o ano, a dica e o gênero original.
struct MoviesFilm: Codable, Identifiable, Equatable {
    let id: String
    let nome: String
    let aliases: [String]
    /// Slug do gênero (`animacao`). O rótulo em português fica em `extras.categoriaOriginal`.
    let categoria: String
    let nivel: Int
    let pistas: [String]
    let alternativas: [String]
    let extras: MoviesExtras
}

/// Campos específicos de filmes, com os nomes originais da origem.
struct MoviesExtras: Codable, Equatable {
    let ano: Int
    /// Texto livre. Só aparece depois da rodada, nunca nas pistas.
    let dica: String?
    let categoriaOriginal: String

    enum CodingKeys: String, CodingKey {
        case ano
        case dica
        case categoriaOriginal = "categoria_original"
    }
}

/// Envelope do arquivo: {"version": 1, "origem": ..., "items": [...]}.
struct MoviesFile: Decodable {
    let version: Int
    let origem: String
    let items: [MoviesFilm]
}

enum MoviesCatalogError: Error, Equatable {
    case missingFile
    case invalidData
    case unsupportedVersion(Int)
    /// Algum nível tem menos títulos do que as rodadas pedem.
    case incomplete
}

/// Carrega o banco de filmes. `override` é o JSON do pacote de conteúdo (ContentPack): se ele não decodificar, vale o do bundle.
/// Quem precisa guarda o resultado.
enum MoviesCatalog {
    static let fileName = "filmes"
    static let subdirectory = "SubGames"
    static let schemaVersion = 1
    /// Títulos mínimos por nível: 3 de nível 1 (rodadas 1 a 3), 3 de nível 2 (rodadas 4 a 6) e 2 de nível 3 (rodadas 7 e 8).
    static let minimumPerLevel: [Int: Int] = [1: 3, 2: 3, 3: 2]

    static func load(bundle: Bundle = .main, override: URL? = nil) throws -> [MoviesFilm] {
        if let override = override, let items = try? decode(at: override) {
            return items
        }
        guard let url = bundle.url(forResource: fileName, withExtension: "json", subdirectory: subdirectory) else {
            throw MoviesCatalogError.missingFile
        }
        return try decode(at: url)
    }

    private static func decode(at url: URL) throws -> [MoviesFilm] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw MoviesCatalogError.missingFile
        }
        let file: MoviesFile
        do {
            file = try JSONDecoder().decode(MoviesFile.self, from: data)
        } catch {
            throw MoviesCatalogError.invalidData
        }
        guard file.version == schemaVersion else {
            throw MoviesCatalogError.unsupportedVersion(file.version)
        }
        // Toda pista tem as três linhas de emoji; o conversor já barra o resto. Aqui é a última defesa.
        guard file.items.allSatisfy({ $0.pistas.count == MoviesEngine.clueLineCount }) else {
            throw MoviesCatalogError.invalidData
        }
        for (level, minimum) in minimumPerLevel {
            let count = file.items.filter { $0.nivel == level }.count
            guard count >= minimum else {
                throw MoviesCatalogError.incomplete
            }
        }
        return file.items
    }
}
