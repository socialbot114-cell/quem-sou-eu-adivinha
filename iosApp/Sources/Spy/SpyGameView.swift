import Combine
import Foundation
import SwiftUI
import UIKit

@MainActor
struct SpyGameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private enum Phase: Hashable {
        case setup, reveal, clues, interrogation, defense, vote, tally, guess, result
    }

    /// Etapas do interrogatório entre a rodada 1 e a 2.
    private enum InterroStep: Equatable {
        case askingBot, replying, free, busy, finished
    }

    /// Etapas da defesa: bots falam em ordem; quando o humano é acusado, a fila para na vez dele.
    private enum DefenseStep: Equatable {
        case running, humanTurn, finished
    }

    /// Prazo para a IA responder. Passado isso, vale a fala de reserva do engine.
    private static let aiDeadline: Double = 4
    /// Âncoras no topo e no fim da tela: a rolagem desce até o fim quando surge fala nova.
    private static let feedTopID = "spy.feed.top"
    private static let feedEndID = "spy.feed.end"
    /// Limite de letras da pista digitada e da defesa.
    private static let maxDraftLength = 120

    @State private var botCount = 4
    @State private var game: SpyGame?
    /// Assina as mudanças do engine: cada publicação sobe este contador e a tela desenha de novo.
    @State private var gameWatch: AnyCancellable?
    @State private var gameTick = 0
    @State private var phase = Phase.setup
    @State private var round = 1
    @State private var turnIndex = 0
    @State private var options: [SpyClueOption] = []
    @State private var votes: [Int: Int] = [:]
    /// Sobe a cada voto registrado; dispara a vibração do voto.
    @State private var voteTick = 0
    @State private var outcome: SpyOutcome?
    @State private var cardHidden = true
    @State private var cluesDone = false
    @State private var suspects: Set<Int> = []
    @State private var showRules = false
    @State private var showExitConfirm = false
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
    /// Vez do humano de digitar (ou tocar) uma pista. Só fica verdadeiro com a mesa esperando por ele.
    @State private var awaitingHuman = false
    /// Texto que o humano está digitando na barra de baixo (pista ou defesa).
    @State private var draft = ""
    /// Sugestões de pista expandidas (padrão) ou recolhidas.
    @State private var showSuggestions = true
    @FocusState private var composerFocused: Bool
    /// Quem está na mira, em ordem de suspeita, e a etapa da defesa.
    @State private var defenders: [Int] = []
    @State private var defenseStep = DefenseStep.finished
    @State private var defenseIndex = 0
    /// Bot que está com as bolinhas na defesa.
    @State private var defendingID: Int?
    /// Quem já terminou de falar na defesa (a frase aparece depois das bolinhas).
    @State private var revealedDefenses: Set<Int> = []
    /// Defesa escrita pelo humano, para mostrar mesmo se o engine não a devolver.
    @State private var humanDefense = ""
    /// Sobe quando a vez de defesa do humano começa; dispara a vibração de aviso.
    @State private var defenseTick = 0
    /// Verdadeiro enquanto a IA redige as defesas (os bots da defesa mostram as bolinhas até lá).
    @State private var preparingDefenses = false
    /// Modo da partida na preparação; "Contra bots" é o padrão.
    @State private var mode = SpyPlayMode.bots
    /// Partida do modo "Passa o celular": os nomes ficam no lobby; o resto é sorteado ao começar.
    @StateObject private var passGame = SpyPassPlayGame()
    @State private var showPassPlay = false
    @AppStorage("spy.difficulty") private var difficultyRaw = SpyDifficulty.normal.rawValue
    @AppStorage("spy.games") private var gamesPlayed = 0
    @AppStorage("spy.winsAgent") private var winsAgent = 0
    @AppStorage("spy.winsSpy") private var winsSpy = 0

    private var difficulty: SpyDifficulty { SpyDifficulty(rawValue: difficultyRaw) ?? .normal }

    /// Com o humano como impostor, o fundo ganha um leve tom coral.
    private var spyTinted: Bool { game?.humanIsSpy ?? false }

    /// Bot falando (bolinhas ou revelação): o humano espera, então não pode agir.
    private var botBusy: Bool { typingSpeakerID != nil || revealID != nil }

    /// Partida em andamento: sair pede confirmação e a folha não fecha com o arrastar.
    private var isMidGame: Bool { phase != .setup && phase != .result }

    /// A barra de progresso da rodada fica fixa no topo enquanto ela acontece.
    private var showsRoundBar: Bool { phase == .clues || phase == .interrogation }

    /// Quando isso muda, a tela desce até a fala mais nova. `gameTick` entra para a tela ler a mudança do engine.
    private var feedSignature: [Int] {
        [game?.clues.count ?? 0, revealCount, typingSpeakerID ?? -1, options.count, replyChoices.count, gameTick]
    }

    /// Quantas falas o humano já publicou (dispara a vibração de envio).
    private var humanSpeakCount: Int {
        game?.clues.filter { $0.playerID == 0 }.count ?? 0
    }

    /// Quem está com a palavra: o bot que digita ou, na rodada, quem tem a vez.
    private var speakingID: Int? {
        if let id = typingSpeakerID { return id }
        return phase == .clues ? currentPlayer?.id : nil
    }

    /// Vale para o resultado: vitória do humano vibra como sucesso, derrota como erro.
    private var humanWon: Bool {
        guard let game, let outcome else { return false }
        return game.humanIsSpy ? !outcome.agentsWin : outcome.agentsWin
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SpyBackground(tinted: spyTinted)
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Color.clear.frame(height: 1).id(Self.feedTopID)
                            content
                                .id(phase)
                                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                            Color.clear.frame(height: 1).id(Self.feedEndID)
                        }
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: phase)
                        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if let game, showsRoundBar {
                            VStack(spacing: 0) {
                                roundBar(game)
                                suspicionStrip(game)
                            }
                        }
                    }
                    // Composer fixo embaixo: o humano digita a pista (ou a defesa) como numa conversa.
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        bottomComposer
                    }
                    .onChange(of: feedSignature) { _, _ in
                        // Durante a revelação letra por letra a rolagem não anima, para não brigar com ela mesma.
                        scrollToEnd(proxy, animated: revealID == nil)
                    }
                    .onChange(of: phase) { _, newPhase in
                        if newPhase == .setup || newPhase == .reveal || newPhase == .defense || newPhase == .result {
                            scrollToTop(proxy)
                        }
                    }
                }
            }
            // Os gatilhos ficam fora do conteúdo que troca de fase: assim a vibração dispara mesmo na tela recém-criada.
            .sensoryFeedback(humanWon ? .success : .warning, trigger: outcome)
            .sensoryFeedback(.impact(weight: .heavy), trigger: voteTick)
            .sensoryFeedback(.impact(weight: .light), trigger: humanSpeakCount)
            .sensoryFeedback(.warning, trigger: defenseTick)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: spyTinted)
            .navigationTitle("Quem é o Impostor?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SpyTheme.nightTop, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") { requestExit() }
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
            .confirmationDialog("Sair da partida?", isPresented: $showExitConfirm, titleVisibility: .visible) {
                Button("Sair e perder a partida", role: .destructive) { leave() }
                Button("Continuar jogando", role: .cancel) {}
            } message: {
                Text("A partida atual será perdida.")
            }
            .interactiveDismissDisabled(isMidGame)
            .fullScreenCover(isPresented: $showPassPlay) {
                SpyPassPlayView(game: passGame)
            }
        }
        // O modo é sempre escuro: o fundo noir e os textos claros ficam legíveis nos dois temas do aparelho.
        .preferredColorScheme(.dark)
        .onDisappear { flow?.cancel() }
        .spyKeepsScreenAwake()
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .setup: setup
        case .reveal: reveal
        case .clues: clues
        case .interrogation: interrogation
        case .defense: defense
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

    /// Sair no meio da partida pede confirmação; antes de começar ou no resultado, sai direto.
    private func requestExit() {
        if isMidGame {
            showExitConfirm = true
        } else {
            leave()
        }
    }

    /// Cancela o fluxo dos bots e fecha, para nada rodar depois que a tela sumir.
    private func leave() {
        flow?.cancel()
        dismiss()
    }

    /// Desce a tela até a fala mais nova (com animação, a não ser que "Reduzir movimento" esteja ligado).
    private func scrollToEnd(_ proxy: ScrollViewProxy, animated: Bool) {
        if reduceMotion || !animated {
            proxy.scrollTo(Self.feedEndID, anchor: .bottom)
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(Self.feedEndID, anchor: .bottom)
            }
        }
    }

    /// Volta ao topo quando uma tela nova começa (preparação, carta, resultado).
    private func scrollToTop(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo(Self.feedTopID, anchor: .top)
        } else {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo(Self.feedTopID, anchor: .top)
            }
        }
    }

    // MARK: Preparação

    private var setup: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Novo desafio", systemImage: "eye.slash.fill")
                    .font(SpyTheme.eyebrow)
                    .foregroundStyle(SpyTheme.accent)
                if GameAI.shared.isAvailable {
                    aiBadge
                }
                Text("Todos sabem onde estão, menos o impostor.")
                    .font(.system(.title, design: .rounded, weight: .black))
                    .accessibilityAddTraits(.isHeader)
                Text(mode == .bots
                     ? "Cada jogador dá uma pista por rodada. Seja sutil: pista óbvia entrega o local ao impostor, pista vaga faz você parecer o impostor. No fim, todos votam."
                     : "Passem o celular em volta da mesa. Cada um vê o próprio papel em segredo e, no fim, o grupo vota.")
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            .spyCard()

            SpyModeSegmented(selection: $mode)

            if mode == .bots {
                botsSetup
            } else {
                SpyPassLobbyForm(game: passGame) {
                    passGame.startSession()
                    showPassPlay = true
                }
            }
        }
    }

    /// Preparação do modo contra bots: quantos bots, dificuldade e o botão de distribuir.
    private var botsSetup: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Quantos bots na mesa?").font(.headline)
                Stepper("\(botCount) bots", value: $botCount, in: 3...6)
                    .tint(SpyTheme.accent)
                Text("Partida offline: você joga com bots, sem internet.")
                    .font(.footnote)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            .spyCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Dificuldade").font(.headline)
                SpyDifficultyPicker(selection: $difficultyRaw)
                Text(difficulty.summary)
                    .font(.footnote)
                    .foregroundStyle(SpyTheme.textSecondary)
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
            .buttonStyle(DSPrimaryButtonStyle())
        }
    }

    /// Selo discreto: a partida usa a IA do próprio aparelho para escolher pistas e falas.
    private var aiBadge: some View {
        Label("IA no aparelho", systemImage: "sparkles")
            .font(.caption2.weight(.bold))
            .foregroundStyle(SpyTheme.violetText)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(SpyTheme.violet.opacity(0.22), in: Capsule())
            .accessibilityLabel("Inteligência artificial ativa neste aparelho")
    }

    private var statTiles: some View {
        HStack(spacing: 10) {
            statTile("\(gamesPlayed)", "partidas")
            statTile("\(winsAgent)", "vitórias como agente")
            statTile("\(winsSpy)", "vitórias como impostor")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(SpyTheme.number)
                .foregroundStyle(SpyTheme.accent)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(SpyTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 6)
        .background(SpyTheme.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func start() {
        flow?.cancel()
        let fresh = SpyGame(botCount: botCount, difficulty: difficulty)
        game = fresh
        gameWatch = fresh.objectWillChange.sink { _ in touchGame() }
        suspects = []
        round = 1
        turnIndex = 0
        votes = [:]
        outcome = nil
        cardHidden = true
        cluesDone = false
        options = []
        awaitingHuman = false
        draft = ""
        defenders = []
        defenseStep = .finished
        defenseIndex = 0
        defendingID = nil
        revealedDefenses = []
        humanDefense = ""
        preparingDefenses = false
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

    /// Mesma carta do modo "Passa o celular": o verso é igual para todos os papéis, sem cor que denuncie o impostor.
    @ViewBuilder private var reveal: some View {
        if let game {
            VStack(spacing: 16) {
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { cardHidden.toggle() }
                } label: {
                    SpySecretCardSurface(
                        revealed: !cardHidden,
                        isImpostor: game.humanIsSpy,
                        location: game.location,
                        backCaption: "Toque para ver sua carta"
                    )
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact(weight: .medium), trigger: cardHidden)
                .accessibilityLabel(cardHidden ? "Carta virada. Toque para ver." : (game.humanIsSpy ? "Você é o impostor" : "Local: \(game.location.name)"))
                .accessibilityHint(cardHidden ? "Vira a carta para ver seu papel" : "")

                Button {
                    cardHidden = true
                    phase = .clues
                    advanceTurn()
                } label: {
                    Text("Começar as pistas")
                }
                .buttonStyle(DSPrimaryButtonStyle())
            }
            .onChange(of: scenePhase) { _, newPhase in
                // Em segundo plano, a carta volta a ficar virada.
                if newPhase != .active { cardHidden = true }
            }
        }
    }

    // MARK: Pistas

    private var currentPlayer: SpyPlayer? {
        guard let game, turnIndex < game.players.count else { return nil }
        return game.players[turnIndex]
    }

    @ViewBuilder private var clues: some View {
        if let game {
            cardPeek(game)
            feed(game)
            if game.humanIsSpy {
                Button {
                    phase = .guess
                } label: {
                    Label("Revelar e chutar o local", systemImage: "eye.fill")
                }
                .buttonStyle(DSGhostButtonStyle())
                .disabled(botBusy)
            }
        }
    }

    /// Barra fixa no topo: rodada, turno atual e progresso da partida inteira.
    private func roundBar(_ game: SpyGame) -> some View {
        let count = game.players.count
        let total = SpyGame.rounds * count
        let done = min((round - 1) * count + turnIndex, total)
        let detail = phase == .interrogation ? "Fim da rodada" : "Turno \(min(turnIndex + 1, count)) de \(count)"
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Rodada \(round) de \(SpyGame.rounds)")
                    .font(.subheadline.weight(.heavy))
                Spacer(minLength: 8)
                Text(detail)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .tint(SpyTheme.accent)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(SpyTheme.nightTop.opacity(0.94))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rodada \(round) de \(SpyGame.rounds). \(detail)")
        .accessibilityValue("\(done) de \(total) turnos da partida")
    }

    /// Quem está falando agora e por que os botões estão travados (ex.: "Aguarde, Bia está digitando…").
    private func busyText(_ game: SpyGame) -> String? {
        if let id = typingSpeakerID {
            return "Aguarde, \(game.player(id).name) está digitando…"
        }
        if let id = revealID, let clue = game.clues.first(where: { $0.id == id }) {
            return "Aguarde, \(game.player(clue.playerID).name) está falando…"
        }
        return nil
    }

    // MARK: Composer (conversa por digitação)

    /// Texto digitado, sem espaços nas pontas.
    private var draftText: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Validação ao vivo da pista digitada. Campo vazio não mostra erro e não envia.
    private func clueCheck(_ game: SpyGame) -> SpyClueCheck {
        draftText.isEmpty ? .tooShort : game.validateUserClue(draftText)
    }

    /// Mensagem sob o campo para cada problema da pista; nil quando a pista está pronta.
    private static func clueIssue(_ check: SpyClueCheck) -> String? {
        switch check {
        case .ok: return nil
        case .tooShort: return "Muito curta"
        case .mentionsLocation: return "Não cite o local"
        case .duplicate: return "Já usaram essa"
        }
    }

    /// Barra de baixo das pistas: a vez do humano (campo ativo) ou quem está falando (campo travado).
    private func clueComposer(_ game: SpyGame) -> some View {
        let check = clueCheck(game)
        let canSend = awaitingHuman && !botBusy && !draftText.isEmpty && check == .ok
        let issue = draftText.isEmpty ? nil : Self.clueIssue(check)
        return composerShell {
            HStack(alignment: .center, spacing: 8) {
                if awaitingHuman {
                    Text("Sua vez: escolha uma pista")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(SpyTheme.text)
                        .accessibilityAddTraits(.isHeader)
                } else {
                    Text(busyText(game) ?? "Aguarde a sua vez…")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SpyTheme.textSecondary)
                }
                Spacer(minLength: 8)
                if awaitingHuman, !options.isEmpty {
                    suggestionsToggle
                }
            }
            if awaitingHuman, let hint = game.userClueDraftHint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            if awaitingHuman, showSuggestions, !options.isEmpty {
                suggestionChips
            }
            inputRow(
                placeholder: awaitingHuman ? "Escreva sua pista" : "Aguarde…",
                enabled: awaitingHuman && !botBusy,
                canSend: canSend,
                sendLabel: "Enviar pista"
            ) {
                sendDraft(game)
            }
            if let issue {
                Text(issue)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SpyTheme.danger)
                    .accessibilityLabel(issue)
            }
        }
    }

    /// Recolhe ou expande a fileira de sugestões (começa expandida).
    private var suggestionsToggle: some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                showSuggestions.toggle()
            }
        } label: {
            Label("Sugestões", systemImage: showSuggestions ? "chevron.down" : "chevron.right")
                .font(.caption.weight(.heavy))
                .foregroundStyle(SpyTheme.accent)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityHint(showSuggestions ? "Esconde as sugestões de pista" : "Mostra as sugestões de pista")
    }

    /// Fileira horizontal de pistas prontas: tocar uma envia a pista como se fosse digitada.
    private var suggestionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 8) {
                ForEach(options) { option in
                    Button {
                        give(option.text)
                    } label: {
                        suggestionChip(option)
                    }
                    .buttonStyle(SpyAnswerButtonStyle())
                    .disabled(botBusy)
                    .accessibilityHint(option.hint ?? "")
                }
            }
            .padding(.vertical, 2)
        }
        // Altura do conteúdo, para a fileira não crescer além das chips dentro da barra de baixo.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func suggestionChip(_ option: SpyClueOption) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("“\(option.text)”")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(SpyTheme.text)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            if let hint = option.hint {
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
        }
        .frame(maxWidth: 240, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(SpyTheme.accent.opacity(0.45), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Campo de texto com botão de enviar. Enter envia; o botão só fica ativo com o texto aprovado.
    private func inputRow(
        placeholder: String,
        enabled: Bool,
        canSend: Bool,
        sendLabel: String,
        onSend: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .center, spacing: 8) {
            TextField("", text: $draft)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundStyle(SpyTheme.text)
                .focused($composerFocused)
                .disabled(!enabled)
                .submitLabel(.send)
                .onSubmit {
                    if canSend { onSend() }
                }
                .onChange(of: draft) { _, value in
                    if value.count > Self.maxDraftLength {
                        draft = String(value.prefix(Self.maxDraftLength))
                    }
                }
                .overlay(alignment: .leading) {
                    if draft.isEmpty {
                        Text(placeholder)
                            .font(.body)
                            .foregroundStyle(SpyTheme.textSecondary)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(placeholder)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white.opacity(enabled ? 0.12 : 0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.body.weight(.heavy))
                    .foregroundStyle(canSend ? DS.Color.textOnLime : SpyTheme.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(canSend ? SpyTheme.accent : Color.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .accessibilityLabel(sendLabel)
        }
    }

    /// Moldura comum das barras de digitação: material fino, colado na borda de baixo.
    private func composerShell<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
    }

    /// O que aparece na barra de baixo em cada etapa que pede texto.
    @ViewBuilder private var bottomComposer: some View {
        if let game {
            switch phase {
            case .clues:
                clueComposer(game)
            case .defense where defenders.contains(0) && defenseStep != .finished:
                defenseComposer(game)
            default:
                EmptyView()
            }
        }
    }

    private func clueOptionLabel(_ option: SpyClueOption) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("“\(option.text)”")
                .font(.body.weight(.semibold))
                .foregroundStyle(SpyTheme.text)
            if let hint = option.hint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(SpyTheme.accent.opacity(0.45), lineWidth: 1))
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
                    .foregroundStyle(SpyTheme.textSecondary)
                    .padding(.leading, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
    }

    /// Medidor de suspeita logo abaixo da barra da rodada: avatar (quem fala fica destacado) e uma barra fina
    /// com a suspeita da mesa. Tocar num avatar marca suspeita só para você.
    private func suspicionStrip(_ game: SpyGame) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(game.players) { p in
                    suspicionCell(p, game)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 8)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(SpyTheme.nightTop.opacity(0.94))
    }

    private func suspicionCell(_ p: SpyPlayer, _ game: SpyGame) -> some View {
        let speaking = speakingID == p.id
        let marked = suspects.contains(p.id)
        return VStack(spacing: 4) {
            Button {
                guard !p.isHuman else { return }
                if marked { suspects.remove(p.id) } else { suspects.insert(p.id) }
            } label: {
                avatar(p, size: 28, highlighted: speaking)
                    .overlay(alignment: .topTrailing) {
                        if marked {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(SpyTheme.danger)
                                .background(Circle().fill(Color.white))
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(playerLabel(p, speaking: speaking))
            .accessibilityHint(p.isHuman ? "" : "Toque para marcar ou desmarcar suspeita")

            SpySuspicionBar(
                name: p.isHuman ? "Você" : p.name,
                value: tableSuspicion(game, p.id)
            )
        }
        .frame(width: 44)
    }

    /// Suspeita da mesa por jogador (0 a 1), vinda do engine. Ausente conta como 0.
    private func tableSuspicion(_ game: SpyGame, _ id: Int) -> Double {
        min(max(game.suspicion[String(id)] ?? 0, 0), 1)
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
        Label(game.humanIsSpy ? "Você: impostor" : "Local: \(game.location.name)",
              systemImage: game.humanIsSpy ? "eye.slash.fill" : game.location.symbol)
            .font(.caption.weight(.bold))
            .foregroundStyle(SpyTheme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
    }

    private func transcript(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if game.clues.isEmpty {
                Text("Ninguém falou ainda.")
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            ForEach(game.clues) { clue in
                clueRow(clue, game)
                    .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: game.clues.count)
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
                    .foregroundStyle(SpyTheme.nameTint(for: player))
                SpyBubble(isHuman: player.isHuman) {
                    messageText(clue, shown: shown, finished: !revealing)
                }
            }
        }
        .padding(.leading, clue.isReaction ? 24 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(clueAccessibilityLabel(clue, player))
    }

    /// Fala para VoiceOver: quem falou, o tipo de fala e o texto (ex.: "Bia perguntou: ...").
    private func clueAccessibilityLabel(_ clue: SpyClue, _ player: SpyPlayer) -> String {
        let who = player.isHuman ? "Você" : player.name
        let verb: String
        switch clue.kind {
        case .reaction: verb = "comentou"
        case .question: verb = "perguntou"
        case .answer, .clue: verb = "disse"
        }
        return "\(who) \(verb): \(clue.text)"
    }

    /// Texto de uma fala. Durante a revelação, mostra só o começo e ainda sem a aspa de fechamento.
    @ViewBuilder private func messageText(_ clue: SpyClue, shown: String, finished: Bool) -> some View {
        switch clue.kind {
        case .reaction:
            Text(shown)
                .font(.subheadline.italic())
                .foregroundStyle(SpyTheme.textSecondary)
        case .question:
            Text(finished ? "“\(shown)”" : "“\(shown)")
                .font(.body.weight(.bold))
        case .answer, .clue:
            Text(finished ? "“\(shown)”" : "“\(shown)")
                .font(.body.weight(.medium))
        }
    }

    /// Envia a pista do humano (digitada ou sugerida). O engine registra a fala; depois um bot comenta com as bolinhas,
    /// uma pergunta pode vir, e a rodada segue. Cada passo roda uma vez por envio.
    private func give(_ text: String) {
        guard let game, awaitingHuman, !botBusy else { return }
        guard let clue = game.submitUserClue(text) else { return }
        awaitingHuman = false
        options = []
        draft = ""
        composerFocused = false
        turnIndex += 1
        flow?.cancel()
        // A dica é reescrita pela IA em paralelo: não atrasa as bolinhas dos bots.
        Task { @MainActor in
            await game.polishDraftHint()
        }
        flow = Task { @MainActor in
            await humanReactionTurn(after: clue)
            guard !Task.isCancelled else { return }
            await botQuestionTurn(about: clue.text)
            guard !Task.isCancelled else { return }
            await runTurns()
        }
    }

    /// Um bot comenta a pista que o humano acabou de dar, com o texto real (IA com a memória dele).
    /// A fala passa pelas bolinhas, como as demais.
    private func humanReactionTurn(after clue: SpyClue) async {
        guard let current = game, let plan = current.humanClueReactionPlan(for: clue) else { return }
        let text = clue.text
        _ = await botSpeaks(current.player(plan.speakerID), kind: .reaction) {
            await current.userReactionLine(plan, about: text)
        }
    }

    /// Às vezes um bot pergunta ao humano logo depois da pista dele (ver `questionAsker`). A pergunta também tem bolinhas.
    private func botQuestionTurn(about text: String) async {
        guard let current = game, let asker = current.questionAsker() else { return }
        _ = await botSpeaks(asker, kind: .question) {
            await current.botQuestionLine(from: asker, about: text)
        }
    }

    /// Enter ou o botão de enviar na barra de pistas: só envia texto aprovado pelo engine.
    private func sendDraft(_ game: SpyGame) {
        let text = draftText
        guard awaitingHuman, !botBusy, !text.isEmpty, game.validateUserClue(text) == .ok else { return }
        give(text)
    }

    /// Enter ou o botão de enviar na defesa: o engine guarda a frase e a fila de defesa retoma.
    private func sendDefense(_ game: SpyGame) {
        let text = draftText
        guard defenseStep == .humanTurn, game.validateUserDefense(text) else { return }
        draft = ""
        composerFocused = false
        humanDefense = text
        game.submitUserDefense(text)
        touchGame()
        revealedDefenses.insert(0)
        defenseStep = .running
        let resumeAt = defenseIndex + 1
        flow?.cancel()
        flow = Task { @MainActor in
            await runDefense(from: resumeAt)
        }
    }

    /// Redesenha a tela quando a partida muda. Cobre também mudanças que o engine não publica sozinho.
    private func touchGame() {
        gameTick &+= 1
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
                awaitingHuman = false
                await endRound(current)
                return
            }
            let player = current.players[turnIndex]
            if player.isHuman {
                options = current.humanOptions()
                awaitingHuman = true
                announce("Sua vez de dar uma pista.")
                return
            }
            awaitingHuman = false
            guard await botTurn(player) else { return }
            turnIndex += 1
        }
    }

    /// Fim de rodada: depois da 1 vem o interrogatório; depois da 2, o impostor bot pode se revelar,
    /// quem está na mira se defende e, por fim, começa a votação.
    private func endRound(_ current: SpyGame) async {
        if round < SpyGame.rounds {
            await runInterrogation()
            return
        }
        // Impostor bot confiante pode se revelar antes da votação.
        if !current.humanIsSpy, let guess = current.bestGuess(excluding: current.spyID),
           current.spokenClues.filter({ $0.playerID != current.spyID })
            .reduce(0, { $0 + SpyGame.score($1.text, guess) }) >= current.difficulty.revealThreshold {
            finish(.spyGuessed(right: guess == current.location))
            return
        }
        cluesDone = true
        guard phase == .clues else { return }
        let accused = defenderIDs(current)
        guard !accused.isEmpty else {
            phase = .vote
            announce("Hora da votação. Escolha quem você acha que é o impostor.")
            return
        }
        defenders = accused
        defendingID = nil
        revealedDefenses = []
        humanDefense = ""
        defenseStep = .running
        preparingDefenses = true
        phase = .defense
        announce("Hora da defesa. Quem está na mira se explica antes da votação.")
        // A IA redige as defesas antes da primeira bolinha (um pedido por bot, em paralelo, com prazo de 4 s cada).
        await current.prepareDefenses()
        preparingDefenses = false
        guard !Task.isCancelled, phase == .defense else { return }
        await runDefense(from: 0)
    }

    /// Quem se defende antes da votação: o mais suspeito da mesa e, se também passar de 60%, o segundo.
    /// Sem suspeita registrada (zero em tudo), ninguém se defende.
    private func defenderIDs(_ game: SpyGame) -> [Int] {
        let ranked = game.players
            .map { (id: $0.id, level: tableSuspicion(game, $0.id)) }
            .sorted { $0.level > $1.level }
        guard (ranked.first?.level ?? 0) > 0 else { return [] }
        return ranked.prefix(2).enumerated().compactMap { (index, item) -> Int? in
            (index == 0 || item.level >= 0.6) ? item.id : nil
        }
    }

    /// Defesa em ordem: cada bot mostra as bolinhas e depois a frase. Na vez do humano, a fila para
    /// até ele escrever (ver `sendDefense`). Ao fim, a votação começa sozinha.
    private func runDefense(from start: Int) async {
        guard let current = game else { return }
        var index = start
        while index < defenders.count {
            guard !Task.isCancelled else { return }
            let id = defenders[index]
            if current.player(id).isHuman {
                defenseIndex = index
                defenseStep = .humanTurn
                defenseTick += 1
                announce("Você foi apontado. Escreva sua defesa.")
                return
            }
            defendingID = id
            let text = current.accusedDefenses[String(id)] ?? Self.fallbackDefense(for: id)
            let wait = reduceMotion ? 0.4 : Self.typingDelay(for: text)
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            guard !Task.isCancelled else { return }
            defendingID = nil
            revealedDefenses.insert(id)
            index += 1
        }
        guard !Task.isCancelled else { return }
        defenseStep = .finished
        // Tempo de ler as defesas antes da votação.
        try? await Task.sleep(nanoseconds: 1_600_000_000)
        guard !Task.isCancelled, phase == .defense else { return }
        cluesDone = true
        phase = .vote
        announce("Hora da votação. Escolha quem você acha que é o impostor.")
    }

    /// Defesa de reserva, usada quando o engine ainda não preencheu a frase do bot.
    private static func fallbackDefense(for id: Int) -> String {
        let lines = [
            "Não sou o impostor. Olhem as outras pistas também.",
            "Minha pista foi honesta. Acho que estão me confundindo.",
            "Se eu fosse o impostor, teria sido mais vago, né?",
            "A votação está apressada. Vamos pensar com calma.",
        ]
        return lines[id % lines.count]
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
        touchGame()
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
        guard interroStep == .replying, !botBusy else { return }
        game?.say(option.text, by: 0, kind: .clue)
        touchGame()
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
        touchGame()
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
                .foregroundStyle(SpyTheme.textSecondary)
            cardPeek(game)
        }
    }

    @ViewBuilder private func interrogationPanel(_ game: SpyGame) -> some View {
        switch interroStep {
        case .askingBot:
            waitingNote(busyText(game) ?? "Aguarde, um bot está preparando a pergunta…")
        case .replying:
            replyCard
        case .free:
            askCard(game)
        case .busy:
            waitingNote(busyText(game) ?? "Aguarde a resposta…")
        case .finished:
            Button {
                startNextRound()
            } label: {
                Text("Seguir para a rodada \(round + 1)")
            }
            .buttonStyle(DSPrimaryButtonStyle())
        }
    }

    /// Aviso de espera: explica por que os botões estão travados.
    private func waitingNote(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            ProgressView()
                .tint(SpyTheme.accent)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(SpyTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .spyCard()
        .accessibilityElement(children: .combine)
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
                .buttonStyle(SpyAnswerButtonStyle())
                .disabled(botBusy)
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
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            targetChips(game)
            ForEach(SpyCatalog.suggestedQuestions, id: \.self) { question in
                Button {
                    askBot(question)
                } label: {
                    Text("“\(question)”")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(SpyTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(SpyTheme.accent.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(SpyAnswerButtonStyle())
                .disabled(targetBotID == nil)
            }
            if GameAI.shared.isAvailable {
                freeQuestionField
            }
            Button {
                interroStep = .finished
            } label: {
                Text("Pular interrogatório")
            }
            .buttonStyle(DSGhostButtonStyle())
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
            .padding(.vertical, 2)
        }
    }

    private func targetChip(_ bot: SpyPlayer) -> some View {
        let selected = targetBotID == bot.id
        return Button {
            targetBotID = bot.id
        } label: {
            Text(bot.name)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(selected ? DesignSystem.Palette.onBright : SpyTheme.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(selected ? SpyTheme.accent : Color.white.opacity(0.12), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(selected ? 0 : 0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Perguntar para \(bot.name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Campo de pergunta livre; só aparece com a IA no aparelho. Limite de 120 letras.
    private var freeQuestionField: some View {
        HStack(spacing: 8) {
            TextField("", text: $freeQuestion)
                .textFieldStyle(.plain)
                .foregroundStyle(SpyTheme.text)
                .overlay(alignment: .leading) {
                    if freeQuestion.isEmpty {
                        Text("Pergunte o que quiser")
                            .foregroundStyle(SpyTheme.textSecondary)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .submitLabel(.send)
                .onSubmit { askBot(freeQuestion) }
                .accessibilityLabel("Pergunta livre para o bot escolhido")
                .onChange(of: freeQuestion) { _, value in
                    if value.count > 120 {
                        freeQuestion = String(value.prefix(120))
                    }
                }
                .padding(12)
                .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Button {
                askBot(freeQuestion)
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(DesignSystem.Palette.onBright)
                    .frame(width: 48, height: 48)
                    .background(SpyTheme.accent, in: Circle())
                    .opacity(canSendFreeQuestion ? 1 : 0.4)
            }
            .buttonStyle(.plain)
            .disabled(!canSendFreeQuestion)
            .accessibilityLabel("Enviar pergunta")
        }
    }

    private var canSendFreeQuestion: Bool {
        targetBotID != nil && !freeQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: Defesa

    /// Antes da votação: quem está na mira se explica. Bots falam com bolinhas; se o humano foi apontado,
    /// a barra de baixo pede a defesa dele. Sem ação do humano, a votação começa sozinha.
    @ViewBuilder private var defense: some View {
        if let game {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    DSMicroLabel("Defesa")
                    Text("Hora da defesa")
                        .font(SpyTheme.title)
                        .accessibilityAddTraits(.isHeader)
                    Text("Quem está na mira se explica antes da votação.")
                        .font(.subheadline)
                        .foregroundStyle(SpyTheme.textSecondary)
                }
                ForEach(defenders, id: \.self) { id in
                    defenseCard(game, id)
                }
            }
            .spyCard()
        }
    }

    private func defenseCard(_ game: SpyGame, _ id: Int) -> some View {
        let player = game.player(id)
        let waitingForHuman = player.isHuman && defenseStep == .humanTurn
        // Enquanto a IA prepara as defesas, os bots da mira mostram as bolinhas.
        let speaking = defendingID == id || (preparingDefenses && !player.isHuman)
        return HStack(alignment: .top, spacing: 10) {
            avatar(player, size: 36, highlighted: speaking || waitingForHuman)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(player.isHuman ? "Você" : player.name)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(SpyTheme.nameTint(for: player))
                    Text("Na mira")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(SpyTheme.danger)
                }
                if let statement = defenseStatement(game, id) {
                    SpyBubble(isHuman: player.isHuman) {
                        Text("“\(statement)”")
                            .font(.body.weight(.medium))
                            .foregroundStyle(SpyTheme.text)
                    }
                } else if speaking {
                    SpyBubble(isHuman: false) {
                        SpyTypingDots()
                    }
                } else {
                    Text(waitingForHuman ? "Escreva sua defesa abaixo." : "Aguardando…")
                        .font(.footnote)
                        .foregroundStyle(SpyTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Frase de defesa de um jogador, só depois que ele terminou de falar. O engine tem prioridade.
    private func defenseStatement(_ game: SpyGame, _ id: Int) -> String? {
        guard revealedDefenses.contains(id) else { return nil }
        if let written = game.accusedDefenses[String(id)] { return written }
        return game.player(id).isHuman ? humanDefense : Self.fallbackDefense(for: id)
    }

    /// Barra de baixo da defesa: campo ativo só na vez do humano; enquanto um bot fala, mostra quem é.
    private func defenseComposer(_ game: SpyGame) -> some View {
        let canSend = defenseStep == .humanTurn && game.validateUserDefense(draftText)
        return composerShell {
            Text(defenseStatus(game))
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(defenseStep == .humanTurn ? SpyTheme.text : SpyTheme.textSecondary)
                .accessibilityAddTraits(.isHeader)
            if defenseStep == .humanTurn {
                Text("Uma frase. Não cite o local.")
                    .font(.caption)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
            inputRow(
                placeholder: defenseStep == .humanTurn ? "Escreva sua defesa" : "Aguarde…",
                enabled: defenseStep == .humanTurn,
                canSend: canSend,
                sendLabel: "Enviar defesa"
            ) {
                sendDefense(game)
            }
        }
    }

    private func defenseStatus(_ game: SpyGame) -> String {
        if defenseStep == .humanTurn { return "Sua vez de se defender" }
        if preparingDefenses { return "Preparando as defesas…" }
        if let id = defendingID { return "Aguarde, \(game.player(id).name) está se defendendo…" }
        return "Aguarde a defesa…"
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
                .buttonStyle(DSGhostButtonStyle())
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
                    .foregroundStyle(SpyTheme.textSecondary)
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
                    .foregroundStyle(SpyTheme.nameTint(for: player))
            }
            ForEach(game.clues(of: player.id)) { clue in
                Text("“\(clue.text)”")
                    .font(.footnote)
                    .foregroundStyle(SpyTheme.textSecondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func voteCard(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quem é o Impostor?")
                .font(SpyTheme.title)
                .accessibilityAddTraits(.isHeader)
            Text("Vote em quem você acha que não sabe o local.")
                .font(.subheadline)
                .foregroundStyle(SpyTheme.textSecondary)
            ForEach(game.bots) { player in
                Button {
                    castVotes(human: player.id)
                } label: {
                    voteOption(player)
                }
                .buttonStyle(SpyAnswerButtonStyle())
                .accessibilityLabel("Acusar \(player.name)\(suspectNote(player.id))")
                .accessibilityHint("Vota nele como impostor")
            }
        }
        .spyCard()
    }

    /// Cartão de voto: tocar acusa. Marcado como suspeito ganha borda e fundo carmim.
    private func voteOption(_ player: SpyPlayer) -> some View {
        let marked = suspects.contains(player.id)
        return HStack(spacing: 12) {
            avatar(player, size: 40)
            Text("Acusar \(player.name)")
                .font(.headline)
                .foregroundStyle(SpyTheme.text)
            Spacer(minLength: 8)
            if marked {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(SpyTheme.danger)
                    .accessibilityHidden(true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(marked ? SpyTheme.danger.opacity(0.22) : Color.white.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(marked ? SpyTheme.danger.opacity(0.75) : Color.white.opacity(0.18), lineWidth: 1.5)
        )
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: marked)
    }

    /// Registra os votos e vai para a apuração (contagem 3-2-1 e barras); o resultado sai no fim.
    private func castVotes(human target: Int) {
        guard let game, outcome == nil else { return }
        var all: [Int: Int] = [0: target]
        for bot in game.bots { all[bot.id] = game.botVote(bot.id) }
        votes = all
        voteTick += 1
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
                .foregroundStyle(SpyTheme.textSecondary)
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

    // MARK: Palpite do impostor humano

    @ViewBuilder private var guess: some View {
        if let game {
            VStack(alignment: .leading, spacing: 10) {
                Text("Onde vocês estão?")
                    .font(SpyTheme.title)
                    .accessibilityAddTraits(.isHeader)
                Text("Se acertar, você vence. Se errar, os agentes vencem.")
                    .font(.subheadline)
                    .foregroundStyle(SpyTheme.textSecondary)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(game.guessOptions()) { loc in
                        Button {
                            finish(.spyGuessed(right: loc == game.location))
                        } label: {
                            locationTile(loc)
                        }
                        .buttonStyle(SpyAnswerButtonStyle())
                        .accessibilityLabel("Chutar \(loc.name)")
                    }
                }
            }
            .spyCard()
            Button {
                phase = cluesDone ? .vote : .clues
            } label: {
                Text("Voltar")
            }
            .buttonStyle(DSGhostButtonStyle())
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
        .foregroundStyle(SpyTheme.text)
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
    }

    // MARK: Resultado

    private func finish(_ result: SpyOutcome) {
        guard outcome == nil, let game else { return }
        // Para o fluxo dos bots: nenhuma fala nova entra depois do resultado.
        flow?.cancel()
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
            .background(alignment: .top) {
                SpyResultGlow(tint: outcome.agentsWin ? DS.Color.accentLime : DS.Color.accentCoral)
            }
            .overlay {
                if outcome.agentsWin && !reduceMotion {
                    SpyConfettiView()
                }
            }

            statTiles
            Button {
                start()
            } label: {
                Text("Jogar de novo")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            Button {
                leave()
            } label: {
                Text("Sair")
            }
            .buttonStyle(DSGhostButtonStyle())
        }
    }

    /// Cabeçalho do resultado: micro-label, selo de status, título do desfecho e a explicação.
    private func resultHeader(_ game: SpyGame, _ outcome: SpyOutcome) -> some View {
        VStack(spacing: 8) {
            DSMicroLabel("Resultado da rodada")
            Text(humanWon ? "Você venceu" : "Você perdeu")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(DS.Color.textOnLime)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(humanWon ? DS.Color.accentLime : DS.Color.accentCoral, in: Capsule())
            Text(outcome.agentsWin ? "Agentes venceram!" : "O impostor venceu!")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(explanation(outcome, game))
                .font(.body)
                .foregroundStyle(SpyTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func locationReveal(_ game: SpyGame) -> some View {
        VStack(spacing: 8) {
            Text("O local era")
                .font(.caption.weight(.bold))
                .foregroundStyle(SpyTheme.textSecondary)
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
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                .foregroundStyle(SpyTheme.textSecondary)
            clueLegend
            ForEach(game.players) { player in
                playerClueBlock(player, game)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var clueLegend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                legendItem("checkmark.circle.fill", .green, "combina com o local")
                legendItem("xmark.circle.fill", .red, "não combina")
            }
            VStack(alignment: .leading, spacing: 6) {
                legendItem("checkmark.circle.fill", .green, "combina com o local")
                legendItem("xmark.circle.fill", .red, "não combina")
            }
        }
        .font(.caption)
    }

    private func legendItem(_ icon: String, _ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(text)
                .foregroundStyle(SpyTheme.textSecondary)
        }
    }

    private func playerClueBlock(_ player: SpyPlayer, _ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                avatar(player, size: 30)
                    .accessibilityHidden(true)
                Text(player.name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SpyTheme.nameTint(for: player))
            }
            ForEach(game.clues(of: player.id)) { clue in
                clueCheckRow(clue.text, matches: matchesLocation(clue.text, game.location))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func clueCheckRow(_ text: String, matches: Bool) -> some View {
        let state = matches ? "Combina com o local" : "Não combina com o local"
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: matches ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(matches ? Color.green : Color.red)
                .accessibilityHidden(true)
            Text("“\(text)”")
                .font(.footnote)
                .foregroundStyle(SpyTheme.text)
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
                        .foregroundStyle(SpyTheme.textSecondary)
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
            return "A mesa acusou \(game.player(id).name), que era agente. O impostor escapou."
        case .noMajority:
            return "Empate na votação. Ninguém foi acusado e o impostor escapou."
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
                        Text("Todos sabem onde estão, menos o impostor. Cada um dá uma pista por rodada e, no fim, a mesa vota.")
                            .font(.body)
                            .foregroundStyle(SpyTheme.textSecondary)
                        ruleCard("person.2.fill", "Agentes", [
                            "Recebem o local secreto.",
                            "Deem pistas que provem que sabem onde estão, sem entregar o lugar ao impostor."
                        ])
                        ruleCard("eye.slash.fill", "Impostor", [
                            "Não sabe o local. Escute, disfarce e tente descobrir.",
                            "Vence se a mesa não o pegar na votação ou se acertar o local no palpite."
                        ])
                        ruleCard("text.bubble.fill", "Pistas", [
                            "Sutil: prova que você conhece o local sem entregar.",
                            "Óbvia: convence os agentes, mas ajuda o impostor a adivinhar.",
                            "Vaga: serve para qualquer lugar e pode parecer coisa de impostor."
                        ])
                        ruleCard("questionmark.bubble.fill", "Interrogatório", [
                            "Entre a rodada 1 e a 2, um bot pergunta a você. Escolha uma resposta.",
                            "Depois você pode fazer uma pergunta a um bot. Uma só."
                        ])
                        ruleCard("hand.raised.fill", "Votação", [
                            "Ao fim de \(SpyGame.rounds) rodadas, todos votam em quem acham que é o impostor.",
                            "Precisa de maioria: empate não acusa ninguém."
                        ])
                        ruleCard("lightbulb.fill", "Palpite", [
                            "Se você for o impostor, pode se revelar e chutar o local durante as pistas ou na votação.",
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
                .frame(minWidth: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(SpyTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .spyCard()
    }
}

// MARK: - Tema e peças visuais

/// Cores e tipografia do modo Impostor: fundo noir, dourado de destaque e uma cor por personalidade.
/// A tela força o esquema escuro, então o texto padrão é branco sobre o fundo.
private enum SpyTheme {
    static let nightTop = DS.Color.bgImmersive
    static let nightBottom = Color(red: 0.02, green: 0.02, blue: 0.05)
    /// Lime de destaque (DS, CTA e sucesso): anel de quem fala, progresso, rótulos e o humano.
    static let accent = DS.Color.accentLime
    /// Coral do impostor e dos alertas (suspeita, derrota).
    static let danger = DS.Color.accentCoral
    static let violet = Color(red: 0.62, green: 0.45, blue: 1.00)
    /// Lavanda para texto pequeno sobre o escuro (o violeta puro fica abaixo de 4,5:1).
    static let violetText = Color(red: 0.82, green: 0.72, blue: 1.00)
    /// Texto principal e secundário em tons do DS, com contraste AA sobre o fundo escuro.
    static let text = DS.Color.textPrimaryDark
    static let textSecondary = DS.Color.textSecondaryDark
    static let cardRadius: CGFloat = 22

    /// Cartão de vidro claro: mais leve que o fundo, para o conteúdo se destacar.
    static let cardFill = LinearGradient(
        colors: [Color.white.opacity(0.14), Color.white.opacity(0.08)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Títulos e números com desenho arredondado; acompanham o Dynamic Type.
    static let title = Font.system(.title2, design: .rounded, weight: .bold)
    static let number = Font.system(.title2, design: .rounded, weight: .heavy)
    static let eyebrow = Font.system(.caption, design: .rounded, weight: .heavy)

    /// Faixa da suspeita para leitura e VoiceOver: baixa, média ou alta.
    static func suspicionLevel(_ value: Double) -> String {
        switch value {
        case ..<0.34: return "baixa"
        case ..<0.67: return "média"
        default: return "alta"
        }
    }

    /// Cor da barra de suspeita: mistura do lime do DS (suspeita baixa) com o coral (suspeita alta).
    static func suspicionTint(_ value: Double) -> Color {
        let t = CGFloat(min(max(value, 0), 1))
        let low = UIColor(DS.Color.accentLime)
        let high = UIColor(DS.Color.accentCoral)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        low.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        high.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return Color(
            red: Double(r1 + (r2 - r1) * t),
            green: Double(g1 + (g2 - g1) * t),
            blue: Double(b1 + (b2 - b1) * t)
        )
    }

    /// Cor de preenchimento de cada personalidade (avatar, barra de votos).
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

    /// Cor do nome em texto: a versão clara da cor da personalidade, legível sobre o cartão escuro.
    static func nameTint(for player: SpyPlayer) -> Color {
        if player.isHuman { return accent }
        switch SpyGame.persona(for: player.name) {
        case "Desconfiada": return Color(red: 1.00, green: 0.55, blue: 0.60)
        case "Tagarela": return Color(red: 1.00, green: 0.72, blue: 0.42)
        case "Brincalhão": return Color(red: 0.78, green: 0.98, blue: 0.50)
        case "Analítica": return Color(red: 0.62, green: 0.82, blue: 1.00)
        case "Tímido": return Color(red: 0.55, green: 0.96, blue: 0.88)
        default: return violetText
        }
    }
}

/// Fundo noir: gradiente escuro, halos dourado e violeta e vinheta.
/// Ganha um halo carmim quando o humano é o impostor.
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

/// Cartão de vidro fosco e claro, com borda clara e sombra suave.
/// Cartões da partida usam o mesmo sistema de raio, borda e sombra dos demais cards do app.
private extension View {
    func spyCard(padding: CGFloat = 16) -> some View {
        dsCard(dark: true, padding: padding)
    }
}

// MARK: - Botões e controles

/// Opção de resposta: afunda um pouco ao toque e fica apagada quando desabilitada.
private struct SpyAnswerButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Escolha da dificuldade em três segmentos. Feita à mão: o `Picker` segmentado do sistema pinta o
/// segmento escolhido de branco, e o texto dourado ou claro não teria contraste. Aqui o escolhido é dourado
/// com texto escuro, e os outros ficam em branco sobre o cartão.
private struct SpyDifficultyPicker: View {
    @Binding var selection: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(SpyDifficulty.allCases) { option in
                segment(option)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func segment(_ option: SpyDifficulty) -> some View {
        let selected = selection == option.rawValue
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                selection = option.rawValue
            }
        } label: {
            HStack(spacing: DS.Space.xs) {
                // O check marca o escolhido além da cor, para quem não distingue o preenchimento.
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.heavy))
                        .accessibilityHidden(true)
                }
                Text(option.rawValue)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
                .foregroundStyle(selected ? DesignSystem.Palette.onBright : SpyTheme.text)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? SpyTheme.accent : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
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
            .background(isHuman ? SpyTheme.accent.opacity(0.18) : Color.white.opacity(0.10), in: shape)
            .overlay(shape.stroke(isHuman ? SpyTheme.accent.opacity(0.45) : Color.white.opacity(0.16), lineWidth: 1))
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
                .strokeBorder(highlighted ? SpyTheme.accent : tone.opacity(0.9), lineWidth: highlighted ? 3 : 2)
                .frame(width: size + 10, height: size + 10)
                .scaleEffect(highlighted && pulsing ? 1.12 : 1)
                .opacity(highlighted && pulsing ? 0.55 : 1)
            // Letra escura sobre a cor da personalidade: a letra branca não chegava a 4,5:1 nos tons claros.
            Text(player.isHuman ? "EU" : String(player.name.prefix(1)))
                .font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
                .foregroundStyle(DesignSystem.Palette.onBright)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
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
                        .fill(Color.white.opacity(0.12))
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

/// Barra fina de suspeita da mesa: cresce com animação curta e muda de lime (baixa) para coral (alta).
/// Para o VoiceOver é uma frase só: "Suspeita: Bia, alta".
private struct SpySuspicionBar: View {
    let name: String
    let value: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clamped: Double { min(max(value, 0), 1) }

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(Color.white.opacity(0.14))
            Capsule()
                .fill(SpyTheme.suspicionTint(clamped))
                .frame(width: 40 * CGFloat(clamped))
        }
        .frame(width: 40, height: 4)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: clamped)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Suspeita: \(name), \(SpyTheme.suspicionLevel(clamped))")
    }
}

/// Revelação do impostor: avatar de 72 pt com anel coral, pílula IMPOSTOR e o nome. Entra com mola.
private struct SpyRevealBadge: View {
    let player: SpyPlayer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        VStack(spacing: 12) {
            Text("IMPOSTOR")
                .font(.system(.caption, design: .rounded, weight: .heavy))
                .tracking(0.6)
                .foregroundStyle(DS.Color.textOnLime)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(DS.Color.accentCoral, in: Capsule())
            SpyAvatar(player: player, size: 72, highlighted: true)
                .accessibilityHidden(true)
                .scaleEffect(shown ? 1 : 0.4)
                .opacity(shown ? 1 : 0)
            Text(player.name)
                .font(.system(.title2, design: .rounded, weight: .black))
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

/// Brilho radial atrás do resultado: lime quando os agentes vencem, coral quando o impostor vence.
private struct SpyResultGlow: View {
    let tint: Color

    var body: some View {
        RadialGradient(colors: [tint.opacity(0.35), .clear], center: .top, startRadius: 10, endRadius: 360)
            .frame(height: 420)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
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
