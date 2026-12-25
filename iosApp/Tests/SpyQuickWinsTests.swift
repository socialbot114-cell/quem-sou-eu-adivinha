import SwiftUI
import XCTest
@testable import QuemSouEu

@MainActor
final class SpyQuickWinsTests: XCTestCase {

    // MARK: - 7.18 tempo de discussão

    func testDiscussaoPadraoContinua300Segundos() {
        let game = SpyPassPlayGame()
        XCTAssertEqual(SpyPassPlayGame.defaultDiscussionSeconds, 300)
        XCTAssertEqual(game.discussionSeconds, 300)
    }

    func testOpcoesDeDiscussaoSao60_120_300() {
        XCTAssertEqual(SpyPassPlayGame.discussionChoices, [60, 120, 300])
    }

    func testEscolheUmDosTemposDaLista() {
        let game = SpyPassPlayGame()
        game.chooseDiscussionSeconds(60)
        XCTAssertEqual(game.discussionSeconds, 60)
        game.chooseDiscussionSeconds(120)
        XCTAssertEqual(game.discussionSeconds, 120)
        game.chooseDiscussionSeconds(300)
        XCTAssertEqual(game.discussionSeconds, 300)
    }

    func testTempoForaDaListaEIgnorado() {
        let game = SpyPassPlayGame()
        game.chooseDiscussionSeconds(60)
        game.chooseDiscussionSeconds(90)
        XCTAssertEqual(game.discussionSeconds, 60)
    }

    // MARK: - 7.20 resumo de regras no passa o celular

    func testResumoTemTresLinhas() {
        XCTAssertEqual(SpyPassPlayGame.handoffRules.count, 3)
        XCTAssertTrue(SpyPassPlayGame.handoffRules.allSatisfy { !$0.isEmpty })
    }

    func testResumoSoAparecenaPrimeiraRodada() {
        let game = SpyPassPlayGame()
        game.startSession()
        XCTAssertEqual(game.round, 1)
        XCTAssertTrue(game.showsHandoffRules)

        game.startRound()
        XCTAssertEqual(game.round, 2)
        XCTAssertFalse(game.showsHandoffRules)
    }

    // MARK: - 7.16 tela acesa na partida

    func testTelaAcesaSoComTelaAbertaEAppAtivo() {
        XCTAssertTrue(SpyKeepAwake.idleTimerDisabled(openScreens: 1, phase: .active))
        XCTAssertTrue(SpyKeepAwake.idleTimerDisabled(openScreens: 2, phase: .active))
        XCTAssertFalse(SpyKeepAwake.idleTimerDisabled(openScreens: 0, phase: .active))
        XCTAssertFalse(SpyKeepAwake.idleTimerDisabled(openScreens: 1, phase: .inactive))
        XCTAssertFalse(SpyKeepAwake.idleTimerDisabled(openScreens: 1, phase: .background))
        XCTAssertFalse(SpyKeepAwake.idleTimerDisabled(openScreens: 0, phase: .background))
    }

    func testContagemDeTelasSobeDesceSemFicarNegativa() {
        while SpyKeepAwake.openScreens > 0 {
            SpyKeepAwake.screenClosed()
        }
        SpyKeepAwake.screenClosed()
        XCTAssertEqual(SpyKeepAwake.openScreens, 0)

        SpyKeepAwake.screenOpened()
        SpyKeepAwake.screenOpened()
        XCTAssertEqual(SpyKeepAwake.openScreens, 2)

        SpyKeepAwake.screenClosed()
        XCTAssertEqual(SpyKeepAwake.openScreens, 1)
        SpyKeepAwake.screenClosed()
        XCTAssertEqual(SpyKeepAwake.openScreens, 0)
    }
}
