import XCTest

/// Capturas automáticas dos modos Filmes e Marcas (novos na 2.5.0): abre o cartão do modo na aba Jogar,
/// joga uma rodada e fotografa a pergunta, uma dica e a resposta.
///
/// Mesmo método de `NewModesScreenshots`: o roteiro não usa asserções. Cada passo que não acontece escreve uma
/// linha `[MoviesBrandsScreenshots]` no log e anexa `debug-<passo>` com a tela naquele momento; o roteiro segue.
/// Cada captura vira um XCTAttachment (o CI exporta esses anexos com o manifest.json) e, quando o processo
/// de teste recebe SCREENSHOT_DIR, também um PNG nesse diretório.
///
/// Identificadores, conferidos em `Sources/Movies/MoviesGameView.swift` e `Sources/Brands/BrandsGameView.swift`:
/// - cartões: `mode.movies` e `mode.brands` (aba Jogar) e `home-card-movies` e `home-card-brands` (Início).
/// - Filmes: `movies-line-1` (pista em emoji), `movies-hint-genre` ou `movies-hint-line` (dica), `movies-skip`
///   ("Não sei"), `movies-next` (depois da resposta). Digitar o título depende do teclado, então o roteiro não digita.
/// - Marcas: `brands-option-N` (4 opções), `brands-clue` (próxima pista), `brands-next` (depois da resposta).
/// Os dois modos começam direto na rodada, sem tela de início.
final class MoviesBrandsScreenshots: XCTestCase {
    /// Os dois modos novos. `shots` é o prefixo das capturas (`filmes-…`, `marcas-…`).
    private enum Game: String {
        case movies
        case brands

        var shots: String {
            switch self {
            case .movies: return "filmes"
            case .brands: return "marcas"
            }
        }
    }

    private let app = XCUIApplication()
    private var screenshotDirectory: URL?
    /// Nomes já anexados neste teste (inclui `debug-…`), para não repetir a mesma captura.
    private var captured = Set<String>()
    /// Modo da rodada em curso. Usado pela área `modalAboveBar`, que depende dos botões da barra de baixo.
    private var roundKind = ""

