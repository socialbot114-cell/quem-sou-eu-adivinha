import XCTest
@testable import QuemSouEu

// MARK: - Relatos "resposta errada"

@MainActor
final class AnswerReportStoreTests: XCTestCase {

    private func makeDefaults() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "tests.answerreports.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        return (defaults, suite)
    }

    // MARK: - Adição e duplicata

    func testRelatoNovoEntraNaContagem() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "")

        XCTAssertEqual(store.count, 1)
    }

    func testMesmoJogoEMesmoIdNaoDuplica() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "primeira")
        store.add(kind: .flags, itemID: "br", note: "segunda")

        XCTAssertEqual(store.count, 1)
        XCTAssertEqual(store.reports.first?.note, "primeira", "o primeiro relato do par fica")
    }

    func testMesmoIdEmJogoDiferenteEhOutroRelato() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "")
        store.add(kind: .hangman, itemID: "br", note: "")

        XCTAssertEqual(store.count, 2)
    }

    func testIdVazioNaoEntra() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "   ", note: "x")

        XCTAssertEqual(store.count, 0)
    }

    func testRelatosPersistemEntreInstancias() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        AnswerReportStore(defaults: defaults).add(kind: .movies, itemID: "tt001", note: "ano errado")
        let reloaded = AnswerReportStore(defaults: defaults)

        XCTAssertEqual(reloaded.count, 1)
        XCTAssertEqual(reloaded.reports.first?.kind, SubGameKind.movies.rawValue)
        XCTAssertEqual(reloaded.reports.first?.itemID, "tt001")
    }

    // MARK: - Limite

    func testLimiteDe500DescartaOMaisAntigo() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        for index in 1...501 {
            store.add(kind: .flags, itemID: "item-\(index)", note: "")
        }

        XCTAssertEqual(store.count, 500)
        XCTAssertEqual(store.reports.first?.itemID, "item-2", "o item-1, o mais antigo, sai")
        XCTAssertEqual(store.reports.last?.itemID, "item-501")
    }

    // MARK: - Nota

    func testNotaComQuebraDeLinhaFicaEmUmaLinha() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "linha um\nlinha dois\tfim\r\n")

        XCTAssertEqual(store.reports.first?.note, "linha um linha dois fim")
        XCTAssertEqual(store.exportText().components(separatedBy: "\n").count, 1)
    }

    func testNotaEhCortadaEm280Caracteres() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)
        let longNote = String(repeating: "a", count: 400)

        store.add(kind: .brands, itemID: "marca-1", note: longNote)

        XCTAssertEqual(store.reports.first?.note.count, AnswerReportStore.noteLimit)
    }

    // MARK: - Export

    func testExportVazioSemRelatos() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        XCTAssertEqual(store.exportText(), "")
    }

    func testExportTemUmaLinhaPorRelatoComJogoIdEsaid() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "")
        store.add(kind: .hangman, itemID: "forca-7", note: "letra errada")

        let lines = store.exportText().components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines[0].hasSuffix(" | Qual bandeira? | br | sem nota"), lines[0])
        XCTAssertTrue(lines[1].hasSuffix(" | Forca Brasileira | forca-7 | letra errada"), lines[1])
    }

    func testExportDataEstaEmPtBr() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)

        store.add(kind: .flags, itemID: "br", note: "")

        let line = store.exportText()
        let datePart = String(line.prefix(16))

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo")
        formatter.dateFormat = "dd/MM/yyyy HH:mm"
        XCTAssertNotNil(formatter.date(from: datePart), datePart)
    }

    // MARK: - Limpeza

    func testClearEsvaziaEPersiste() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AnswerReportStore(defaults: defaults)
        store.add(kind: .flags, itemID: "br", note: "")

        store.clear()

        XCTAssertEqual(store.count, 0)
        XCTAssertEqual(store.exportText(), "")
        XCTAssertEqual(AnswerReportStore(defaults: defaults).count, 0)
    }
}

// MARK: - ContentPack

final class ContentPackTests: XCTestCase {

    private let validContent = #"{"schemaVersion": 1, "itens": [{"id": "leao"}]}"#

    private func makeTempRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("contentpack-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func manifestJSON(schema: Int = 1, version: Int = 7, name: String = "animais.json", sha: String) -> String {
        #"{"schemaVersion": \#(schema), "version": \#(version), "files": [{"name": "\#(name)", "sha256": "\#(sha)"}]}"#
    }

