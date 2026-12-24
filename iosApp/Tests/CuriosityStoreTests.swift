import XCTest
@testable import QuemSouEu

/// Confere curiosidades.json e CuriosityStore. Os JSONs são lidos pelo caminho do repositório.
final class CuriosityStoreTests: XCTestCase {
    /// iosApp/Tests/CuriosityStoreTests.swift -> iosApp/Resources/KnowledgeBase
    private static var knowledgeBase: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/KnowledgeBase")
    }

    private func loadData(_ name: String) throws -> Data {
        try Data(contentsOf: Self.knowledgeBase.appendingPathComponent(name))
    }

    private func curiosityTexts() throws -> [String: String] {
        let data = try loadData("curiosidades.json")
        return try XCTUnwrap(CuriosityStore.texts(from: data), "curiosidades.json inválido ou com versão diferente de 1")
    }

    private func peopleIDs() throws -> Set<String> {
        var ids = Set<String>()
        for name in ["character-expansion.json", "knowledge.json"] {
            let data = try loadData(name)
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let people = json?["people"] as? [[String: Any]] ?? []
            for person in people {
                if let id = person["id"] as? String {
                    ids.insert(id)
                }
            }
        }
        return ids
    }

    func testArquivoTemVersaoUmComItens() throws {
        XCTAssertFalse(try curiosityTexts().isEmpty)
    }

    func testTextosNaoSaoVaziosTemAteCentoEQuarentaCaracteresENaoSeRepetem() throws {
        let texts = try curiosityTexts()
        for (id, texto) in texts {
            XCTAssertFalse(texto.isEmpty, id)
            XCTAssertLessThanOrEqual(texto.count, 140, id)
        }
        XCTAssertEqual(Set(texts.values).count, texts.count, "há textos repetidos")
    }

    func testTodosOsIdsExistemNaBaseDePersonagens() throws {
        let known = try peopleIDs()
        let unknown = try curiosityTexts().keys.filter { !known.contains($0) }.sorted()
        XCTAssertTrue(unknown.isEmpty, "ids sem personagem: \(unknown)")
    }

    func testIdSemCuriosidadeDevolveNil() {
        XCTAssertNil(CuriosityStore.fact(forCharacterID: "id-que-nao-existe"))
    }

    func testIdComCuriosidadeDevolveOTextoDoArquivo() throws {
        let texts = try curiosityTexts()
        let id = try XCTUnwrap(texts.keys.sorted().first)
        XCTAssertEqual(CuriosityStore.fact(forCharacterID: id), texts[id])
    }

    func testDadosInvalidosNaoViramCuriosidades() {
        XCTAssertNil(CuriosityStore.texts(from: Data("{\"version\":2,\"items\":{}}".utf8)))
        XCTAssertNil(CuriosityStore.texts(from: Data("nao e json".utf8)))
    }
}
