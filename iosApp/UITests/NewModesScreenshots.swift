import XCTest

/// Capturas automáticas dos modos novos (espião, Onde Estou?, Qual bandeira? e Forca Brasileira) e das telas em volta deles.
///
/// Cada captura vira um XCTAttachment (o CI exporta esses anexos com o manifest.json) e, quando o processo
/// de teste recebe SCREENSHOT_DIR, também um PNG nesse diretório.
/// O roteiro não usa asserções: um passo que não acontece escreve uma linha `[NewModesScreenshots]` no log
/// e anexa `debug-<passo>` com a tela naquele momento; o roteiro segue.
/// Os cartões de modo têm `accessibilityElement(children: .ignore)` sem traço de botão, então são procurados
/// com `descendants(matching: .any)`. Antes de tocar, cada elemento é rolado para a faixa acima da barra de
/// abas, e o toque vai para o centro dele.
final class NewModesScreenshots: XCTestCase {
    private let app = XCUIApplication()
    private var screenshotDirectory: URL?
    /// Nomes já anexados neste teste (inclui `debug-…`), para não repetir a mesma captura.
    private var captured = Set<String>()

    /// Onde o elemento precisa estar na tela para ser tocado.
    private enum Area {
        /// Barra de abas: não rola, toca direto.
        case tabBar
        /// Lista de uma aba: a barra de abas cobre a parte de baixo da tela.
        case rootList
        /// Tela cheia (espião, Onde Estou?, partida clássica): sem barra de abas por baixo.
        case modal
        /// Tela cheia com barra fixa de ação por baixo (Qual bandeira?): o toque tem que ficar acima do topo dessa barra.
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

    /// 01 início, 02 aba Jogar, 10 pergunta do modo livre (clássico), 11 perfil.
    func testCaptureHomeCategoriesClassicAndProfile() {
        launchApp()

        let homeTapped = tapTab("tab.home")
        let modesHeader = staticText("Modos de jogo")
        let homeReady = homeTapped && modesHeader.waitForExistence(timeout: 10) && reveal(modesHeader, in: .rootList)
        capture("01-home", when: homeReady, reason: "cabeçalho 'Modos de jogo' não apareceu", settle: 1)

        let categoriesReady = tapTab("tab.categories") && anyElement(id: "category.all").waitForExistence(timeout: 8)
        capture("02-jogar", when: categoriesReady, reason: "aba Jogar sem o cartão 'Modo livre'", settle: 1)

        var classicOpened = false
        if categoriesReady, tap(anyElement(id: "category.all"), in: .rootList, "Modo livre") {
            classicOpened = button("Sim", exact: true).waitForExistence(timeout: 10)
        }
        capture("10-classic-question", when: classicOpened, reason: "pergunta 'Sim' do modo clássico não apareceu", settle: 1)
        if classicOpened {
            tap(button("Sair e salvar partida", exact: true), in: .modal, "fechar partida clássica")
            pause(1)
        }

        let profileTapped = tapTab("tab.profile")
        if profileTapped {
            _ = staticText("Perfil e ajustes").waitForExistence(timeout: 5)
        }
        capture("11-perfil", when: profileTapped, reason: "aba Perfil não tocou", settle: 0.8)
    }

    /// 03 setup, 04 carta virada, 05 pistas com bot digitando, 06 pistas depois da sua pista,
    /// 06a sua defesa (se você for apontado), 06b interrogatório (se chegar), 06c votação, 06d resultado.
    func testCaptureSpyMode() {
        launchApp()

        let opened = openMode("spy")
        let distribute = button("Distribuir cartas")
        let setupReady = opened && distribute.waitForExistence(timeout: 10)
        capture("03-spy-setup", when: setupReady, reason: "botão 'Distribuir cartas' não apareceu", settle: 1)
        guard setupReady, tap(distribute, in: .modal, "Distribuir cartas") else { return }
        pause(1.2)

        let card = button("Carta virada")
        var cardRevealed = false
        if card.waitForExistence(timeout: 6), tap(card, in: .modal, "carta virada") {
            pause(1.2)
            cardRevealed = !card.exists
        }
        capture("04-spy-card", when: cardRevealed, reason: "a carta não mudou depois do toque", settle: 0.3)

        guard tap(button("Começar as pistas"), in: .modal, "Começar as pistas") else { return }
        pause(1.5)
        playSpyRounds()

        if !captured.contains("05-spy-clues") {
            skip("05-spy-clues", reason: "digitação de bot não apareceu depois das pistas")
        }
        if !captured.contains("06d-spy-result") {
            skip("06d-spy-result", reason: "resultado não apareceu no prazo")
        }
        let optional = ["06-spy-clues-later", "06b-spy-interrogation", "06c-spy-vote"]
        for name in optional where !captured.contains(name) {
            log("sem captura nesta execução: \(name)")
        }
    }