    /// Escreve um pacote instalado direto em `base/ContentPacks`, sem passar por `install`.
    private func writeInstalled(base: URL, manifest: String, fileData: Data) throws {
        let root = base.appendingPathComponent(ContentPack.folderName, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data(manifest.utf8).write(to: root.appendingPathComponent(ContentPack.manifestName))
        try fileData.write(to: root.appendingPathComponent("animais.json"))
    }

    /// Monta uma pasta de origem (manifest + animais.json). O hash do manifesto é o real, salvo se `sha` for passado.
    private func makeSource(in root: URL, content: String, schema: Int = 1, version: Int = 7, sha: String? = nil) throws -> URL {
        let source = root.appendingPathComponent("source-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let data = Data(content.utf8)
        let digest = sha ?? ContentPack.sha256Hex(data)
        try Data(manifestJSON(schema: schema, version: version, sha: digest).utf8)
            .write(to: source.appendingPathComponent(ContentPack.manifestName))
        try data.write(to: source.appendingPathComponent("animais.json"))
        return source
    }

    // MARK: - Hash

    func testSha256HexBateComVetorConhecido() {
        // SHA-256 de "abc"
        XCTAssertEqual(
            ContentPack.sha256Hex(Data("abc".utf8)),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        )
    }

    func testHashCertoDevolveOCaminho() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(validContent.utf8)
        try writeInstalled(
            base: root,
            manifest: manifestJSON(sha: ContentPack.sha256Hex(data)),
            fileData: data
        )

        let url = ContentPack.url(for: "animais", baseDirectory: root)

        XCTAssertEqual(url?.lastPathComponent, "animais.json")
    }

    func testHashErradoDevolveNilEUsaBundle() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(validContent.utf8)
        let wrongHash = String(repeating: "0", count: 64)
        try writeInstalled(base: root, manifest: manifestJSON(sha: wrongHash), fileData: data)

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    func testArquivoAlteradoDepoisDaInstalacaoDevolveNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let source = try makeSource(in: root, content: validContent)
        try ContentPack.install(from: source, baseDirectory: root)

        let installed = root.appendingPathComponent(ContentPack.folderName).appendingPathComponent("animais.json")
        try Data(#"{"schemaVersion": 1, "itens": []}"#.utf8).write(to: installed)

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    // MARK: - Schema

    func testSchemaErradoNoArquivoDevolveNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(#"{"schemaVersion": 2, "itens": []}"#.utf8)
        try writeInstalled(base: root, manifest: manifestJSON(sha: ContentPack.sha256Hex(data)), fileData: data)

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    func testSchemaErradoNoManifestDevolveNilEVersaoNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(validContent.utf8)
        try writeInstalled(
            base: root,
            manifest: manifestJSON(schema: 2, sha: ContentPack.sha256Hex(data)),
            fileData: data
        )

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
        XCTAssertNil(ContentPack.installedVersion(baseDirectory: root))
    }

    func testJSONQueNaoDecodificaDevolveNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data("isto não é json".utf8)
        try writeInstalled(base: root, manifest: manifestJSON(sha: ContentPack.sha256Hex(data)), fileData: data)

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    func testInstalarSchemaErradoLancaErroEMantemOAnterior() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let good = try makeSource(in: root, content: validContent, version: 7)
        try ContentPack.install(from: good, baseDirectory: root)

        let badSchema = try makeSource(in: root, content: validContent, schema: 2, version: 8)
        XCTAssertThrowsError(try ContentPack.install(from: badSchema, baseDirectory: root)) { error in
            XCTAssertEqual(error as? ContentPackError, .unsupportedSchema(2))
        }

        XCTAssertEqual(ContentPack.installedVersion(baseDirectory: root), 7)
        XCTAssertNotNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    // MARK: - Instalação

    func testInstalarHashErradoLancaErro() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let source = try makeSource(in: root, content: validContent, sha: String(repeating: "f", count: 64))

        XCTAssertThrowsError(try ContentPack.install(from: source, baseDirectory: root)) { error in
            XCTAssertEqual(error as? ContentPackError, .hashMismatch("animais.json"))
        }
        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
        XCTAssertNil(ContentPack.installedVersion(baseDirectory: root))
    }

    func testInstalarPacoteValidoExpoeVersaoEOCaminho() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let source = try makeSource(in: root, content: validContent, version: 7)

        try ContentPack.install(from: source, baseDirectory: root)

        XCTAssertEqual(ContentPack.installedVersion(baseDirectory: root), 7)
        XCTAssertNotNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    func testInstalarSobrePacoteAnteriorTrocaAVersao() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try ContentPack.install(from: try makeSource(in: root, content: validContent, version: 7), baseDirectory: root)

        try ContentPack.install(from: try makeSource(in: root, content: validContent, version: 8), baseDirectory: root)

        XCTAssertEqual(ContentPack.installedVersion(baseDirectory: root), 8)
    }

    func testSemPacoteDevolveNilEVersaoNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
        XCTAssertNil(ContentPack.installedVersion(baseDirectory: root))
    }

    func testArquivoQueNaoEstaNoManifestoDevolveNil() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(validContent.utf8)
        try writeInstalled(
            base: root,
            manifest: manifestJSON(name: "outro.json", sha: ContentPack.sha256Hex(data)),
            fileData: data
        )

        XCTAssertNil(ContentPack.url(for: "animais", baseDirectory: root))
    }

    func testNomeComCaminhoNaoEhAceito() throws {
        let root = try makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = Data(validContent.utf8)
        try writeInstalled(base: root, manifest: manifestJSON(sha: ContentPack.sha256Hex(data)), fileData: data)

        XCTAssertNil(ContentPack.url(for: "../animais", baseDirectory: root))
        XCTAssertNil(ContentPack.url(for: "sub/animais", baseDirectory: root))
    }
}
