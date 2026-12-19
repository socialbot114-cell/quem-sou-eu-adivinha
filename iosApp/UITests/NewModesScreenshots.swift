import XCTest

/// Capturas automáticas dos modos novos (espião e descubra o lugar) e das telas em volta deles.
///
/// Cada captura vai para o xcresult como XCTAttachment e, quando o processo de teste recebe SCREENSHOT_DIR
/// (no CI: `TEST_RUNNER_SCREENSHOT_DIR`), também como PNG nesse diretório.
/// O roteiro não falha: cada elemento é esperado e checado antes de tocar, e uma tela que não aparece
/// só pula a sua captura. Por isso o teste não usa asserções.
final class NewModesScreenshots: XCTestCase {
    private let app = XCUIApplication()
    private var screenshotDirectory: URL?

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

    func testCaptureNewModes() {
        app.launchArguments = ["-onboarding.completed", "YES"]
        app.launch()

        let skipOnboarding = app.buttons["Pular"]
        if skipOnboarding.waitForExistence(timeout: 2) {
            tap(skipOnboarding)
        }

        // 01: Início, com a seção "Modos de jogo" visível.
        tap(app.buttons["tab.home"])
        let modesHeader = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[cd] %@", "Modos de jogo")).firstMatch
        let homeReady = modesHeader.waitForExistence(timeout: 10) && scrollUntilVisible(modesHeader)
        capture("01-home", when: homeReady)

        // 02: aba Jogar, com as categorias.
        let categoriesReady = tap(app.buttons["tab.categories"])
            && app.buttons["category.all"].waitForExistence(timeout: 8)
        capture("02-jogar", when: categoriesReady)

        // 03 a 06: modo espião, do setup até as pistas.
        let spyOpened = tapFirst([app.buttons["mode.spy"], app.buttons["home.spy"]])
        let distribute = app.buttons["Distribuir cartas"]
        let spySetupReady = spyOpened && distribute.waitForExistence(timeout: 8)
        capture("03-spy-setup", when: spySetupReady)

        if spySetupReady {
            tap(distribute)
            let card = buttonContaining("Carta virada")
            let revealed = card.waitForExistence(timeout: 6) && tap(card)
            if revealed { pause(1.2) }
            capture("04-spy-card", when: revealed)

            if tap(app.buttons["Começar as pistas"]) {
                pause(4)
                capture("05-spy-clues", when: true)

                pause(8)
                let clueOption = buttonContaining("“")
                if clueOption.exists {
                    tap(clueOption)
                    pause(1)
                }
                capture("06-spy-clues-later", when: true)
            }
        }
        dismissModal()

        // 07 a 09: modo descubra o lugar, do setup até a primeira pista.
        let geoOpened = tapFirst([app.buttons["mode.geo"], app.buttons["home.geo"]])
        let geoStart = geoOpened ? primaryStartButton(timeout: 8) : nil
        capture("07-geo-setup", when: geoStart != nil)

        if let geoStart, tap(geoStart) {
            let clueButton = buttonContaining("pista")
            let caseReady = clueButton.waitForExistence(timeout: 8)
            if caseReady { pause(1) }
            capture("08-geo-case", when: caseReady)

            if caseReady, tap(clueButton) {
                pause(1.5)
                capture("09-geo-clues", when: true)
            }
        }
        dismissModal()

        // 10: pergunta do modo clássico, depois de abrir o modo livre.
        var classicReady = false
        if tap(app.buttons["tab.categories"]) {
            classicReady = tap(app.buttons["category.all"])
                && app.buttons["Sim"].waitForExistence(timeout: 8)
        }
        capture("10-classic-question", when: classicReady)

        // 11: perfil e ajustes.
        let profileOpened = tap(app.buttons["tab.profile"])
        if profileOpened {
            _ = app.staticTexts["Perfil e ajustes"].waitForExistence(timeout: 5)
        }
        capture("11-perfil", when: profileOpened)
    }

    // MARK: Passos auxiliares

    /// Rótulos do botão que começa a partida, em ordem de preferência.
    private let primaryStartLabels = ["Começar partida", "Começar", "Iniciar", "Jogar", "caso"]

    /// Botão cujo rótulo contém o texto (sem diferenciar maiúsculas nem acentos).
    private func buttonContaining(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[cd] %@", text)).firstMatch
    }

    /// Espera até algum botão de início aparecer e devolve o primeiro encontrado.
    private func primaryStartButton(timeout: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            for label in primaryStartLabels {
                let button = buttonContaining(label)
                if button.exists { return button }
            }
            pause(0.5)
        } while Date() < deadline
        return nil
    }

    /// Toca no primeiro candidato que aparecer. Devolve false se nenhum apareceu.
    @discardableResult
    private func tapFirst(_ candidates: [XCUIElement]) -> Bool {
        for candidate in candidates {
            if tap(candidate, timeout: 3) { return true }
        }
        return false
    }

    /// Espera o elemento, rola até ele se estiver fora da tela e toca. Devolve false se não der.
    @discardableResult
    private func tap(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        guard element.waitForExistence(timeout: timeout), scrollUntilVisible(element) else { return false }
        element.tap()
        return true
    }

    private func isVisible(_ element: XCUIElement) -> Bool {
        element.exists && element.isHittable
    }

    /// Rola para baixo e depois para cima até o elemento ficar tocável.
    private func scrollUntilVisible(_ element: XCUIElement) -> Bool {
        if isVisible(element) { return true }
        for towardsEnd in [true, false] {
            for _ in 0..<6 {
                if isVisible(element) { return true }
                let scroller = app.scrollViews.firstMatch
                let target: XCUIElement = scroller.exists ? scroller : app
                if towardsEnd {
                    target.swipeUp()
                } else {
                    target.swipeDown()
                }
            }
        }
        return isVisible(element)
    }

    /// Fecha o espião ou o descubra o lugar pelo botão "Sair" da barra superior.
    private func dismissModal() {
        if tap(app.buttons["Sair"].firstMatch, timeout: 3) {
            _ = app.buttons["tab.categories"].waitForExistence(timeout: 5)
        }
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    /// Anexa a captura ao xcresult e, se houver diretório, grava o PNG. Sem `ready`, pula a captura.
    private func capture(_ name: String, when ready: Bool) {
        guard ready else {
            log("pulando \(name): a tela esperada não apareceu")
            return
        }
        let screenshot = app.screenshot()

        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        guard let directory = screenshotDirectory else { return }
        let url = directory.appendingPathComponent("\(name).png")
        do {
            try screenshot.pngRepresentation.write(to: url, options: .atomic)
            log("capturado \(name).png")
        } catch {
            log("falha ao gravar \(name).png: \(error.localizedDescription)")
        }
    }

    private func log(_ message: String) {
        print("[NewModesScreenshots] \(message)")
    }
}