    /// Passa o celular: 01 lobby, 02 primeira entrega, 03-N carta virada de cada jogador, 04 discussão,
    /// 05 votação, 06 último palpite (só se o impostor for pego), 07 resultado.
    /// A face da carta não é fotografada: `press(forDuration:)` só volta quando o dedo solta, e a carta esconde ao soltar.
    func testCapturePassPlayMode() {
        launchApp()

        let opened = openMode("spy")
        let passSegment = segment("Passa o celular")
        let setupReady = opened && passSegment.waitForExistence(timeout: 10)
        guard setupReady, tap(passSegment, in: .modal, "modo Passa o celular") else {
            skip("passplay-01-lobby", reason: "segmento 'Passa o celular' não apareceu ou não tocou")
            return
        }

        let startButton = button("Começar partida", exact: true)
        let lobbyReady = startButton.waitForExistence(timeout: 10)
        capture("passplay-01-lobby", when: lobbyReady, reason: "lobby sem 'Começar partida'", settle: 1)
        guard lobbyReady, tap(startButton, in: .modal, "Começar partida") else { return }

        // Uma volta por jogador: entrega (só a primeira é fotografada), carta virada, segurar e esconder.
        // Para quando a discussão aparece; o limite de 8 é o máximo de jogadores do modo.
        var players = 0
        while players < 8 && !staticText("Hora de conversar").exists {
            let ready = button("Estou pronto", exact: true)
            guard ready.waitForExistence(timeout: players == 0 ? 10 : 8) else { break }
            players += 1
            if players == 1 {
                capture("passplay-02-handoff", settle: 1)
            }
            guard tap(ready, in: .modal, "Estou pronto \(players)") else { return }

            let card = anyElement(labelContaining: "Carta virada")
            let cardReady = card.waitForExistence(timeout: 6)
            capture(
                "passplay-03-card-\(players)",
                when: cardReady,
                reason: "carta virada não apareceu (jogador \(players))",
                settle: 0.6
            )
            guard cardReady else { return }
            // Segurar por mais de 0,5 s abre a carta; ao soltar ela volta a ficar escondida.
            card.press(forDuration: 0.8)
            guard tap(button("Ocultar e continuar", exact: true), in: .modal, "Ocultar e continuar \(players)") else {
                return
            }
        }

        let discussion = staticText("Hora de conversar")
        let discussionReady = discussion.waitForExistence(timeout: 10)
        capture("passplay-04-discussion", when: discussionReady, reason: "discussão não apareceu depois do último jogador", settle: 1)
        guard discussionReady else { return }

        // "Ir para votação" abre uma confirmação com "Ir para a votação". O botão do diálogo fica no rodapé,
        // fora da faixa que `reveal` aceita, então é tocado direto.
        guard tap(button("Ir para votação", exact: true), in: .modal, "Ir para votação"),
              tapDirectly(button("Ir para a votação", exact: true), "confirmar Ir para a votação") else { return }

        let voteHeader = staticText("Quem é o impostor?")
        let voteReady = voteHeader.waitForExistence(timeout: 8)
        capture("passplay-05-vote", when: voteReady, reason: "votação não apareceu", settle: 1)
        guard voteReady else { return }

        // Vota no "Jogador 1" (o lobby começa sempre com os nomes padrão) e confirma.
        guard tap(button("Jogador 1", exact: true), in: .modal, "voto em Jogador 1"),
              tap(button("Confirmar voto", exact: true), in: .modal, "Confirmar voto") else { return }

        // Depois do voto: se o impostor for pego, vem o palpite do local; senão, o resultado direto.
        let guessHeader = staticText("Última chance")
        let resultHeader = staticText("Resultado da rodada")
        if waitForAny([guessHeader, resultHeader], timeout: 12) == 0 {
            capture("passplay-06-guess", settle: 1)
            let confirmGuess = button("Confirmar palpite", exact: true)
            guard pickFirstChoice(below: staticText("Escolha o local"), above: confirmGuess, name: "local do palpite"),
                  tap(confirmGuess, in: .modal, "Confirmar palpite") else { return }
        }

        let resultReady = resultHeader.waitForExistence(timeout: 12)
        capture("passplay-07-result", when: resultReady, reason: "resultado não apareceu depois do voto", settle: 1.5)
    }

