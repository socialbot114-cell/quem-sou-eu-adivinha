import Foundation

/// Marca de Qual é a marca? (Resources/SubGames/logos.json, versão 1, modo só texto).
/// `pistas` tem quatro textos, nesta ordem: setor, origem, fato e a pista mais forte. Nenhuma traz o nome da marca.
/// Os campos `alternativas` e `extras` do arquivo não são lidos: os distratores saem do setor (`categoria`).
struct BrandsBrand: Codable, Identifiable, Equatable {
    let id: String
    let nome: String
    let aliases: [String]
    let categoria: String
    let nivel: Int
    let pistas: [String]
}

/// Envelope do arquivo: {"version": 1, "origem": ..., "fonte": ..., "items": [...]}.
struct BrandsFile: Decodable {
    let version: Int
    let items: [BrandsBrand]
}

enum BrandsCatalogError: Error, Equatable {
    case missingFile
    case invalidData
    case unsupportedVersion(Int)
    /// Menos marcas válidas do que as opções de uma rodada pedem.
    case incomplete
}

/// Carrega o banco de marcas. `override` é o JSON do pacote de conteúdo (ContentPack); se ele não decodificar, vale o do bundle.
/// Quem precisa guarda o resultado.
enum BrandsCatalog {
    static let fileName = "logos"
    static let subdirectory = "SubGames"
    static let schemaVersion = 1
    /// Cada marca tem exatamente quatro pistas de texto.
    static let clueCount = 4

    static func load(bundle: Bundle = .main, override: URL? = nil) throws -> [BrandsBrand] {
        if let override = override, let items = try? decode(at: override) {
            return items
        }
        guard let url = bundle.url(forResource: fileName, withExtension: "json", subdirectory: subdirectory) else {
            throw BrandsCatalogError.missingFile
        }
        return try decode(at: url)
    }

    /// Marca usável: nome, setor e nível válidos e exatamente quatro pistas preenchidas. O resto sai do sorteio.
    static func isUsable(_ brand: BrandsBrand) -> Bool {
        let name = brand.nome.trimmingCharacters(in: .whitespacesAndNewlines)
        let sector = brand.categoria.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !sector.isEmpty, (1...3).contains(brand.nivel), brand.pistas.count == clueCount else {
            return false
        }
        return brand.pistas.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func decode(at url: URL) throws -> [BrandsBrand] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw BrandsCatalogError.missingFile
        }
        let file: BrandsFile
        do {
            file = try JSONDecoder().decode(BrandsFile.self, from: data)
        } catch {
            throw BrandsCatalogError.invalidData
        }
        guard file.version == schemaVersion else {
            throw BrandsCatalogError.unsupportedVersion(file.version)
        }
        // Id repetido fica só na primeira ocorrência. Marca inválida sai antes do sorteio.
        var seen = Set<String>()
        let usable = file.items.filter { isUsable($0) && seen.insert($0.id).inserted }
        guard usable.count >= BrandsEngine.optionCount else {
            throw BrandsCatalogError.incomplete
        }
        return usable
    }
}

/// Nome do setor no texto do narrador ("do setor de ..."). Setor desconhecido vira o id legível.
enum BrandsSector {
    static func name(for categoria: String) -> String {
        names[categoria] ?? categoria.replacingOccurrences(of: "-", with: " ")
    }

    private static let names: [String: String] = [
        "tecnologia": "tecnologia",
        "comida": "alimentos e bebidas",
        "esporte": "esporte",
        "moda": "moda",
        "carros": "automóveis",
        "varejo": "varejo",
        "bancos": "bancos e pagamentos",
        "midia": "mídia e entretenimento"
    ]
}
