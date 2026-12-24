import XCTest

/// Roteiros de onboarding, Ajustes e Progresso (2.3.0), com uma rodada de Qual bandeira? no meio.
///
/// Como os roteiros de NewModesScreenshots, não usam asserções: cada espera dura até 20 s, e um passo que não
/// acontece escreve `[ProgressSettingsUITests] ...` no log e anexa `debug-<passo>` com a tela naquele momento.
/// O roteiro segue até o fim. Cada captura vira um XCTAttachment e, com SCREENSHOT_DIR, também um PNG.
///
/// Identificadores usados: `onboarding-skip`, `onboarding-next` (com rótulo de reserva), `home-settings`,
/// `home-progress`, `home-card-flags`, `flags-option-N`, `flags-next`, e o controle segmentado do Progresso
/// pelos rótulos das cinco abas.
final class ProgressSettingsUITests: XCTestCase {
    private let app = XCUIApplication()
    private var screenshotDirectory: URL?
    /// Nomes já anexados neste teste (inclui `debug-…`), para não repetir a mesma captura.
    private var captured = Set<String>()
    private let esperaLonga: TimeInterval = 20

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

    /// Primeira abertura (`onboarding.done.v1` = NO): o onboarding aparece, avança uma tela e pode ser pulado.
    func testOnboardingAppearsOnFirstLaunchAndCanBeSkipped() {
        app.launchArguments = ["-onboarding.done.v1", "NO"]
        app.launch()

        let shown = onboardingSkipButton().waitForExistence(timeout: esperaLonga)
        capture("onboarding-01-primeira-tela", when: shown, reason: "onboarding não apareceu na primeira abertura", settle: 1)
        guard shown else { return }

        let next = onboardingNextButton()
        if next.waitForExistence(timeout: 5), tapWhenHittable(next, "onboarding: próxima tela") {
            pause(1)
            capture("onboarding-02-segunda-tela", settle: 0.8)
        }

        let skipAgain = onboardingSkipButton()
        let skipped = skipAgain.exists && tapWhenHittable(skipAgain, "onboarding: pular")
        let home = anyElement(id: "home-settings")
        let reachedHome = skipped && home.waitForExistence(timeout: esperaLonga)
        capture("onboarding-03-pulado-inicio", when: reachedHome, reason: "pular o onboarding não levou à Início", settle: 1)
    }

    /// Ajustes: abre pelo botão da Início e alterna "Usar IA no aparelho". No fim devolve o valor original.
    func testSettingsOpensAndTogglesAI() {
        launchWithOnboardingDone()

        let opened = tapTab() && tapWhenHittable(anyElement(id: "home-settings"), "home-settings")
        let toggle = aiToggle()
        let ready = opened && toggle.waitForExistence(timeout: esperaLonga)
        capture("ajustes-01-tela", when: ready, reason: "Ajustes sem 'Usar IA no aparelho'", settle: 1)
        guard ready else { return }

        let antes = switchValue(toggle)
        guard tapWhenHittable(toggle, "Usar IA no aparelho") else { return }
        pause(1)
        let depois = switchValue(aiToggle())
        log("IA no aparelho: \(antes) -> \(depois)")
        capture("ajustes-02-ia-alternada", when: depois != antes, reason: "a IA não mudou de estado depois do toque", settle: 0.5)

        if depois != antes {
            // Devolve o valor original: o teste não deixa o aparelho com a IA trocada.
            _ = tapWhenHittable(aiToggle(), "restaurar IA")
            pause(0.8)
        }
    }