    /// 07 setup (lista de casos), 08 caso aberto, 09 depois de revelar uma pista, 09b depois de uma pergunta.
    func testCaptureGeoMode() {
        launchApp()

        let opened = openMode("geo")
        let openCase = button("Abrir caso")
        let setupReady = opened && openCase.waitForExistence(timeout: 10)
        capture("07-geo-setup", when: setupReady, reason: "botão 'Abrir caso' não apareceu", settle: 1)
        guard setupReady, tap(openCase, in: .modal, "Abrir caso") else { return }

        let clueButton = button("Mostrar próxima pista")
        let caseReady = clueButton.waitForExistence(timeout: 10)
        capture("08-geo-case", when: caseReady, reason: "caso não abriu (sem 'Mostrar próxima pista')", settle: 1)
        guard caseReady else { return }

        let clueShown = tap(clueButton, in: .modal, "Mostrar próxima pista")
            && staticText("Pistas 2 de").waitForExistence(timeout: 5)
        capture("09-geo-clues", when: clueShown, reason: "a pista 2 não apareceu", settle: 1.5)

        var asked = false
        if tap(segment("Perguntas"), in: .modal, "etapa Perguntas") {
            let question = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "?")).firstMatch
            if question.waitForExistence(timeout: 5) {
                asked = tap(question, in: .modal, "pergunta do caso")
            }
        }
        capture("09b-geo-question", when: asked, reason: "nenhuma pergunta disponível na etapa Perguntas", settle: 2)
    }

    // MARK: Qual bandeira? e Forca Brasileira

    /// 02 rodada 1 (pergunta), 03 dica, 04 resposta 1, 05 rodada 2, 06 resposta 2. Não há menu: o cartão abre a primeira rodada.
    /// Partida de 2 rodadas: o roteiro não joga as 10 e para na resposta da segunda.
    /// Cada espera dura até 20 s; sem a tela, anexa `debug-…` e segue.
    /// O nome `flags-02-rodada-1` é o que `store-kit/RELEASE_2.2.0.md` usa como captura da loja.
    func testCaptureFlagsMode() {
        launchApp()
        guard openHomeCard("home-card-flags") else { return }

        guard playFlagsRound(question: "flags-02-rodada-1", hint: "flags-03-dica", answer: "flags-04-resposta-1"),
              advanceFlags()
        else { return }
        _ = playFlagsRound(question: "flags-05-rodada-2", hint: nil, answer: "flags-06-resposta-2")
    }

    /// 01 menu, 02 palavra no início, 03 letra A, 04 letra E, 05 dica escrita, 06 letra O. Partida solo.
    /// Cada passo que não acontece vira `debug-…` e o roteiro segue.
    func testCaptureHangmanMode() {
        launchApp()
        guard openHomeCard("home-card-hangman") else { return }

        let start = button("Começar partida", exact: true)
        let menuReady = start.waitForExistence(timeout: 10)
        capture("hangman-01-menu", when: menuReady, reason: "menu sem 'Começar partida'", settle: 1)
        guard menuReady, tap(start, in: .modal, "Começar partida (forca)") else { return }

        guard waitForElement(anyElement(id: "hangman-key-A"), step: "hangman-teclado") else { return }
        capture("hangman-02-palavra", settle: 1)

        pressHangmanKey("A", shot: "hangman-03-letra-a")
        pressHangmanKey("E", shot: "hangman-04-letra-e")

        let hint = anyElement(id: "hangman-hint")
        let hinted = hint.exists && tap(hint, in: .modal, "dica da forca")
        capture("hangman-05-dica", when: hinted, reason: "botão 'hangman-hint' ausente ou não tocou", settle: 1)

        pressHangmanKey("O", shot: "hangman-06-letra-o")
    }

    /// Abre um cartão de jogo rápido da aba Início, pelo identificador `home-card-<jogo>`.
    private func openHomeCard(_ identifier: String) -> Bool {
        guard tapTab("tab.home") else {
            log("aba tab.home não tocou")
            return false
        }
        let card = anyElement(id: identifier)
        guard waitForElement(card, step: identifier) else { return false }
        return tap(card, in: .rootList, identifier)
    }

    /// Espera o elemento por 20 s. Sem ele, registra o pulo e anexa `debug-<passo>` com a tela atual.
    private func waitForElement(_ element: XCUIElement, step: String) -> Bool {
        if element.waitForExistence(timeout: 20) {
            return true
        }
        skip(step, reason: "elemento não apareceu em 20 s")
        return false
    }

    /// Uma rodada de Qual bandeira?: espera a primeira opção e fotografa a pergunta; usa a dica, se houver;
    /// toca a primeira opção e, se a rodada não acabar (erro não encerra), toca as outras. Devolve true com "flags-next" na tela.
    private func playFlagsRound(question: String, hint: String?, answer: String) -> Bool {
        guard waitForElement(anyElement(id: "flags-option-0"), step: question) else { return false }
        capture(question, settle: 1)

        if let hint = hint {
            let hintButton = anyElement(id: "flags-hint")
            let hinted = hintButton.exists && tap(hintButton, in: .modalAboveBar, "dica da bandeira")
            capture(hint, when: hinted, reason: "botão 'flags-hint' ausente ou não tocou", settle: 1)
        }

        // Erro não encerra a rodada: a opção errada fica desabilitada e o teste tenta a próxima.
        let next = anyElement(id: "flags-next")
        for index in 0..<4 where !next.exists {
            let option = anyElement(id: "flags-option-\(index)")
            if option.exists, option.isEnabled {
                tap(option, in: .modalAboveBar, "bandeira, opção \(index)")
                pause(1)
            }
        }
        let ended = next.waitForExistence(timeout: 8)
        capture(answer, when: ended, reason: "a rodada não terminou (sem 'flags-next')", settle: 1.5)
        return ended
    }

    /// Toca "flags-next" e espera a rodada anterior sair da tela, para a próxima não ser lida por engano.
    private func advanceFlags() -> Bool {
        let next = anyElement(id: "flags-next")
        guard tap(next, in: .modal, "próxima rodada (bandeiras)") else { return false }
        _ = next.waitForNonExistence(timeout: 5)
        return true
    }

    /// Toca a tecla `hangman-key-<letra>` e fotografa o resultado. Tecla ausente ou já usada vira `debug-<shot>`.
    private func pressHangmanKey(_ letter: String, shot: String) {
        let key = anyElement(id: "hangman-key-\(letter)")
        let pressed = key.exists && key.isEnabled && tap(key, in: .modal, "tecla \(letter)")
        capture(shot, when: pressed, reason: "tecla \(letter) ausente ou desabilitada", settle: 1)
    }

    // MARK: Espião

    /// Pistas, interrogatório, defesa, votação e resultado. Responde ao que está na tela, até o resultado ou o prazo.
    /// Se nenhuma tela conhecida aparecer por 20 s, anexa `debug-spy-tela-desconhecida` e para ali.
    private func playSpyRounds() {
        var humanClues = 0
        var lastHumanClue = Date.distantPast
        var voted = false
        var defended = false
        var interrogationTries = 0
        var lastKnownScreen = Date()
        let deadline = Date().addingTimeInterval(300)

        while Date() < deadline {
            if spyScreenIsKnown() {
                lastKnownScreen = Date()
            } else if Date() > lastKnownScreen.addingTimeInterval(20) {
                skip("spy-tela-desconhecida", reason: "nenhuma tela conhecida do impostor por 20 s")
                return
            }

            if button("Jogar de novo", exact: true).exists {
                capture("06d-spy-result", settle: 1.5)
                log("impostor: resultado na tela")
                return
            } else if button("Acusar").exists {
                capture("06c-spy-vote", settle: 1)
                if !voted {
                    voted = tap(button("Acusar"), in: .modal, "Acusar (primeiro botão)")
                }
            } else if staticText("Escolha sua resposta", exact: true).exists {
                // As três respostas ficam desabilitadas enquanto o bot pergunta ou digita. Cada tentativa espera até 15 s;
                // três tentativas sem resposta encerram o roteiro com `debug-spy-interrogatorio`.
                capture("06b-spy-interrogation", settle: 0.8)
                interrogationTries += 1
                if interrogationTries > 3 {
                    skip("spy-interrogatorio", reason: "nenhuma resposta habilitada em 3 tentativas")
                    return
                }
                answerFirstInterrogationReply(timeout: 15)
            } else if button("Pular interrogatório").exists {
                tap(button("Pular interrogatório"), in: .modal, "pular interrogatório")
            } else if button("Seguir para a rodada").exists {
                tap(button("Seguir para a rodada"), in: .modal, "seguir para a próxima rodada")
            } else if staticText("Sua vez: escolha uma pista", exact: true).exists, button("“").exists {
                if humanClues >= 1 {
                    capture("06-spy-clues-later", settle: 1)
                }
                if tap(button("“"), in: .modal, "pista \(humanClues + 1)") {
                    humanClues += 1
                    lastHumanClue = Date()
                    // Depois da pista, os bots reagem ou jogam: a digitação dura ~2 s, então a espera é apertada.
                    if waitForBotTyping(timeout: 12) {
                        capture("05-spy-clues")
                    } else {
                        log("bots não digitaram em 12 s depois da pista \(humanClues)")
                    }
                }
            } else if !defended, spyDefenseField().exists {
                // Vez do humano na defesa: uma frase curta. Se não for possível enviar, anexa o debug e para.
                capture("06a-spy-defense", settle: 0.5)
                guard answerDefense() else {
                    skip("spy-defesa", reason: "não consegui enviar a defesa do humano")
                    return
                }
                defended = true
            } else {
                if !captured.contains("05-spy-clues"), botSpeakingButton().exists || typingCaption().exists {
                    capture("05-spy-clues", settle: 0.3)
                }
                if humanClues >= 1, Date() > lastHumanClue.addingTimeInterval(25) {
                    capture("06-spy-clues-later", settle: 0.5)
                }
            }
            pause(0.7)
        }
        log("impostor: prazo de 300 s sem resultado")
    }

    /// Telas do impostor que o roteiro sabe tratar: pistas, interrogatório, defesa, apuração, votação e resultado.
    /// Usada só para detectar tela desconhecida; as ações ficam em `playSpyRounds`.
    private func spyScreenIsKnown() -> Bool {
        button("Jogar de novo", exact: true).exists
            || button("Acusar").exists
            || staticText("Escolha sua resposta", exact: true).exists
            || button("Pular interrogatório").exists
            || button("Seguir para a rodada").exists
            || staticText("Sua vez: escolha uma pista", exact: true).exists
            || spyDefenseField().exists
            || staticText("Hora da defesa", exact: true).exists
            || staticText("Preparando as defesas").exists
            || staticText("se defendendo").exists
            || staticText("Sua vez de se defender", exact: true).exists
            || staticText("Revelando o voto").exists
            || botSpeakingButton().exists
            || typingCaption().exists
    }

    /// Campo da defesa do humano. O rótulo é o placeholder: "Escreva sua defesa" na vez dele; "Aguarde…" nas outras.
    private func spyDefenseField() -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "label CONTAINS[cd] %@", "defesa")).firstMatch
    }

    /// Digita a defesa do humano no campo da barra de baixo e toca em "Enviar defesa". Devolve false se não der.
    private func answerDefense() -> Bool {
        let field = spyDefenseField()
        guard tapDirectly(field, "campo da defesa") else { return false }
        field.typeText("Eu só disse o que me veio à cabeça.")
        pause(0.4)
        return tapDirectly(button("Enviar defesa", exact: true), "enviar defesa")
    }

    /// Toca a primeira resposta do interrogatório que estiver habilitada. Devolve true se o cartão "Escolha sua resposta"
    /// sair da tela depois do toque; false se nenhuma ficar habilitada no prazo.
    @discardableResult
    private func answerFirstInterrogationReply(timeout: TimeInterval) -> Bool {
        let header = staticText("Escolha sua resposta", exact: true)
        let replyButtons = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "“"))
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let reply = replyButtons.allElementsBoundByIndex.first(where: { $0.exists && $0.isEnabled }) {
                guard tap(reply, in: .modal, "primeira resposta do interrogatório") else { return false }
                return header.waitForNonExistence(timeout: 4)
            }
            pause(0.5)
        } while Date() < end && header.exists
        log("interrogatório: nenhuma resposta habilitada em \(Int(timeout)) s")
        return false
    }

    /// Espera, de perto, até um bot aparecer digitando na faixa de jogadores. Devolve false se não aparecer no prazo.
    private func waitForBotTyping(timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if botSpeakingButton().exists {
                log("bot digitando")
                return true
            }
            pause(0.1)
        }
        return false
    }

    /// Botão de um bot na faixa de jogadores com "vez de falar" (ele digita ou é a vez dele). Consulta barata.
    private func botSpeakingButton() -> XCUIElement {
        app.buttons
            .matching(NSPredicate(format: "label CONTAINS %@ AND NOT label BEGINSWITH %@", "vez de falar", "Você"))
            .firstMatch
    }

    /// Legenda de "pensando" de um bot, por exemplo "Ana está juntando as pistas…". Só existe enquanto ele digita.
    private func typingCaption() -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ENDSWITH %@ AND label CONTAINS %@", "…", " está "))
            .firstMatch
    }

    // MARK: Passa o celular

    /// Espera até um dos elementos aparecer e devolve a posição dele na lista. Nil se nenhum aparecer no prazo.
    private func waitForAny(_ candidates: [XCUIElement], timeout: TimeInterval) -> Int? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let index = candidates.firstIndex(where: { $0.exists }) {
                return index
            }
            pause(0.3)
        } while Date() < end
        return nil
    }

    /// Toca a primeira opção (botão) entre um marco de cima e outro de baixo. Para escolhas com rótulo que o roteiro não conhece,
    /// como os locais do palpite. Ignora os botões de fora dessa faixa.
    private func pickFirstChoice(below top: XCUIElement, above bottom: XCUIElement, name: String) -> Bool {
        guard top.waitForExistence(timeout: 5), bottom.exists else {
            log("\(name): sem marcos na tela")
            return false
        }
        let lower = top.frame.maxY
        let upper = bottom.frame.minY
        let choices = app.buttons.allElementsBoundByIndex.filter { element in
            guard element.exists else { return false }
            let frame = element.frame
            return frame.height > 0 && frame.minY >= lower && frame.maxY <= upper
        }
        guard let first = choices.min(by: { $0.frame.minY < $1.frame.minY }) else {
            log("\(name): nenhuma opção entre os marcos")
            return false
        }
        return tap(first, in: .modal, name)
    }

    // MARK: Abrir modos

    /// Abre um modo pelo cartão da aba Jogar (`mode.<kind>`) ou, se ele não aparecer, pelo da Início (`home.<kind>`).
    private func openMode(_ kind: String) -> Bool {
        let attempts: [(tab: String, card: String)] = [
            ("tab.categories", "mode.\(kind)"),
            ("tab.home", "home.\(kind)"),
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

    /// Qualquer elemento cujo rótulo contém o texto (cartão da carta secreta não expõe traço de botão).
    private func anyElement(labelContaining text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[cd] %@", text)).firstMatch
    }

    /// Botão cujo rótulo contém o texto (ou é igual, com `exact`). Sem diferenciar maiúsculas nem acentos.
    private func button(_ text: String, exact: Bool = false) -> XCUIElement {
        app.buttons.matching(textPredicate(text, exact: exact)).firstMatch
    }

    private func staticText(_ text: String, exact: Bool = false) -> XCUIElement {
        app.staticTexts.matching(textPredicate(text, exact: exact)).firstMatch
    }

    /// Opção do controle segmentado (etapa do caso). Tenta dentro do controle e depois como botão solto.
    private func segment(_ title: String) -> XCUIElement {
        let inControl = app.segmentedControls.buttons[title]
        return inControl.exists ? inControl : button(title, exact: true)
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
        // Toca no centro, ou num ponto acima do que a barra de abas cobre quando o centro fica embaixo dela.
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

    /// Toca direto no elemento quando ele está tocável. Para botões de diálogo, que ficam fora da faixa de `reveal`.
    @discardableResult
    private func tapDirectly(_ element: XCUIElement, _ name: String, timeout: TimeInterval = 5) -> Bool {
        guard element.waitForExistence(timeout: timeout), element.isHittable else {
            log("toque em \(name): o elemento não existe ou não está tocável")
            return false
        }
        element.tap()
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
    /// Com barra fixa de ação (`modalAboveBar`), o topo dessa barra, que é o botão "Não sei" ou "flags-next".
    private func coveredTop(in area: Area) -> CGFloat {
        let screen = app.frame
        switch area {
        case .tabBar, .modal:
            return screen.maxY - 40
        case .modalAboveBar:
            let bar = [anyElement(id: "flags-next"), button("Não sei")].first { $0.exists }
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
        print("[NewModesScreenshots] \(message)")
    }
}
