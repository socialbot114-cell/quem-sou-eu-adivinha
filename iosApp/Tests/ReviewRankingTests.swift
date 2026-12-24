import XCTest
@testable import QuemSouEu

// MARK: - Pedido de avaliação

@MainActor
final class ReviewPrompterTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86_400
    private let current = "2.4.0"

    private func ask(wins: Int, lastRequest: Date?, versionAsked: String?) -> Bool {
        ReviewPrompter.shouldRequest(
            wins: wins,
            lastRequest: lastRequest,
            versionAsked: versionAsked,
            currentVersion: current,
            now: now
        )
    }

    /// 1. Duas vitórias não bastam, mesmo sem nenhum pedido anterior.
    func testNaoPedeAbaixoDoLimiteDeVitorias() {
        XCTAssertFalse(ask(wins: 2, lastRequest: nil, versionAsked: nil))
    }

    /// 2. No limite exato de 3 vitórias, sem pedido anterior, pede.
    func testPedeNoLimiteExatoNuncaPedido() {
        XCTAssertTrue(ask(wins: 3, lastRequest: nil, versionAsked: nil))
    }

    /// 3. Já pedido nesta versão: não pede de novo, mesmo 30 dias depois.
    func testNaoPedeDeNovoNestaVersao() {
        XCTAssertFalse(ask(wins: 40, lastRequest: now.addingTimeInterval(-30 * day), versionAsked: current))
    }

    /// 4. Versão nova com 14 dias exatos desde o último pedido: pede.
    func testPedeNaVersaoNovaComExatos14Dias() {
        XCTAssertTrue(ask(wins: 3, lastRequest: now.addingTimeInterval(-14 * day), versionAsked: "2.3.0"))
    }

    /// 5. Versão nova, mas só 13 dias desde o último pedido: não pede.
    func testNaoPedeComMenosDe14Dias() {
        XCTAssertFalse(ask(wins: 3, lastRequest: now.addingTimeInterval(-13 * day), versionAsked: "2.3.0"))
    }

    /// 6. Usuário antigo, com muitas vitórias, último pedido há mais de um ano em outra versão: pede.
    func testPedeUsuarioAntigoEmVersaoNova() {
        XCTAssertTrue(ask(wins: 50, lastRequest: now.addingTimeInterval(-400 * day), versionAsked: "2.2.0"))
    }

    /// 7. Data do último pedido no futuro (relógio alterado): não pede.
    func testNaoPedeComDataDoUltimoPedidoNoFuturo() {
        XCTAssertFalse(ask(wins: 5, lastRequest: now.addingTimeInterval(3 * day), versionAsked: "2.3.0"))
    }

    /// 8. Versão já marcada como pedida, sem data gravada: não pede (a versão vale mesmo sem data).
    func testNaoPedeSeVersaoJaMarcadaMesmoSemData() {
        XCTAssertFalse(ask(wins: 3, lastRequest: nil, versionAsked: current))
    }
}

// MARK: - Ranking local

@MainActor
final class RankingStoreTests: XCTestCase {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeDefaults() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "tests.ranking.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        return (defaults, suite)
    }

    private func entry(_ score: Int, minute: Int) -> RankingEntry {
        RankingEntry(id: UUID(), score: score, maxScore: 100, date: base.addingTimeInterval(Double(minute) * 60))
    }

    /// Ordena da maior pontuação para a menor e corta na 10ª posição, descartando as piores.
    func testOrdenaEMantemSoDezMelhores() {
        let scores = [5, 90, 40, 70, 10, 100, 60, 20, 80, 30, 50, 15]
        var entries: [RankingEntry] = []
        for (index, score) in scores.enumerated() {
            entries = RankingStore.insert(entry(score, minute: index), into: entries)
        }

        XCTAssertEqual(entries.count, RankingStore.limit)
        XCTAssertEqual(entries.map(\.score), [100, 90, 80, 70, 60, 50, 40, 30, 20, 15])
    }

    /// Empate de pontuação: quem chegou antes fica na frente.
    func testEmpateFicaQuemChegouAntes() {
        var entries: [RankingEntry] = []
        entries = RankingStore.insert(entry(50, minute: 5), into: entries)
        entries = RankingStore.insert(entry(50, minute: 1), into: entries)

        XCTAssertEqual(entries.map(\.date), [base.addingTimeInterval(60), base.addingTimeInterval(300)])
    }

    /// Com a opção desligada nada é gravado. Ligada, o evento de partida entra no ranking e corta em 10.
    func testIngestRespeitaOptInELimitaDez() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = RankingStore(defaults: defaults)

        store.ingest(.gameFinished(kind: .flags, score: 99, maxScore: 100), at: base)
        XCTAssertTrue(store.board(.flags).entries.isEmpty)

        store.setEnabled(true)
        for score in 1...12 {
            store.ingest(.gameFinished(kind: .flags, score: score * 5, maxScore: 100), at: base.addingTimeInterval(Double(score)))
        }

        let board = store.board(.flags)
        XCTAssertEqual(board.entries.count, RankingStore.limit)
        XCTAssertEqual(board.entries.first?.score, 60)
        XCTAssertEqual(board.entries.last?.score, 15)
        XCTAssertTrue(store.board(.hangman).entries.isEmpty)
    }
}
