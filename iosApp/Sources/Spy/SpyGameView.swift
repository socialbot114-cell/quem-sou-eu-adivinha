import Foundation
import SwiftUI
import UIKit

@MainActor
struct SpyGameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase: Equatable {
        case setup, reveal, clues, interrogation, vote, tally, guess, result
    }

    /// Etapas do interrogatório entre a rodada 1 e a 2.
    private enum InterroStep: Equatable {
        case askingBot, replying, free, busy, finished
    }

    /// Prazo para a IA responder. Passado isso, vale a fala de reserva do engine.
    private static let aiDeadline: Double = 4
    /// Âncora no fim da tela: a rolagem desce até ela quando surge fala nova.
    private static let feedEndID = "spy.feed.end"

    @State private var botCount = 4
    @State private var game: SpyGame?
    @State private var phase = Phase.setup
    @State private var round = 1
    @State private var turnIndex = 0
    @State private var options: [SpyClueOption] = []
    @State private var votes: [Int: Int] = [:]
    @State private var outcome: SpyOutcome?
    @State private var cardHidden = true
    @State private var cluesDone = false
    @State private var suspects: Set<Int> = []
    @State private var showRules = false
    /// Fluxo da partida (turnos dos bots, interrogatório, apuração). Cancelado ao recomeçar.
    @State private var flow: Task<Void, Never>?
    /// Bot que está com as bolinhas aparecendo (fala em preparação).
    @State private var typingSpeakerID: Int?
    /// Fala que está sendo revelada letra por letra e quantas letras já apareceram.
    @State private var revealID: UUID?
    @State private var revealCount = 0
    @State private var interroStep = InterroStep.askingBot
    @State private var replyChoices: [SpyClueOption] = []
    @State private var targetBotID: Int?
    @State private var freeQuestion = ""
    @State private var pendingOutcome: SpyOutcome?
    @State private var tallyStep = 3
    @AppStorage("spy.difficulty") private var difficultyRaw = SpyDifficulty.normal.rawValue
    @AppStorage("spy.games") private var gamesPlayed = 0
    @AppStorage("spy.winsAgent") private var winsAgent = 0
    @AppStorage("spy.winsSpy") private var winsSpy = 0

    private var difficulty: SpyDifficulty { SpyDifficulty(rawValue: difficultyRaw) ?? .normal }

    /// Com o humano como espião, o fundo ganha um leve tom coral.
    private var spyTinted: Bool { game?.humanIsSpy ?? false }

    /// Bot falando (bolinhas ou revelação): o humano espera, então não pode abrir o chute.
    private var botBusy: Bool { typingSpeakerID != nil || revealID != nil }

    /// Quando isso muda, a tela desce até a fala mais nova.
    private var feedSignature: [Int] {
        [game?.clues.count ?? 0, revealCount, typingSpeakerID ?? -1, options.count, replyChoices.count]
    }

    /// Quem está com a palavra: o bot que digita ou, na rodada, quem tem a vez.
    private var speakingID: Int? {
        if let id = typingSpeakerID { return id }
        return phase == .clues ? currentPlayer?.id : nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SpyBackground(tinted: spyTinted)
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            content
                            Color.clear.frame(height: 1).id(Self.feedEndID)
                        }
                        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                    .onChange(of: feedSignature) { _, _ in
                        scrollToEnd(proxy)
                    }
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: spyTinted)
            .navigationTitle("Quem é o Impostor?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SpyTheme.nightTop, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showRules = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Como jogar")
                }
            }
            .sheet(isPresented: $showRules) {
                SpyRulesSheet()
            }
        }
        // O modo é sempre escuro: o fundo noir e as cores do sistema ficam legíveis nos dois temas do aparelho.
        .preferredColorScheme(.dark)
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .setup: setup
        case .reveal: reveal
        case .clues: clues
        case .interrogation: interrogation
        case .vote: vote
        case .tally: tally
        case .guess: guess
        case .result: result
        }
    }

    /// Anúncio para VoiceOver em momentos que mudam a partida (sem falar a cada pista de bot).
    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /// Desce a tela até a fala mais nova (com animação, a não ser que "Reduzir movimento" esteja ligado).
    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo(Self.feedEndID, anchor: .bottom)
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(Self.feedEndID, anchor: .bottom)
            }
        }
    }

    // MARK: Preparação

    private var setup: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Novo desafio", systemImage: "eye.slash.fill")
                    .font(SpyTheme.eyebrow).foregroundStyle(SpyTheme.accent)
                if GameAI.shared.isAvailable {
                    aiBadge
                }
                Text("Todos sabem onde estão, menos o espião.")
                    .font(.system(.title, design: .rounded, weight: .black))
                    .accessibilityAddTraits(.isHeader)
                Text("Cada jogador dá uma pista por rodada. Seja sutil: pista óbvia entrega o local ao espião, pista vaga faz você parecer o espião. No fim, todos votam.")
                    .foregroundStyle(.secondary)
            }
            .spyCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Quantos bots na mesa?").font(.headline)
                Stepper("\(botCount) bots", value: $botCount, in: 3...6)
                Text("Partida offline: você joga com bots, sem internet.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .spyCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Dificuldade").font(.headline)
                Picker("Dificuldade", selection: $difficultyRaw) {
                    ForEach(SpyDifficulty.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Text(difficulty.summary).font(.footnote).foregroundStyle(.secondary)
            }
            .spyCard()

            if gamesPlayed > 0 {
                statTiles
            }

            Button {
                start()
            } label: {
                Label("Distribuir cartas", systemImage: "rectangle.stack.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    /// Selo discreto: a partida usa a IA do próprio aparelho para escolher pistas e falas.
    private var aiBadge: some View {
        Label("IA no aparelho", systemImage: "sparkles")
            .font(.caption2.weight(.bold))
            .foregroundStyle(SpyTheme.violet)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(SpyTheme.violet.opacity(0.18), in: Capsule())
            .accessibilityLabel("Inteligência artificial ativa neste aparelho")
    }

    private var statTiles: some View {
        HStack(spacing: 10) {
            statTile("\(gamesPlayed)", "partidas")
            statTile("\(winsAgent)", "vitórias como agente")
            statTile("\(winsSpy)", "vitórias como espião")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(SpyTheme.number).foregroundStyle(SpyTheme.accent)
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func start() {
        flow?.cancel()
        game = SpyGame(botCount: botCount, difficulty: difficulty)
        suspects = []
        round = 1
        turnIndex = 0
        votes = [:]
        outcome = nil
        cardHidden = true
        cluesDone = false
        options = []
        typingSpeakerID = nil
        revealID = nil
        revealCount = 0
        interroStep = .askingBot
        replyChoices = []
        targetBotID = nil
        freeQuestion = ""
        pendingOutcome = nil
        tallyStep = 3
        phase = .reveal
    }

    // MARK: Carta

    @ViewBuilder private var reveal: some View {
        if let game {
            VStack(spacing: 16) {
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.78)) { cardHidden.toggle() }
                } label: {
                    VStack(spacing: 14) {
                        if cardHidden {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(SpyTheme.accent)
                            Text("Toque para ver sua carta").font(SpyTheme.title)
                        } else if game.humanIsSpy {
                            Image(systemName: "eye.slash.fill").font(.system(size: 48))
                            Text("Você é o espião").font(.system(.title, design: .rounded, weight: .black))
                            Text("Você não sabe o local. Escute as pistas, disfarce e tente adivinhar.")
                                .multilineTextAlignment(.center)
                        } else {
                            Image(systemName: game.location.symbol).font(.system(size: 48))
                            Text(game.location.name).font(.system(.title, design: .rounded, weight: .black))
                                .multilineTextAlignment(.center)
                            Text("Você é agente. Descubra quem não sabe onde está.")
                                .multilineTextAlignment(.center)
                        }
                    }
                    .scaleEffect(x: flipDegrees == 0 ? 1 : -1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 260)
                    .padding(20)
                    .background(cardFill(game), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
                    .rotation3DEffect(.degrees(flipDegrees), axis: (x: 0, y: 1, z: 0))
                    .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact(weight: .medium), trigger: cardHidden)
                .accessibilityLabel(cardHidden ? "Carta virada. Toque para ver." : (game.humanIsSpy ? "Você é o espião" : "Local: \(game.location.name)"))
                .accessibilityHint(cardHidden ? "Vira a carta para ver seu papel" : "")

                Button("Começar as pistas") {
                    cardHidden = true
                    phase = .clues
                    advanceTurn()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    /// Ângulo da carta: só vira quando a face aparece e "Reduzir movimento" está desligado.
    private var flipDegrees: Double {
        cardHidden || reduceMotion ? 0 : 180
    }

    /// Verso neutro; a face do espião é carmim e a do agente é índigo, para os papéis se distinguirem de relance.
    private func cardFill(_ game: SpyGame) -> AnyShapeStyle {
        if cardHidden {
            return AnyShapeStyle(LinearGradient(colors: [Color.white.opacity(0.18), Color.white.opacity(0.05)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        if game.humanIsSpy {
            return AnyShapeStyle(LinearGradient(colors: [Color(red: 0.86, green: 0.16, blue: 0.30), Color(red: 0.40, green: 0.03, blue: 0.14)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        return AnyShapeStyle(LinearGradient(colors: [Color(red: 0.30, green: 0.22, blue: 0.80), Color(red: 0.04, green: 0.40, blue: 0.46)],
                                            startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    // MARK: Pistas

    private var currentPlayer: SpyPlayer? {
        guard let game, turnIndex < game.players.count else { return nil }
        return game.players[turnIndex]
    }

    @ViewBuilder private var clues: some View {
        if let game {
            clueHeader(game)
            playerStrip(game)
            feed(game)
            currentTurn
            if game.humanIsSpy {
                Button {
                    phase = .guess
                } label: {
                    Label("Revelar e chutar o local", systemImage: "eye.fill")
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(botBusy)
            }
        }
    }

    /// Rodada, barra de progresso dos turnos e vez atual.
    private func clueHeader(_ game: SpyGame) -> some View {
        let count = game.players.count
        let total = SpyGame.rounds * count
        let done = min((round - 1) * count + turnIndex, total)
        let current = min(turnIndex + 1, count)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Rodada \(round) de \(SpyGame.rounds)")
                .font(SpyTheme.title)
            cardPeek(game)
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .tint(SpyTheme.accent)
                .accessibilityLabel("Progresso das pistas")
                .accessibilityValue("Turno \(min(done + 1, total)) de \(total)")
            Text("Turno \(current) de \(count) nesta rodada")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    /// Só a vez do humano aparece aqui. As falas dos bots surgem na transcrição.
    @ViewBuilder private var currentTurn: some View {
        if currentPlayer?.isHuman == true, !options.isEmpty {
            humanTurn
        }
    }

    private var humanTurn: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sua vez: escolha uma pista")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(options) { option in
                Button {
                    give(option.text)
                } label: {
                    clueOptionLabel(option)
                }
                .buttonStyle(AnswerButtonStyle())
                .foregroundStyle(DesignSystem.Palette.ink)
                .accessibilityHint(option.hint ?? "")
            }
        }
        .spyCard()
    }

    private func clueOptionLabel(_ option: SpyClueOption) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("“\(option.text)”").font(.body.weight(.semibold))
            if let hint = option.hint {
                Text(hint).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(SpyTheme.accent.opacity(0.35), lineWidth: 1))
    }

    /// Transcrição e, logo abaixo, as bolinhas de quem está preparando a fala.
    private func feed(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            transcript(game)
            if let speakerID = typingSpeakerID {
                typingRow(game.player(speakerID))
            }
        }
    }

    /// Bolinhas de quem está preparando a fala, com uma legenda do humor do bot.
    private func typingRow(_ player: SpyPlayer) -> some View {
        let caption = Self.thinkingCaption(for: player.name)
        return HStack(alignment: .bottom, spacing: 10) {
            avatar(player, size: 36, highlighted: true)
            VStack(alignment: .leading, spacing: 4) {
                SpyBubble(isHuman: false) {
                    SpyTypingDots()
                }
                Text(caption)
                    .font(.caption.italic())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
    }

    /// Mesa: quem fala agora fica destacado; tocar num bot marca suspeita (só para você).
    private func playerStrip(_ game: SpyGame) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(game.players) { p in
                    let speaking = speakingID == p.id
                    let marked = suspects.contains(p.id)
                    Button {
                        guard !p.isHuman else { return }
                        if marked { suspects.remove(p.id) } else { suspects.insert(p.id) }
                    } label: {
                        VStack(spacing: 6) {
                            avatar(p, size: 46, highlighted: speaking)
                                .overlay(alignment: .topTrailing) {
                                    if marked {
                                        Image(systemName: "exclamationmark.circle.fill")
                                            .foregroundStyle(SpyTheme.danger)
                                            .background(Circle().fill(.white))
                                    }
                                }
                                .scaleEffect(speaking ? 1.08 : 1)
                                .animation(reduceMotion ? nil : .spring(response: 0.35), value: speaking)
                            Text(p.name)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(speaking ? SpyTheme.accent : Color.white.opacity(0.85))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(playerLabel(p, speaking: speaking))
                    .accessibilityHint(p.isHuman ? "" : "Toque para marcar ou desmarcar suspeita")
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func playerLabel(_ p: SpyPlayer, speaking: Bool) -> String {
        if p.isHuman {
            return speaking ? "Você, sua vez de falar" : "Você"
        }
        var label = p.name
        if speaking { label += ", vez de falar" }
        label += suspectNote(p.id)
        return label
    }

    private func suspectNote(_ id: Int) -> String {
        suspects.contains(id) ? ", marcado como suspeito" : ""
    }

    private func avatar(_ p: SpyPlayer, size: CGFloat, highlighted: Bool = false) -> some View {
        SpyAvatar(player: p, size: size, highlighted: highlighted)
    }

    private func cardPeek(_ game: SpyGame) -> some View {
        Label(game.humanIsSpy ? "Você: espião" : "Local: \(game.location.name)",
              systemImage: game.humanIsSpy ? "eye.slash.fill" : game.location.symbol)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func transcript(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if game.clues.isEmpty {
                Text("Ninguém falou ainda.").foregroundStyle(.secondary)
            }
            ForEach(game.clues) { clue in
                clueRow(clue, game)
                    .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(reduceMotion ? nil : .snappy, value: game.clues.count)
        .spyCard()
    }

    /// Fala em balão, com o avatar ao lado e o nome acima. Reação de bot é menor e recuada.
    private func clueRow(_ clue: SpyClue, _ game: SpyGame) -> some View {
        let player = game.player(clue.playerID)
        let revealing = clue.id == revealID
        let shown = revealing ? String(clue.text.prefix(revealCount)) : clue.text
        return HStack(alignment: .top, spacing: 10) {
            avatar(player, size: clue.isReaction ? 28 : 36)
            VStack(alignment: .leading, spacing: 4) {
                Text(player.name)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(SpyTheme.tint(for: player))
                SpyBubble(isHuman: player.isHuman) {
                    messageText(clue, shown: shown, finished: !revealing)
                }
            }
        }
        .padding(.leading, clue.isReaction ? 24 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(player.name). \(clue.text)")
    }

    /// Texto de uma fala. Durante a revelação, mostra só o começo e ainda sem a aspa de fechamento.
    @ViewBuilder private func messageText(_ clue: SpyClue, shown: String, finished: Bool) -> some View {
        switch clue.kind {
        case .reaction:
            Text(shown)
                .font(.subheadline.italic())
                .foregroundStyle(.secondary)
        case .question:
            Text(finished ? "“\(shown)”" : "“\(shown)")
                .font(.body.weight(.bold))
        case .answer, .clue:
            Text(finished ? "“\(shown)”" : "“\(shown)")
                .font(.body.weight(.medium))
        }
    }

    private func give(_ text: String) {
        guard game != nil, currentPlayer?.isHuman == true else { return }
        game?.record(text, by: 0)
        options = []
        turnIndex += 1
        let last = game?.clues.last
        flow?.cancel()
        flow = Task { @MainActor in
            if let clue = last {
                await reactionTurn(after: clue)
            }
            guard !Task.isCancelled else { return }
            await runTurns()
        }
    }

    // MARK: Fluxo da partida (bots falam sozinhos, com bolinhas e revelação)

    /// Retoma o fluxo a partir de `turnIndex`.
    private func advanceTurn() {
        flow?.cancel()
        flow = Task { @MainActor in
            await runTurns()
        }
    }

    /// Turnos dos bots, até a vez do humano ou o fim da rodada.
    private func runTurns() async {
        while let current = game, outcome == nil, !Task.isCancelled {
            guard turnIndex < current.players.count else {
                await endRound(current)
                return
            }
            let player = current.players[turnIndex]
            if player.isHuman {
                options = current.humanOptions()
                announce("Sua vez de dar uma pista.")
                return
            }
            guard await botTurn(player) else { return }
            turnIndex += 1
        }
    }

    /// Fim de rodada: depois da 1 vem o interrogatório; depois da 2, o espião bot pode se revelar ou começa a votação.
    private func endRound(_ current: SpyGame) async {
        if round < SpyGame.rounds {
            await runInterrogation()
            return
        }
        // Espião bot confiante pode se revelar antes da votação.
        if !current.humanIsSpy, let guess = current.bestGuess(excluding: current.spyID),
           current.spokenClues.filter({ $0.playerID != current.spyID })
            .reduce(0, { $0 + SpyGame.score($1.text, guess) }) >= current.difficulty.revealThreshold {
            finish(.spyGuessed(right: guess == current.location))
            return
        }
        cluesDone = true
        if phase == .clues {
            phase = .vote
            announce("Hora da votação. Escolha quem você acha que é o espião.")
        }
    }

    /// Vez de um bot dar pista. A IA escolhe entre candidatos válidos enquanto as bolinhas aparecem.
    private func botTurn(_ bot: SpyPlayer) async -> Bool {
        guard let current = game else { return false }
        let isSpy = bot.id == current.spyID
        let candidates = current.clueCandidates(for: bot.id)
        let fallback = current.fallbackClue(for: bot.id)
        let persona = SpyGame.persona(for: bot.name)
        let location: String? = isSpy ? nil : current.location.name
        let heard = current.spokenClues.map(\.text)
        let spoken = await botSpeaks(bot, kind: .clue) {
            guard GameAI.shared.isAvailable, !candidates.isEmpty else { return fallback }
            let picked = await withDeadline(Self.aiDeadline) {
                await GameAI.shared.pickClue(persona: persona, isSpy: isSpy, location: location, heard: heard, candidates: candidates)
            }
            // A IA só devolve o índice; o texto sempre vem da lista de candidatos.
            guard let index = picked, candidates.indices.contains(index) else { return fallback }
            return candidates[index]
        }
        if let clue = spoken {
            await reactionTurn(after: clue)
        }
        return !Task.isCancelled
    }

    /// Comentário de um bot agente sobre a última pista (só às vezes, ver `reactionPlan`).
    /// A IA não recebe o nome do local, e a fala dela é descartada se citar o local.
    private func reactionTurn(after clue: SpyClue) async {
        guard let current = game, let plan = current.reactionPlan(to: clue) else { return }
        let speaker = current.player(plan.speakerID)
        let persona = SpyGame.persona(for: speaker.name)
        let target = plan.target ?? ""
        let clueText = clue.text
        let forbidden = current.locationTerms
        _ = await botSpeaks(speaker, kind: .reaction) {
            // Sem IA se ela não estiver ligada, ou se a própria pista citar o local (ex.: "A bibliotecária..." na Biblioteca).
            guard GameAI.shared.isAvailable, !AITextRules.mentions(clueText, any: forbidden) else { return plan.fallback }
            let line = await withDeadline(Self.aiDeadline) {
                await GameAI.shared.reaction(persona: persona, speaker: speaker.name, target: target, clue: clueText, verdict: plan.verdict)
            }
            return Self.safeAIText(line, avoiding: forbidden) ?? plan.fallback
        }
    }

    /// Resposta de um bot a uma pergunta do humano: IA se disponível, senão a resposta de reserva.
    private func answerTurn(botID: Int, question: String) async {
        guard let current = game else { return }
        let bot = current.player(botID)
        let isSpy = botID == current.spyID
        let persona = SpyGame.persona(for: bot.name)
        let location: String? = isSpy ? nil : current.location.name
        let heard = current.spokenClues.map(\.text)
        let forbidden = current.locationTerms
        let canned = current.cannedAnswer(isSpy: isSpy)
        _ = await botSpeaks(bot, kind: .answer) {
            guard GameAI.shared.isAvailable else { return canned }
            let reply = await withDeadline(Self.aiDeadline) {
                await GameAI.shared.answerQuestion(persona: persona, isSpy: isSpy, location: location, question: question, heard: heard)
            }
            return Self.safeAIText(reply, avoiding: forbidden) ?? canned
        }
    }

    /// Uma fala de bot. As bolinhas ficam enquanto `decide` roda (IA com prazo, ou a fala de reserva)
    /// e pelo tempo do texto. Depois a fala entra na transcrição e é revelada letra por letra.
    /// Devolve a fala publicada, ou nil se não houve (partida cancelada ou texto vazio).
    private func botSpeaks(_ speaker: SpyPlayer, kind: SpyMessageKind, decide: @escaping () async -> String) async -> SpyClue? {
        guard game != nil else { return nil }
        typingSpeakerID = speaker.id
        let started = Date()
        let text = await decide()
        if !reduceMotion {
            let remaining = Self.typingDelay(for: text) - Date().timeIntervalSince(started)
            if remaining > 0 {
                try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
            }
        }
        typingSpeakerID = nil
        guard !Task.isCancelled, !text.isEmpty, game != nil else { return nil }
        game?.say(text, by: speaker.id, kind: kind)
        guard let message = game?.clues.last else { return nil }
        if !reduceMotion {
            await revealText(message.id, total: text.count)
        }
        return message
    }

    /// Revela uma fala letra por letra, cerca de 18 ms por letra.
    private func revealText(_ id: UUID, total: Int) async {
        revealID = id
        revealCount = 0
        while revealCount < total {
            try? await Task.sleep(nanoseconds: 18_000_000)
            if Task.isCancelled { break }
            revealCount += 1
        }
        revealID = nil
        revealCount = 0
    }

    /// Interrogatório: um bot pergunta ao humano (que escolhe a resposta) e o humano pode perguntar a um bot.
    private func runInterrogation() async {
        guard let current = game else { return }
        interroStep = .askingBot
        replyChoices = []
        targetBotID = nil
        freeQuestion = ""
        phase = .interrogation
        announce("Interrogatório. Um bot tem uma pergunta para você.")
        guard let asker = current.bots.randomElement(), let question = SpyCatalog.botQuestions.randomElement() else {
            interroStep = .finished
            return
        }
        _ = await botSpeaks(asker, kind: .question) { question }
        guard !Task.isCancelled else { return }
        replyChoices = game?.replyOptions() ?? []
        interroStep = replyChoices.isEmpty ? .free : .replying
    }

    /// O humano escolheu a resposta: ela vira pista dele, e um bot pode comentar.
    private func chooseReply(_ option: SpyClueOption) {
        guard interroStep == .replying else { return }
        game?.say(option.text, by: 0, kind: .clue)
        replyChoices = []
        interroStep = .busy
        let last = game?.clues.last
        flow?.cancel()
        flow = Task { @MainActor in
            if let clue = last {
                await reactionTurn(after: clue)
            }
            guard !Task.isCancelled else { return }
            interroStep = .free
        }
    }

    /// Pergunta única do humano a um bot escolhido.
    private func askBot(_ raw: String) {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard interroStep == .free, let botID = targetBotID, !question.isEmpty else { return }
        game?.say(question, by: 0, kind: .question)
        freeQuestion = ""
        interroStep = .busy
        flow?.cancel()
        flow = Task { @MainActor in
            await answerTurn(botID: botID, question: question)
            guard !Task.isCancelled else { return }
            interroStep = .finished
        }
    }

    /// Sai do interrogatório e começa a rodada seguinte.
    private func startNextRound() {
        round += 1
        turnIndex = 0
        phase = .clues
        advanceTurn()
    }

    // MARK: Interrogatório

    @ViewBuilder private var interrogation: some View {
        if let game {
            interrogationHeader(game)
            playerStrip(game)
            feed(game)
            interrogationPanel(game)
        }
    }

    private func interrogationHeader(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Interrogatório", systemImage: "questionmark.bubble.fill")
                .font(.caption.weight(.black))
                .foregroundStyle(SpyTheme.accent)
                .accessibilityAddTraits(.isHeader)
            Text("Fim da rodada \(round). Antes da rodada \(round + 1), um bot pergunta a você. Depois, você pode perguntar a um bot.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            cardPeek(game)
        }
    }

    @ViewBuilder private func interrogationPanel(_ game: SpyGame) -> some View {
        switch interroStep {
        case .askingBot:
            waitingNote("Um bot está pensando na pergunta…")
        case .replying:
            replyCard
        case .free:
            askCard(game)
        case .busy:
            waitingNote("Aguarde a resposta…")
        case .finished:
            Button("Seguir para a rodada \(round + 1)") {
                startNextRound()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func waitingNote(_ text: String) -> some View {
        HStack(spacing: 8) {
            ProgressView()
            Text(text)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .spyCard()
    }

    /// Três respostas possíveis para a pergunta do bot.
    private var replyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Escolha sua resposta")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(replyChoices) { option in
                Button {
                    chooseReply(option)
                } label: {
                    clueOptionLabel(option)
                }
                .buttonStyle(AnswerButtonStyle())
                .foregroundStyle(DesignSystem.Palette.ink)
                .accessibilityHint(option.hint ?? "")
            }
        }
        .spyCard()
    }

    /// Pergunta única do humano: escolhe o bot, depois a pergunta (sugerida ou livre, com IA).
    private func askCard(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Quer perguntar a alguém?")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("Escolha um bot e uma pergunta. Você tem uma só.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            targetChips(game)
            ForEach(SpyCatalog.suggestedQuestions, id: \.self) { question in
                Button {
                    askBot(question)
                } label: {
                    Text("“\(question)”")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(AnswerButtonStyle())
                .foregroundStyle(DesignSystem.Palette.ink)
                .disabled(targetBotID == nil)
            }
            if GameAI.shared.isAvailable {
                freeQuestionField
            }
            Button("Pular interrogatório") {
                interroStep = .finished
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .spyCard()
    }

    private func targetChips(_ game: SpyGame) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(game.bots) { bot in
                    targetChip(bot)
                }
            }
        }
    }

    private func targetChip(_ bot: SpyPlayer) -> some View {
        let selected = targetBotID == bot.id
        return Button {
            targetBotID = bot.id
        } label: {
            Text(bot.name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(selected ? DesignSystem.Palette.onBright : Color.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? SpyTheme.accent : Color.white.opacity(0.10), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Perguntar para \(bot.name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Campo de pergunta livre; só aparece com a IA no aparelho. Limite de 120 letras.
    private var freeQuestionField: some View {
        HStack(spacing: 8) {
            TextField("Pergunte o que quiser", text: $freeQuestion)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.send)
                .onSubmit { askBot(freeQuestion) }
                .onChange(of: freeQuestion) { _, value in
                    if value.count > 120 {
                        freeQuestion = String(value.prefix(120))
                    }
                }
            Button {
                askBot(freeQuestion)
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
            }
            .disabled(freeQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || targetBotID == nil)
            .accessibilityLabel("Enviar pergunta")
        }
    }

    // MARK: Votação

    @ViewBuilder private var vote: some View {
        if let game {
            transcript(game)
            discussionCard(game)
            voteCard(game)
            if game.humanIsSpy {
                Button {
                    phase = .guess
                } label: {
                    Label("Revelar e chutar o local", systemImage: "eye.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    /// Discussão: as pistas de todos lado a lado, para comparar antes de votar.
    private func discussionCard(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Discussão")
                    .font(.title3.weight(.black))
                    .accessibilityAddTraits(.isHeader)
                Text("Compare as pistas de cada um antes de votar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10, alignment: .top)],
                      alignment: .leading, spacing: 10) {
                ForEach(game.players) { player in
                    discussionCell(player, game)
                }
            }
        }
        .spyCard()
    }

    private func discussionCell(_ player: SpyPlayer, _ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                avatar(player, size: 30)
                    .accessibilityHidden(true)
                Text(player.name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SpyTheme.tint(for: player))
            }
            ForEach(game.clues(of: player.id)) { clue in
                Text("“\(clue.text)”")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func voteCard(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quem é o Impostor?")
                .font(SpyTheme.title)
                .accessibilityAddTraits(.isHeader)
            Text("Vote em quem você acha que não sabe o local.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(game.bots) { player in
                Button {
                    castVotes(human: player.id)
                } label: {
                    voteOption(player)
                }
                .buttonStyle(AnswerButtonStyle())
                .accessibilityLabel("Acusar \(player.name)\(suspectNote(player.id))")
                .accessibilityHint("Vota nele como espião")
            }
        }
        .spyCard()
    }

    /// Cartão de voto: tocar acusa. Marcado como suspeito ganha borda e fundo carmim.
    private func voteOption(_ player: SpyPlayer) -> some View {
        let marked = suspects.contains(player.id)
        return HStack(spacing: 12) {
            avatar(player, size: 40)
            Text("Acusar \(player.name)").font(.headline)
            Spacer(minLength: 8)
            if marked {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(SpyTheme.danger)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(DesignSystem.Palette.ink)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(marked ? SpyTheme.danger.opacity(0.16) : Color.white.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(marked ? SpyTheme.danger.opacity(0.7) : Color.white.opacity(0.12), lineWidth: 1.5)
        )
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: marked)
    }

    /// Registra os votos e vai para a apuração (contagem 3-2-1 e barras); o resultado sai no fim.
    private func castVotes(human target: Int) {
        guard let game, outcome == nil else { return }
        var all: [Int: Int] = [0: target]
        for bot in game.bots { all[bot.id] = game.botVote(bot.id) }
        votes = all
        pendingOutcome = Self.resultOf(all, game)
        tallyStep = 3
        phase = .tally
        flow?.cancel()
        flow = Task { @MainActor in
            await runTally()
        }
    }

    /// Contagem regressiva 3-2-1, depois as barras da apuração, e por fim o resultado.
    private func runTally() async {
        for next in [2, 1] {
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard !Task.isCancelled else { return }
            tallyStep = next
        }
        try? await Task.sleep(nanoseconds: 900_000_000)
        guard !Task.isCancelled else { return }
        tallyStep = 0
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        guard !Task.isCancelled, let decided = pendingOutcome else { return }
        finish(decided)
    }

    private static func resultOf(_ votes: [Int: Int], _ game: SpyGame) -> SpyOutcome {
        guard let accused = SpyGame.tally(votes) else { return .noMajority }
        return accused == game.spyID ? .spyCaught : .innocentAccused(accused)
    }

    @ViewBuilder private var tally: some View {
        if let game {
            VStack(alignment: .leading, spacing: 14) {
                if tallyStep > 0 {
                    countdown
                } else {
                    tallyBars(game)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .spyCard()
        }
    }

    private var countdown: some View {
        VStack(spacing: 6) {
            Text("\(tallyStep)")
                .font(.system(size: 80, weight: .black, design: .rounded))
                .foregroundStyle(SpyTheme.accent)
                .contentTransition(.numericText(countsDown: true))
                .animation(reduceMotion ? nil : .snappy, value: tallyStep)
                .sensoryFeedback(.impact(weight: .light), trigger: tallyStep)
            Text("Revelando o voto…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func tallyBars(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Apuração")
                .font(SpyTheme.title)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(game.players.enumerated()), id: \.element.id) { index, player in
                SpyVoteBar(
                    name: player.name,
                    count: voteCount(for: player.id),
                    total: max(votes.count, 1),
                    delay: Double(index) * 0.12,
                    barColor: SpyTheme.tint(for: player)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func voteCount(for id: Int) -> Int {
        votes.values.filter { $0 == id }.count
    }

    // MARK: Palpite do espião humano

    @ViewBuilder private var guess: some View {
        if let game {
            VStack(alignment: .leading, spacing: 10) {
                Text("Onde vocês estão?")
                    .font(SpyTheme.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Se acertar, você vence. Se errar, os agentes vencem.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(game.guessOptions()) { loc in
                        Button {
                            finish(.spyGuessed(right: loc == game.location))
                        } label: {
                            locationTile(loc)
                        }
                        .buttonStyle(AnswerButtonStyle())
                        .foregroundStyle(DesignSystem.Palette.ink)
                        .accessibilityLabel("Chutar \(loc.name)")
                    }
                }
            }
            .spyCard()
            Button("Voltar") { phase = cluesDone ? .vote : .clues }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func locationTile(_ loc: SpyLocation) -> some View {
        VStack(spacing: 6) {
            Image(systemName: loc.symbol)
                .font(.title3)
                .accessibilityHidden(true)
            Text(loc.name)
                .font(.footnote.weight(.bold))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(.horizontal, 6)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    // MARK: Resultado

    private func finish(_ result: SpyOutcome) {
        guard outcome == nil, let game else { return }
        outcome = result
        gamesPlayed += 1
        let won = game.humanIsSpy ? !result.agentsWin : result.agentsWin
        if won { if game.humanIsSpy { winsSpy += 1 } else { winsAgent += 1 } }
        withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8)) { phase = .result }
        let headline = won ? "Você venceu!" : "Você perdeu."
        let summary = "\(headline) \(explanation(result, game))"
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 700_000_000)
            announce(summary)
        }
    }

    private var humanWon: Bool {
        guard let game, let outcome else { return false }
        return game.humanIsSpy ? !outcome.agentsWin : outcome.agentsWin
    }

    @ViewBuilder private var result: some View {
        if let game, let outcome {
            VStack(spacing: 16) {
                resultHeader(game, outcome)
                SpyRevealBadge(player: game.player(game.spyID))
                locationReveal(game)
                clueCheckList(game)
                if !votes.isEmpty {
                    voteBreakdown(game)
                }
            }
            .frame(maxWidth: .infinity)
            .spyCard(padding: 20)
            .transition(.scale(scale: 0.92).combined(with: .opacity))
            .sensoryFeedback(humanWon ? .success : .error, trigger: outcome)

            statTiles
            Button("Jogar de novo") { start() }
                .buttonStyle(PrimaryButtonStyle())
            Button("Sair") { dismiss() }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func resultHeader(_ game: SpyGame, _ outcome: SpyOutcome) -> some View {
        VStack(spacing: 8) {
            SpyResultSeal(symbol: humanWon ? "trophy.fill" : "xmark.seal.fill",
                          accent: humanWon ? SpyTheme.accent : SpyTheme.danger)
            Text(humanWon ? "Você venceu!" : "Você perdeu")
                .font(.largeTitle.weight(.black))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(explanation(outcome, game))
                .font(.body)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func locationReveal(_ game: SpyGame) -> some View {
        VStack(spacing: 8) {
            Text("O local era")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            Image(systemName: game.location.symbol)
                .font(.system(size: 40))
                .foregroundStyle(SpyTheme.accent)
                .accessibilityHidden(true)
            Text(game.location.name)
                .font(.title2.weight(.black))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Cada pista de cada jogador, com check verde se combina com o local e x vermelho se não combina.
    private func clueCheckList(_ game: SpyGame) -> some View {
        let matched = game.spokenClues.filter { matchesLocation($0.text, game.location) }.count
        return VStack(alignment: .leading, spacing: 12) {
            Text("Pistas de cada jogador")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text("Pistas que combinam com o local: \(matched) de \(game.spokenClues.count).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            clueLegend
            ForEach(game.players) { player in
                playerClueBlock(player, game)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var clueLegend: some View {
        HStack(spacing: 16) {
            legendItem("checkmark.circle.fill", .green, "combina com o local")
            legendItem("xmark.circle.fill", .red, "não combina")
        }
        .font(.caption)
    }

    private func legendItem(_ icon: String, _ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(text)
                .foregroundStyle(.secondary)
        }
    }

    private func playerClueBlock(_ player: SpyPlayer, _ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                avatar(player, size: 30)
                    .accessibilityHidden(true)
                Text(player.name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SpyTheme.tint(for: player))
            }
            ForEach(game.clues(of: player.id)) { clue in
                clueCheckRow(clue.text, matches: matchesLocation(clue.text, game.location))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
    }

    private func clueCheckRow(_ text: String, matches: Bool) -> some View {
        let state = matches ? "Combina com o local" : "Não combina com o local"
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: matches ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(matches ? Color.green : Color.red)
                .accessibilityHidden(true)
            Text("“\(text)”")
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(state): \(text)")
    }

    private func matchesLocation(_ text: String, _ location: SpyLocation) -> Bool {
        location.subtle.contains(text) || location.obvious.contains(text)
    }

    private func voteBreakdown(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Votos")
                .font(.headline)
            ForEach(game.players) { p in
                if let target = votes[p.id] {
                    Text("\(p.name) votou em \(game.player(target).name)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func explanation(_ outcome: SpyOutcome, _ game: SpyGame) -> String {
        let spy = game.humanIsSpy ? "Você" : game.player(game.spyID).name
        switch outcome {
        case .spyCaught:
            return game.humanIsSpy ? "A mesa descobriu você." : "A mesa desmascarou \(spy)."
        case .innocentAccused(let id):
            return "A mesa acusou \(game.player(id).name), que era agente. O espião escapou."
        case .noMajority:
            return "Empate na votação. Ninguém foi acusado e o espião escapou."
        case .spyGuessed(let right):
            return right ? "\(spy) se revelou e acertou o local." : "\(spy) se revelou, mas errou o local."
        }
    }

    // MARK: Auxiliares

    /// Tempo de bolinhas para um texto: 0,6 s mais 25 ms por letra, no máximo 2,2 s.
    private static func typingDelay(for text: String) -> Double {
        min(0.6 + 0.025 * Double(text.count), 2.2)
    }

    /// Legenda de "pensando", com o humor do bot.
    private static func thinkingCaption(for name: String) -> String {
        let phrase: String
        switch SpyGame.persona(for: name) {
        case "Desconfiada": phrase = "desconfiando de alguém"
        case "Tagarela": phrase = "com mil coisas para dizer"
        case "Brincalhão": phrase = "armando alguma coisa"
        case "Analítica": phrase = "juntando as pistas"
        case "Tímido": phrase = "criando coragem"
        default: phrase = "pensando com calma"
        }
        return "\(name) está \(phrase)…"
    }

    /// Texto da IA se for uma fala limpa e sem citar o local; nil para cair na fala de reserva.
    private static func safeAIText(_ raw: String?, avoiding terms: [String]) -> String? {
        guard let text = AITextRules.clean(raw), !AITextRules.mentions(text, any: terms) else { return nil }
        return text
    }
}

// MARK: - Como jogar

/// Folha "Como jogar": regras curtas, aberta pelo botão da barra em qualquer fase.
private struct SpyRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                SpyBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Todos sabem onde estão, menos o espião. Cada um dá uma pista por rodada e, no fim, a mesa vota.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                        ruleCard("person.2.fill", "Agentes", [
                            "Recebem o local secreto.",
                            "Deem pistas que provem que sabem onde estão, sem entregar o lugar ao espião."
                        ])
                        ruleCard("eye.slash.fill", "Espião", [
                            "Não sabe o local. Escute, disfarce e tente descobrir.",
                            "Vence se a mesa não o pegar na votação ou se acertar o local no palpite."
                        ])
                        ruleCard("text.bubble.fill", "Pistas", [
                            "Sutil: prova que você conhece o local sem entregar.",
                            "Óbvia: convence os agentes, mas ajuda o espião a adivinhar.",
                            "Vaga: serve para qualquer lugar e pode parecer de espião."
                        ])
                        ruleCard("questionmark.bubble.fill", "Interrogatório", [
                            "Entre a rodada 1 e a 2, um bot pergunta a você. Escolha uma resposta.",
                            "Depois você pode fazer uma pergunta a um bot. Uma só."
                        ])
                        ruleCard("hand.raised.fill", "Votação", [
                            "Ao fim de \(SpyGame.rounds) rodadas, todos votam em quem acham que é o espião.",
                            "Precisa de maioria: empate não acusa ninguém."
                        ])
                        ruleCard("lightbulb.fill", "Palpite", [
                            "Se você for o espião, pode se revelar e chutar o local durante as pistas ou na votação.",
                            "Acertou, você vence. Errou, os agentes vencem."
                        ])
                        ruleCard("person.3.fill", "Mesa", [
                            "Toque num bot para marcar suspeita. Só você vê essa marcação.",
                            "Quem tem a vez fica destacado na mesa."
                        ])
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Como jogar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SpyTheme.nightTop, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func ruleCard(_ icon: String, _ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(SpyTheme.accent)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .spyCard()
    }
}

// MARK: - Tema e peças visuais

/// Cores e tipografia do modo Espião: fundo noir, dourado de destaque e uma cor por personalidade.
/// A tela força o esquema escuro, então `.primary` e `.secondary` ficam claros sobre o fundo.
private enum SpyTheme {
    static let nightTop = Color(red: 0.08, green: 0.07, blue: 0.16)
    static let nightBottom = Color(red: 0.02, green: 0.02, blue: 0.05)
    /// Dourado de destaque: anel de quem fala, progresso, rótulos e o humano.
    static let accent = Color(red: 1.00, green: 0.78, blue: 0.22)
    /// Coral do espião e dos alertas (suspeita, derrota).
    static let danger = Color(red: 1.00, green: 0.33, blue: 0.42)
    static let violet = Color(red: 0.62, green: 0.45, blue: 1.00)
    static let cardRadius: CGFloat = 22

    /// Títulos e números com desenho arredondado; acompanham o Dynamic Type.
    static let title = Font.system(.title2, design: .rounded, weight: .bold)
    static let number = Font.system(.title2, design: .rounded, weight: .heavy)
    static let eyebrow = Font.system(.caption, design: .rounded, weight: .heavy)

    /// Cor de cada personalidade de bot (pelo estilo de `SpyGame.persona`); o humano é dourado.
    static func tint(for player: SpyPlayer) -> Color {
        if player.isHuman { return accent }
        switch SpyGame.persona(for: player.name) {
        case "Desconfiada": return danger
        case "Tagarela": return Color(red: 1.00, green: 0.60, blue: 0.20)
        case "Brincalhão": return Color(red: 0.62, green: 0.90, blue: 0.30)
        case "Analítica": return Color(red: 0.40, green: 0.70, blue: 1.00)
        case "Tímido": return Color(red: 0.34, green: 0.90, blue: 0.80)
        default: return violet
        }
    }
}

/// Fundo noir: gradiente escuro, halos dourado e violeta e vinheta.
/// Ganha um halo carmim quando o humano é o espião.
private struct SpyBackground: View {
    var tinted = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [SpyTheme.nightTop, SpyTheme.nightBottom], startPoint: .top, endPoint: .bottom)
            GeometryReader { proxy in
                Circle()
                    .fill(SpyTheme.accent.opacity(0.14))
                    .frame(width: proxy.size.width * 0.9)
                    .blur(radius: 70)
                    .offset(x: -proxy.size.width * 0.42, y: -proxy.size.height * 0.06)
                Circle()
                    .fill(SpyTheme.violet.opacity(0.22))
                    .frame(width: proxy.size.width * 0.95)
                    .blur(radius: 90)
                    .offset(x: proxy.size.width * 0.45, y: proxy.size.height * 0.62)
                if tinted {
                    Circle()
                        .fill(SpyTheme.danger.opacity(0.22))
                        .frame(width: proxy.size.width * 1.1)
                        .blur(radius: 90)
                        .offset(y: proxy.size.height * 0.2)
                        .transition(.opacity)
                }
            }
            RadialGradient(colors: [.clear, .black.opacity(0.6)], center: .center, startRadius: 180, endRadius: 620)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Cartão de vidro fosco, com borda clara e sombra suave.
private struct SpyCardModifier: ViewModifier {
    let padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: SpyTheme.cardRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SpyTheme.cardRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }
}

private extension View {
    func spyCard(padding: CGFloat = 16) -> some View {
        modifier(SpyCardModifier(padding: padding))
    }
}

/// Balão de fala: o canto de cima à esquerda fica quase reto, apontando para o avatar.
/// A fala do humano sai com tom dourado.
private struct SpyBubble<Content: View>: View {
    let isHuman: Bool
    private let content: Content

    init(isHuman: Bool, @ViewBuilder content: () -> Content) {
        self.isHuman = isHuman
        self.content = content()
    }

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 4,
            bottomLeadingRadius: 18,
            bottomTrailingRadius: 18,
            topTrailingRadius: 18,
            style: .continuous
        )
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isHuman ? SpyTheme.accent.opacity(0.16) : Color.white.opacity(0.08), in: shape)
            .overlay(shape.stroke(isHuman ? SpyTheme.accent.opacity(0.35) : Color.white.opacity(0.12), lineWidth: 1))
    }
}

/// Avatar circular: inicial (ou "EU") sobre a cor da personalidade, com anel da mesma cor.
/// Quem fala ganha anel dourado com brilho e um pulso lento, desligado com "Reduzir movimento".
private struct SpyAvatar: View {
    let player: SpyPlayer
    let size: CGFloat
    var highlighted = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        let tone = SpyTheme.tint(for: player)
        ZStack {
            Circle()
                .strokeBorder(highlighted ? SpyTheme.accent : tone.opacity(0.85), lineWidth: highlighted ? 3 : 2)
                .frame(width: size + 10, height: size + 10)
                .scaleEffect(highlighted && pulsing ? 1.12 : 1)
                .opacity(highlighted && pulsing ? 0.55 : 1)
            Text(player.isHuman ? "EU" : String(player.name.prefix(1)))
                .font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(tone.gradient, in: Circle())
        }
        .shadow(color: highlighted ? SpyTheme.accent.opacity(0.55) : Color.clear, radius: highlighted ? 10 : 0)
        .onAppear {
            guard highlighted, !reduceMotion, !pulsing else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.isHuman ? "Você" : player.name)
    }
}

/// Três bolinhas que pulsam em sequência. Com "Reduzir movimento" ligado, ficam estáticas.
private struct SpyTypingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(SpyTheme.accent)
                        .frame(width: 9, height: 9)
                        .opacity(dotOpacity(index, time))
                        .scaleEffect(dotScale(index, time))
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// Onda senoidal de 0 a 1, defasada para cada bolinha.
    private func wave(_ index: Int, _ time: TimeInterval) -> Double {
        (sin(time * 5 - Double(index) * 0.9) + 1) / 2
    }

    private func dotOpacity(_ index: Int, _ time: TimeInterval) -> Double {
        reduceMotion ? 0.8 : 0.3 + 0.7 * wave(index, time)
    }

    private func dotScale(_ index: Int, _ time: TimeInterval) -> CGFloat {
        reduceMotion ? 1 : CGFloat(0.8 + 0.2 * wave(index, time))
    }
}

/// Barra de votos: cresce quando aparece, com atraso por jogador, na cor da personalidade.
private struct SpyVoteBar: View {
    let name: String
    let count: Int
    let total: Int
    let delay: Double
    let barColor: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filled = false

    private var fraction: CGFloat {
        guard filled else { return 0 }
        return CGFloat(count) / CGFloat(max(total, 1))
    }

    private var label: String {
        let noun = count == 1 ? "voto" : "votos"
        return "\(name): \(count) \(noun)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(name)
                    .font(.subheadline.weight(.bold))
                Spacer(minLength: 8)
                Text("\(count)")
                    .font(SpyTheme.number)
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(barColor.gradient)
                        .frame(width: geo.size.width * fraction)
                }
            }
            .frame(height: 14)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.8).delay(delay)) {
                filled = true
            }
        }
    }
}

/// Revelação do espião: avatar grande entrando com mola, rótulo "ERA O ESPIÃO" e nome.
private struct SpyRevealBadge: View {
    let player: SpyPlayer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        VStack(spacing: 12) {
            Text("ERA O ESPIÃO")
                .font(.headline.weight(.black))
                .foregroundStyle(DesignSystem.Palette.onBright)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(SpyTheme.danger, in: Capsule())
            SpyAvatar(player: player, size: 96, highlighted: true)
                .accessibilityHidden(true)
                .scaleEffect(shown ? 1 : 0.4)
                .opacity(shown ? 1 : 0)
            Text(player.name)
                .font(.system(.title, design: .rounded, weight: .black))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .onAppear {
            guard !shown else { return }
            if reduceMotion {
                shown = true
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.25)) {
                    shown = true
                }
            }
        }
    }
}

/// Selo do resultado: entra com mola sobre um halo da cor do desfecho. Sem movimento com "Reduzir movimento".
private struct SpyResultSeal: View {
    let symbol: String
    let accent: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        ZStack {
            Circle()
                .fill(accent.opacity(0.35))
                .frame(width: 120, height: 120)
                .blur(radius: 26)
            Image(systemName: symbol)
                .font(.system(size: 44))
                .foregroundStyle(accent)
        }
        .frame(height: 96)
        .scaleEffect(shown ? 1 : 0.4)
        .opacity(shown ? 1 : 0)
        .accessibilityHidden(true)
        .onAppear {
            guard !shown else { return }
            if reduceMotion {
                shown = true
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.1)) {
                    shown = true
                }
            }
        }
    }
}

// MARK: - Auxiliar de prazo

/// Espera `work` por no máximo `seconds`. Passado o prazo devolve nil e quem chamou usa a fala de reserva.
/// O trabalho que sobrar continua, mas o resultado dele é descartado.
@MainActor
private func withDeadline<T>(_ seconds: Double, _ work: @escaping @MainActor () async -> T?) async -> T? {
    await withCheckedContinuation { (continuation: CheckedContinuation<T?, Never>) in
        var finished = false
        let finish: @MainActor (T?) -> Void = { value in
            guard !finished else { return }
            finished = true
            continuation.resume(returning: value)
        }
        Task { @MainActor in
            finish(await work())
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            finish(nil)
        }
    }
}
