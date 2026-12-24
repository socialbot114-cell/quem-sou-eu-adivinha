import XCTest

/// Acessibilidade com o texto no tamanho máximo (UICTContentSizeCategoryAccessibilityXXXL): Início, uma rodada de
/// Qual bandeira?, a Forca (tela inicial e partida), Ajustes e Progresso. Cada teste abre a tela pelo caminho do usuário,
/// captura a tela e confere os botões principais: existem e ficam tocáveis, rolando para cima e para baixo se preciso.
///
/// Tolerante, como ProgressSettingsUITests: um passo que não acontece escreve `[AccessibilityUITests] ...` no log, anexa
/// `debug-<passo>` com a tela daquele momento e encerra o teste sem falhar. A conferência não usa XCTFail: o resultado
/// de cada botão vai para o log e para um anexo de texto `acessibilidade-<tela>-controles`.
///
/// Identificadores usados: `home-settings`, `home-progress`, `home.play`, `home-card-flags`, `home-card-hangman`, `tab.home`,
/// `flags-option-N`, `hangman-start`, `hangman-leave`, `hangman-key-<letra>`, `hangman-hint`, `settings-ai`,
/// `settings-haptics`, `settings-reminder`, `settings-close`, `progress-close`, `progress-tabs`, e as abas pelo rótulo.
final class AccessibilityUITests: XCTestCase {
    private let app = XCUIApplication()
    private var screenshotDirectory: URL?
    /// Nomes já anexados neste teste (inclui `debug-…`), para não repetir a mesma captura.
    private var captured = Set<String>()
    private let esperaLonga: TimeInterval = 20
    private let argumentosDeTamanho = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        "-onboarding.done.v1", "YES",
    ]

    /// Um botão a conferir: o nome aparece no log e no anexo; o elemento é buscado de novo a cada uso.
    private struct Controle {
        let nome: String
        let elemento: () -> XCUIElement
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

    /// Início: a tela que o usuário vê ao abrir o app, com os atalhos principais.
    func testInicioComTextoMaximo() {
        abrirComTextoMaximo()
        let pronta = anyElement(id: "home-settings").waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-01-inicio", when: pronta, reason: "Início não apareceu em 20 s", settle: 1)
        guard pronta else { return }

        conferir("inicio", [
            Controle(nome: "Ajustes") { self.anyElement(id: "home-settings") },
            Controle(nome: "Progresso") { self.anyElement(id: "home-progress") },
            Controle(nome: "Jogar") { self.anyElement(id: "home.play") },
            Controle(nome: "Qual bandeira?") { self.anyElement(id: "home-card-flags") },
            Controle(nome: "Forca") { self.anyElement(id: "home-card-hangman") },
            Controle(nome: "Aba Início") { self.anyElement(id: "tab.home") },
        ])
    }

    /// Qual bandeira?: uma rodada aberta pelo cartão da Início, com as quatro opções e o botão Sair.
    func testQualBandeiraComTextoMaximo() {
        abrirComTextoMaximo()
        guard tapTab(), tapAfterSwipingUp(anyElement(id: "home-card-flags"), "cartão Qual bandeira?") else {
            skip("acessibilidade-02-bandeira", reason: "não abriu Qual bandeira? pela Início")
            return
        }
        let pronta = anyElement(id: "flags-option-0").waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-02-bandeira", when: pronta, reason: "rodada de bandeira não apareceu em 20 s", settle: 1)
        guard pronta else { return }

        var controles = (0..<4).map { indice in
            Controle(nome: "Opção \(indice + 1)") { self.anyElement(id: "flags-option-\(indice)") }
        }
        controles.append(Controle(nome: "Sair") { self.button("Sair", exact: true) })
        conferir("bandeira", controles)
    }

    /// Forca: a tela inicial com "Começar partida" e, depois de começar, o teclado e o botão Sair.
    func testForcaComTextoMaximo() {
        abrirComTextoMaximo()
        guard tapTab(), tapAfterSwipingUp(anyElement(id: "home-card-hangman"), "cartão Forca") else {
            skip("acessibilidade-03-forca-inicio", reason: "não abriu a Forca pela Início")
            return
        }
        let comeco = anyElement(id: "hangman-start")
        let inicial = comeco.waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-03-forca-inicio", when: inicial, reason: "tela inicial da Forca não apareceu em 20 s", settle: 1)
        guard inicial else { return }
        conferir("forca-inicio", [
            Controle(nome: "Começar partida") { self.anyElement(id: "hangman-start") },
        ])

        guard tapWhenHittable(comeco, "Começar partida") else { return }
        let tecla = primeiraTeclaDaForca()
        let rodada = tecla.waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-04-forca-partida", when: rodada, reason: "teclado da Forca não apareceu depois de começar", settle: 1)
        guard rodada else { return }
        conferir("forca-partida", [
            Controle(nome: "Sair") { self.anyElement(id: "hangman-leave") },
            Controle(nome: "Dica") { self.anyElement(id: "hangman-hint") },
            Controle(nome: "Primeira letra") { self.primeiraTeclaDaForca() },
        ])
    }

    /// Ajustes: abre pelo botão da Início e confere o interruptor de IA, as vibrações, o lembrete e o Fechar.
    func testAjustesComTextoMaximo() {
        abrirComTextoMaximo()
        guard tapTab(), tapWhenHittable(anyElement(id: "home-settings"), "home-settings") else {
            skip("acessibilidade-05-ajustes", reason: "não abriu Ajustes pela Início")
            return
        }
        let pronta = anyElement(id: "settings-ai").waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-05-ajustes", when: pronta, reason: "Ajustes sem 'settings-ai' em 20 s", settle: 1)
        guard pronta else { return }

        conferir("ajustes", [
            Controle(nome: "Usar IA no aparelho") { self.anyElement(id: "settings-ai") },
            Controle(nome: "Vibração") { self.anyElement(id: "settings-haptics") },
            Controle(nome: "Lembrete") { self.anyElement(id: "settings-reminder") },
            Controle(nome: "Fechar") { self.anyElement(id: "settings-close") },
        ])
    }

    /// Progresso: abre pelo cartão da Início e confere o Fechar e as cinco abas do controle segmentado.
    func testProgressoComTextoMaximo() {
        abrirComTextoMaximo()
        guard tapTab(), tapAfterSwipingUp(anyElement(id: "home-progress"), "home-progress") else {
            skip("acessibilidade-06-progresso", reason: "não abriu o Progresso pela Início")
            return
        }
        let pronta = anyElement(id: "progress-close").waitForExistence(timeout: esperaLonga)
        capture("acessibilidade-06-progresso", when: pronta, reason: "Progresso sem 'progress-close' em 20 s", settle: 1)
        guard pronta else { return }

        var controles = [
            Controle(nome: "Fechar") { self.anyElement(id: "progress-close") },
            Controle(nome: "Abas") { self.anyElement(id: "progress-tabs") },
        ]
        controles += progressTabs.map { aba in
            Controle(nome: "Aba \(aba.titulo)") { self.segmentButton(aba.titulo) }
        }
        conferir("progresso", controles)
    }

    // MARK: Dados de tela

    /// Abas do Progresso, na ordem da tela, com o título como aparece.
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

    /// Primeira tecla do teclado da Forca. O identificador é `hangman-key-<letra>`; a caixa da letra não é garantida aqui.
    private func primeiraTeclaDaForca() -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "hangman-key-"))
            .firstMatch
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

    // MARK: Toques e conferências

    /// Abre o app com o texto no tamanho máximo e o onboarding já concluído.
    private func abrirComTextoMaximo() {
        app.launchArguments = argumentosDeTamanho
        app.launch()
        let pular = onboardingSkipButton()
        if pular.waitForExistence(timeout: 2) {
            _ = tapWhenHittable(pular, "pular onboarding (inesperado)")
        }
    }

    /// Espera o elemento, rola na direção certa até ele ficar tocável e toca. Devolve false se não der.
    @discardableResult
    private func tapWhenHittable(_ element: XCUIElement, _ name: String, timeout: TimeInterval = 20) -> Bool {
        guard element.waitForExistence(timeout: timeout) else {
            log("toque em \(name): o elemento não existe em \(Int(timeout)) s")
            return false
        }
        guard rolarAteTocavel(element) else {
            log("toque em \(name): não ficou tocável")
            return false
        }
        element.tap()
        log("toquei \(name)")
        return true
    }

    /// Início: rola para cima, no máximo 5 vezes, até o elemento ficar tocável acima da barra de abas. Depois toca.
    @discardableResult
    private func tapAfterSwipingUp(_ element: XCUIElement, _ name: String) -> Bool {
        guard element.waitForExistence(timeout: esperaLonga) else {
            log("toque em \(name): o elemento não existe em \(Int(esperaLonga)) s")
            return false
        }
        var rolagens = 0
        while !ficaTocavel(element) && rolagens < 5 {
            app.swipeUp()
            rolagens += 1
        }
        guard ficaTocavel(element) else {
            log("toque em \(name): não ficou tocável depois de \(rolagens) rolagens para cima")
            return false
        }
        element.tap()
        log("toquei \(name) (rolagens para cima: \(rolagens))")
        return true
    }

    /// Para cada controle: existe em até 5 s e fica tocável, rolando se preciso. Registra no log e num anexo de texto.
    /// Não falha o teste: o resultado é para leitura humana, como as capturas.
    private func conferir(_ tela: String, _ controles: [Controle]) {
        var linhas: [String] = []
        for controle in controles {
            let elemento = controle.elemento()
            let existe = elemento.waitForExistence(timeout: 5)
            let estado: String
            if !existe {
                estado = "NÃO EXISTE"
            } else if rolarAteTocavel(elemento) {
                estado = "ok"
            } else {
                estado = "existe, mas não tocável"
            }
            linhas.append("\(controle.nome): \(estado)")
            log("\(tela) | \(controle.nome): \(estado)")
        }
        let anexo = XCTAttachment(data: Data(linhas.joined(separator: "\n").utf8), uniformTypeIdentifier: "public.plain-text")
        anexo.name = "acessibilidade-\(tela)-controles"
        anexo.lifetime = .keepAlways
        add(anexo)
    }

    /// Rola, alternando para cima e para baixo, no máximo 6 vezes, até o elemento ficar tocável. Devolve se conseguiu.
    /// Não confere a barra de abas: em telas cobertas ela continua na hierarquia e daria falso negativo.
    private func rolarAteTocavel(_ element: XCUIElement) -> Bool {
        var tentativa = 0
        while !(element.exists && element.isHittable) && tentativa < 6 {
            if tentativa % 2 == 0 {
                app.swipeUp()
            } else {
                app.swipeDown()
            }
            tentativa += 1
        }
        return element.exists && element.isHittable
    }

    /// Tocável e com o centro acima do topo da barra de abas: embaixo da barra o toque cairia numa aba.
    /// Usado só na Início, onde a barra de abas fica sempre visível.
    private func ficaTocavel(_ element: XCUIElement) -> Bool {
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
        print("[AccessibilityUITests] \(message)")
    }
}
