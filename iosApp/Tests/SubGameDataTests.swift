import XCTest

/// Confere os JSONs dos sub-jogos. Usa só JSONSerialization, sem tipos do app.
final class SubGameDataTests: XCTestCase {
    private static let minimos: [(nome: String, minimo: Int)] = [
        ("bandeiras", 120),
        ("forca", 650),
        ("filmes", 150),
        ("logos", 100),
    ]

    /// iosApp/Tests/SubGameDataTests.swift -> iosApp/Resources/SubGames
    private var pastaDosJSONs: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/SubGames", isDirectory: true)
    }

    private func itens(_ nome: String, file: StaticString = #filePath, line: UInt = #line) throws -> [[String: Any]] {
        let url = pastaDosJSONs.appendingPathComponent("\(nome).json")
        let dados = try Data(contentsOf: url)
        let raiz = try JSONSerialization.jsonObject(with: dados)
        let envelope = try XCTUnwrap(raiz as? [String: Any], "\(nome): raiz nao e objeto", file: file, line: line)
        XCTAssertEqual(envelope["version"] as? Int, 1, "\(nome): version", file: file, line: line)
        return try XCTUnwrap(envelope["items"] as? [[String: Any]], "\(nome): items ausente", file: file, line: line)
    }

    func testContagensMinimas() throws {
        for (nome, minimo) in Self.minimos {
            let total = try itens(nome).count
            XCTAssertGreaterThanOrEqual(total, minimo, "\(nome): \(total) itens; minimo \(minimo)")
        }
    }

    func testIdsUnicosPorArquivo() throws {
        for (nome, _) in Self.minimos {
            let lista = try itens(nome)
            let ids = lista.compactMap { $0["id"] as? String }
            XCTAssertEqual(ids.count, lista.count, "\(nome): item sem id textual")
            XCTAssertEqual(Set(ids).count, ids.count, "\(nome): ids repetidos")
        }
    }

    /// Garante que project.yml copia Resources/SubGames para o app (pasta de referência).
    func testJSONsEstaoNoBundleDoApp() {
        for (nome, _) in Self.minimos {
            XCTAssertNotNil(
                Bundle.main.url(forResource: nome, withExtension: "json", subdirectory: "SubGames"),
                "\(nome).json fora do bundle do app: confira Resources/SubGames em iosApp/project.yml"
            )
        }
    }
}