    /// Onde o elemento precisa estar na tela para ser tocado.
    private enum Area {
        /// Barra de abas: não rola, toca direto.
        case tabBar
        /// Lista de uma aba: a barra de abas cobre a parte de baixo da tela.
        case rootList
        /// Tela cheia, sem barra de abas por baixo.
        case modal
        /// Tela cheia com barra fixa de ação por baixo: o toque tem que ficar acima do topo dessa barra.
        case modalAboveBar
    }

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
        if let path = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"], !path.isEmpty {
            let directory = URL(fileURLWithPath: path, isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                screenshotDirectory = directory
            } catch {
                log("sem diretório para os PNG (\(path)): \(error.localizedDescription)")
            }
        }
    }

    // MARK: Roteiros

    /// Filmes: 01 aba Jogar com o cartão, 02 pergunta (pistas em emoji), 03 dica, 04 resposta revelada.
    func testCaptureMoviesMode() {
        launchApp()
        playRound(.movies)
    }

    /// Marcas: 01 aba Jogar com o cartão, 02 pergunta (opções), 03 pista extra, 04 resposta.
    func testCaptureBrandsMode() {
        launchApp()
        playRound(.brands)
    }

    // MARK: Rodada

    /// Abre o modo e joga uma rodada, com um passo para cada modo.
    private func playRound(_ game: Game) {
        roundKind = game.rawValue
        let shots = game.shots

        // 01: a aba Jogar com o cartão do modo, fotografada antes do toque. Sem o cartão ali, tenta a Início.
        let inPlay = tapTab("tab.categories") && anyElement(id: "mode.\(roundKind)").waitForExistence(timeout: 8)
        capture("\(shots)-01-jogar", when: inPlay, reason: "cartão mode.\(roundKind) não apareceu na aba Jogar", settle: 1)
        let opened = inPlay
            ? tap(anyElement(id: "mode.\(roundKind)"), in: .rootList, "mode.\(roundKind)")
            : openMode(roundKind)
        guard opened else {
            log("não consegui abrir o modo \(roundKind)")
            return
        }

        switch game {
        case .movies: playMoviesRound(shots: shots)
        case .brands: playBrandsRound(shots: shots)
        }
    }

    /// Filmes: a rodada começa com as pistas em emoji. A dica de gênero (ou a próxima linha) custa pontos.
    /// "Não sei" encerra a rodada e revela o título, com o botão "próxima" na barra de baixo.
    private func playMoviesRound(shots: String) {
        let question = anyElement(id: "movies-line-1")
        let questionReady = question.waitForExistence(timeout: 20)
        capture("\(shots)-02-pergunta", when: questionReady, reason: "pistas de Filmes não apareceram em 20 s", settle: 1)
        guard questionReady else { return }

        let genre = anyElement(id: "movies-hint-genre")
        let hint = genre.exists ? genre : anyElement(id: "movies-hint-line")
        if hint.exists, tap(hint, in: .modalAboveBar, "dica de Filmes") {
            capture("\(shots)-03-dica", settle: 1)
        }

        let skip = anyElement(id: "movies-skip")
        tap(skip, in: .modal, "não sei (Filmes)")
        let revealed = anyElement(id: "movies-next").waitForExistence(timeout: 8)
        capture("\(shots)-04-resposta", when: revealed, reason: "Filmes não revelou o título (sem 'movies-next')", settle: 1.5)
    }

    /// Marcas: 4 opções de marca. A pista extra (`brands-clue`) mostra a próxima pista. Uma opção errada fica
    /// bloqueada e o roteiro tenta a seguinte, até "próximo" aparecer. A rodada termina no acerto.
    private func playBrandsRound(shots: String) {
        let firstOption = anyElement(id: "brands-option-0")
        let optionsReady = firstOption.waitForExistence(timeout: 20)
        capture("\(shots)-02-pergunta", when: optionsReady, reason: "opções de Marcas não apareceram em 20 s", settle: 1)
        guard optionsReady else { return }

        let clue = anyElement(id: "brands-clue")
        if clue.exists, tap(clue, in: .modalAboveBar, "pista extra de Marcas") {
            capture("\(shots)-03-dica", settle: 1)
        }

        let next = anyElement(id: "brands-next")
        for index in 0..<4 where !next.exists {
            let option = anyElement(id: "brands-option-\(index)")
            if option.exists, option.isEnabled {
                tap(option, in: .modalAboveBar, "marca, opção \(index)")
                pause(1)
            }
        }
        let ended = next.waitForExistence(timeout: 8)
        capture("\(shots)-04-resposta", when: ended, reason: "a rodada de Marcas não terminou (sem 'brands-next')", settle: 1.5)
    }

    // MARK: Abrir modo

    /// Abre o cartão `mode.<kind>` pela aba Jogar ou, se não aparecer, pelo `home-card-<kind>` da Início.
    private func openMode(_ kind: String) -> Bool {
        let attempts: [(tab: String, card: String)] = [
            ("tab.categories", "mode.\(kind)"),
            ("tab.home", "home-card-\(kind)"),
        ]
        for attempt in attempts {
            guard tapTab(attempt.tab) else {
                log("aba \(attempt.tab) não tocou")
                continue
            }
            let card = anyElement(id: attempt.card)
            guard card.waitForExistence(timeout: 4) else {
                log("cartão \(attempt.card) não apareceu na aba \(attempt.tab)")
                continue
            }
            log("cartão \(attempt.card) encontrado (tipo \(card.elementType.rawValue))")
            if tap(card, in: .rootList, attempt.card) {
                return true
            }
        }
        return false
    }

    // MARK: Consultas

    /// Qualquer elemento com este identificador, do tipo que for (cartões de modo não expõem traço de botão).
    private func anyElement(id identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Botão cujo rótulo contém o texto (ou é igual, com `exact`). Sem diferenciar maiúsculas nem acentos.
    private func button(_ text: String, exact: Bool = false) -> XCUIElement {
        app.buttons.matching(textPredicate(text, exact: exact)).firstMatch
    }

    private func textPredicate(_ text: String, exact: Bool) -> NSPredicate {
        exact
            ? NSPredicate(format: "label == %@", text)
            : NSPredicate(format: "label CONTAINS[cd] %@", text)
    }

    // MARK: Toques e rolagem

    private func launchApp() {
        app.launchArguments = ["-onboarding.completed", "YES", "-onboarding.done.v1", "YES"]
        app.launch()
        let skipOnboarding = button("Pular", exact: true)
        if skipOnboarding.waitForExistence(timeout: 2) {
            tap(skipOnboarding, in: .modal, "Pular onboarding")
        }
    }

    @discardableResult
    private func tapTab(_ identifier: String) -> Bool {
        tap(anyElement(id: identifier), in: .tabBar, identifier)
    }

    /// Espera o elemento, rola até ele entrar na faixa tocável e toca no centro. Devolve false se não der.
    @discardableResult
    private func tap(_ element: XCUIElement, in area: Area, _ name: String, timeout: TimeInterval = 5) -> Bool {
        guard element.waitForExistence(timeout: timeout) else {
            log("toque em \(name): o elemento não existe")
            return false
        }
        guard reveal(element, in: area), element.exists else {
            log("toque em \(name): não chegou à área tocável")
            return false
        }
        // Toca no centro, ou num ponto acima do que a barra de abas (ou a barra de ação) cobre quando o centro fica embaixo dela.
        let frame = element.frame
        var dy: CGFloat = 0.5
        if area != .tabBar, frame.height > 0 {
            let targetY = min(frame.midY, coveredTop(in: area) - 24)
            dy = min(max((targetY - frame.minY) / frame.height, 0.05), 0.95)
        }
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: dy)).tap()
        log("toquei \(name)")
        return true
    }

    /// Rola até o elemento ficar visível na faixa tocável: o meio dele abaixo do topo e o começo dele
    /// acima do que a barra de abas cobre. Nas listas com barra de abas, o último cartão fica só com o topo visível.
    @discardableResult
    private func reveal(_ element: XCUIElement, in area: Area) -> Bool {
        if area == .tabBar {
            return element.exists
        }
        // Em tela cheia o botão "Sair" fica logo abaixo da barra de status, por isso o topo é mais baixo.
        let top = app.frame.minY + (area == .rootList ? 120 : 40)
        let covered = coveredTop(in: area)
        func isVisible(_ frame: CGRect) -> Bool {
            frame.height > 0 && frame.midY >= top && frame.minY + 12 <= covered
        }
        for _ in 0..<12 {
            guard element.exists else { return false }
            let frame = element.frame
            if isVisible(frame) {
                return true
            }
            let scroller = verticalScroller()
            if frame.minY + 12 > covered {
                scroller.swipeUp()
            } else {
                scroller.swipeDown()
            }
        }
        return element.exists && isVisible(element.frame)
    }

    /// Altura (y, em pontos) a partir da qual a tela fica coberta: a barra de abas nas listas, o fim da tela nas outras.
    /// Com barra fixa de ação, o topo dessa barra: o primeiro botão de ação que estiver na tela
    /// (próximo, enviar, "Não sei" do modo da rodada).
    private func coveredTop(in area: Area) -> CGFloat {
        let screen = app.frame
        switch area {
        case .tabBar, .modal:
            return screen.maxY - 40
        case .modalAboveBar:
            let bar = [
                anyElement(id: "\(roundKind)-next"),
                anyElement(id: "movies-submit"),
                anyElement(id: "\(roundKind)-skip"),
                button("Não sei"),
            ].first { $0.exists }
            guard let action = bar else { return screen.maxY - 40 }
            return action.frame.minY - 16
        case .rootList:
            let tab = anyElement(id: "tab.home")
            let tabTop = tab.exists ? tab.frame.minY : screen.maxY - 100
            return tabTop - 10
        }
    }

    /// A rolagem vertical da tela: a mais alta entre as que ocupam quase toda a largura. Sem nenhuma, a própria app.
    private func verticalScroller() -> XCUIElement {
        let width = app.frame.width
        var best: XCUIElement?
        var bestHeight: CGFloat = 0
        for scroller in app.scrollViews.allElementsBoundByIndex where scroller.exists {
            let frame = scroller.frame
            if frame.width >= width * 0.9, frame.height > bestHeight {
                best = scroller
                bestHeight = frame.height
            }
        }
        let fallback: XCUIElement = app
        return best ?? fallback
    }

    // MARK: Capturas

    /// Anexa a captura ao xcresult e, se houver diretório, grava o PNG. Sem `ready`, registra o pulo e tira `debug-<nome>`.
    private func capture(
        _ name: String,
        when ready: Bool = true,
        reason: String = "tela esperada não apareceu",
        settle: TimeInterval = 0
    ) {
        guard ready else {
            skip(name, reason: reason)
            return
        }
        guard !captured.contains(name) else { return }
        pause(settle)
        attachScreen(named: name)
    }

    /// Registra um passo pulado e, uma vez por nome, anexa a tela atual como `debug-<nome>`.
    private func skip(_ name: String, reason: String) {
        log("pulando \(name): \(reason)")
        guard !captured.contains("debug-\(name)") else { return }
        attachScreen(named: "debug-\(name)")
    }

    private func attachScreen(named name: String) {
        let screenshot = app.screenshot()

        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        captured.insert(name)
        log("capturado \(name)")

        guard let directory = screenshotDirectory else { return }
        let url = directory.appendingPathComponent("\(name).png")
        do {
            try screenshot.pngRepresentation.write(to: url, options: .atomic)
        } catch {
            log("falha ao gravar \(name).png: \(error.localizedDescription)")
        }
    }

    private func pause(_ seconds: TimeInterval) {
        guard seconds > 0 else { return }
        Thread.sleep(forTimeInterval: seconds)
    }

    private func log(_ message: String) {
        print("[MoviesBrandsScreenshots] \(message)")
    }
}