    /// Progresso: abre pelo botão da Início e percorre as cinco abas do controle segmentado, com captura de cada uma.
    func testProgressWalksFiveTabsWithCaptures() {
        launchWithOnboardingDone()

        let opened = tapTab() && tapAfterSwipingUp(anyElement(id: "home-progress"), "home-progress")
        let primeira = segmentButton(progressTabs[0].titulo)
        let ready = opened && primeira.waitForExistence(timeout: esperaLonga)
        if !ready {
            skip("progresso-01-estatisticas", reason: "Progresso não abriu ou sem o controle de abas em 20 s")
            return
        }

        for (indice, aba) in progressTabs.enumerated() {
            let botao = segmentButton(aba.titulo)
            let tocou = botao.waitForExistence(timeout: esperaLonga) && tapWhenHittable(botao, "aba \(aba.titulo)")
            pause(0.8)
            let nome = "progresso-0\(indice + 1)-\(aba.arquivo)"
            capture(nome, when: tocou, reason: "aba \(aba.titulo) não apareceu ou não tocou", settle: 0.6)
        }
    }

    /// Uma rodada de Qual bandeira? e depois o Progresso. O jogo só grava a partida ao fim das 10 rodadas
    /// (FlagsGameView.nextRound, na última rodada), então uma rodada só pode não aparecer no Progresso:
    /// o roteiro registra isso no log e num `debug-…`, sem falhar.
    func testFlagsRoundThenProgressResult() {
        launchWithOnboardingDone()

        // O cartão fica na aba Início, na seção "Modos de jogo", abaixo da dobra: rola antes de tocar.
        guard tapTab(), tapAfterSwipingUp(anyElement(id: "home-card-flags"), "cartão Qual bandeira?") else {
            skip("progresso-bandeira-01-rodada", reason: "não abriu Qual bandeira? pela Início")
            return
        }
        let firstOption = anyElement(id: "flags-option-0")
        let roundReady = firstOption.waitForExistence(timeout: esperaLonga)
        capture("progresso-bandeira-01-rodada", when: roundReady, reason: "rodada de bandeira não apareceu em 20 s", settle: 1)
        guard roundReady else { return }

        // Erro não encerra a rodada: a opção errada fica desabilitada e o roteiro tenta a próxima.
        for indice in 0..<4 where !anyElement(id: "flags-next").exists {
            let option = anyElement(id: "flags-option-\(indice)")
            if option.exists, option.isEnabled {
                _ = tapWhenHittable(option, "bandeira, opção \(indice)", timeout: 5)
                pause(1)
            }
        }
        let next = anyElement(id: "flags-next")
        let answered = next.waitForExistence(timeout: esperaLonga)
        capture("progresso-bandeira-02-resposta", when: answered, reason: "a rodada não terminou (sem 'flags-next')", settle: 1.5)
        guard answered else { return }

        // Sai da partida pelo botão "Sair" da barra e volta à Início para abrir o Progresso.
        _ = tapWhenHittable(button("Sair", exact: true), "Sair da partida", timeout: 5)
        pause(1)
        let opened = tapTab() && tapAfterSwipingUp(anyElement(id: "home-progress"), "home-progress depois da rodada")
        let tabsReady = opened && segmentButton(progressTabs[0].titulo).waitForExistence(timeout: esperaLonga)
        capture("progresso-bandeira-03-depois-da-rodada", when: tabsReady, reason: "Progresso não abriu depois da rodada", settle: 1)
        guard tabsReady else { return }

        let registered = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[cd] %@", "Bandeira")).firstMatch.exists
        if registered {
            log("Progresso lista a rodada de bandeiras")
        } else {
            skip("progresso-bandeira-sem-registro", reason: "Progresso não lista Qual bandeira? depois de 1 rodada (grava só ao fim da partida)")
        }
    }

    // MARK: Dados de tela

    /// Abas do Progresso, na ordem da tela: título como aparece e nome do arquivo de captura.
    private let progressTabs: [(titulo: String, arquivo: String)] = [
        ("Estatísticas", "estatisticas"),
        ("Conquistas", "conquistas"),
        ("Mapa", "mapa"),
        ("Missões", "missoes"),
        ("Revisão", "revisao"),
    ]

    private func onboardingSkipButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", "onboarding-skip", "Pular")).firstMatch
    }

    /// Botão de avançar do onboarding: pelo identificador, ou pelo rótulo da primeira tela.
    private func onboardingNextButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", "onboarding-next", "Conhecer a missão")).firstMatch
    }

    /// Interruptor "Usar IA no aparelho" da tela de Ajustes.
    private func aiToggle() -> XCUIElement {
        app.switches.matching(NSPredicate(format: "label CONTAINS[cd] %@", "IA no aparelho")).firstMatch
    }

    /// Valor do interruptor: "1" ligado, "0" desligado. Vazio se o elemento não existir.
    private func switchValue(_ element: XCUIElement) -> String {
        (element.value as? String) ?? ""
    }

    /// Aba do controle segmentado do Progresso pelo título (sem diferenciar acento nem caixa). Cai para um botão solto.
    private func segmentButton(_ title: String) -> XCUIElement {
        let inControl = app.segmentedControls.buttons.matching(NSPredicate(format: "label CONTAINS[cd] %@", title)).firstMatch
        return inControl.exists ? inControl : button(title)
    }

    /// Botão cujo rótulo contém o texto (ou é igual, com `exact`). Sem diferenciar maiúsculas nem acentos.
    private func button(_ text: String, exact: Bool = false) -> XCUIElement {
        let predicate = exact
            ? NSPredicate(format: "label == %@", text)
            : NSPredicate(format: "label CONTAINS[cd] %@", text)
        return app.buttons.matching(predicate).firstMatch
    }

    /// Qualquer elemento com este identificador, do tipo que for.
    private func anyElement(id identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Botão Início da barra de abas.
    private func tapTab() -> Bool {
        let home = anyElement(id: "tab.home")
        guard home.waitForExistence(timeout: 5) else {
            log("aba tab.home não apareceu")
            return false
        }
        home.tap()
        return true
    }

    // MARK: Toques

    private func launchWithOnboardingDone() {
        app.launchArguments = ["-onboarding.done.v1", "YES"]
        app.launch()
        let skipButton = onboardingSkipButton()
        if skipButton.waitForExistence(timeout: 2) {
            _ = tapWhenHittable(skipButton, "pular onboarding (inesperado)")
        }
    }

    /// Espera o elemento, rola na direção certa até ele ficar tocável e toca. Devolve false se não der.
    @discardableResult
    private func tapWhenHittable(_ element: XCUIElement, _ name: String, timeout: TimeInterval = 20) -> Bool {
        guard element.waitForExistence(timeout: timeout) else {
            log("toque em \(name): o elemento não existe em \(Int(timeout)) s")
            return false
        }
        var tentativa = 0
        while !element.isHittable && tentativa < 8 {
            // Alterna para cima e para baixo: o cartão pode estar abaixo ou acima da área visível.
            if tentativa % 2 == 0 {
                app.swipeUp()
            } else {
                app.swipeDown()
            }
            tentativa += 1
        }
        guard element.isHittable else {
            log("toque em \(name): não ficou tocável")
            return false
        }
        element.tap()
        log("toquei \(name)")
        return true
    }

    /// Início: rola para cima, no máximo 5 vezes, até o elemento ficar tocável. Depois toca. Devolve false se não der.
    /// Os itens da Início ficam abaixo da dobra; rolar para baixo desfaria a rolagem.
    @discardableResult
    private func tapAfterSwipingUp(_ element: XCUIElement, _ name: String) -> Bool {
        guard element.waitForExistence(timeout: esperaLonga) else {
            log("toque em \(name): o elemento não existe em \(Int(esperaLonga)) s")
            return false
        }
        var rolagens = 0
        while !isTappableAboveTabBar(element) && rolagens < 5 {
            app.swipeUp()
            rolagens += 1
        }
        guard isTappableAboveTabBar(element) else {
            log("toque em \(name): não ficou tocável depois de \(rolagens) rolagens para cima")
            return false
        }
        element.tap()
        log("toquei \(name) (rolagens para cima: \(rolagens))")
        return true
    }

    /// Tocável e com o centro acima do topo da barra de abas: o toque vai para o centro, e embaixo da barra cairia numa aba.
    private func isTappableAboveTabBar(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let tabBar = anyElement(id: "tab.home")
        return !tabBar.exists || element.frame.midY < tabBar.frame.minY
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
        print("[ProgressSettingsUITests] \(message)")
    }
}
