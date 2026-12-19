import Foundation
import SwiftUI
import UIKit

struct SpyGameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase: Equatable {
        case setup, reveal, clues, vote, guess, result
    }

    @State private var botCount = 4
    @State private var game: SpyGame?
    @State private var phase = Phase.setup
    @State private var round = 1
    @State private var turnIndex = 0
    @State private var options: [SpyClueOption] = []
    @State private var botThinking = false
    @State private var votes: [Int: Int] = [:]
    @State private var outcome: SpyOutcome?
    @State private var cardHidden = true
    @State private var cluesDone = false
    @State private var suspects: Set<Int> = []
    @State private var showRules = false
    @AppStorage("spy.difficulty") private var difficultyRaw = SpyDifficulty.normal.rawValue
    @AppStorage("spy.games") private var gamesPlayed = 0
    @AppStorage("spy.winsAgent") private var winsAgent = 0
    @AppStorage("spy.winsSpy") private var winsSpy = 0

    private var difficulty: SpyDifficulty { SpyDifficulty(rawValue: difficultyRaw) ?? .normal }

    /// Com o humano como espião, o fundo ganha um leve tom coral.
    private var spyTinted: Bool { game?.humanIsSpy ?? false }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ZStack {
                    if spyTinted {
                        DesignSystem.Palette.coral.opacity(0.12)
                            .ignoresSafeArea()
                            .transition(.opacity)
                    }
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            content
                        }
                        .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: spyTinted)
            }
            .navigationTitle("Quem é o espião?")
            .navigationBarTitleDisplayMode(.inline)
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
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .setup: setup
        case .reveal: reveal
        case .clues: clues
        case .vote: vote
        case .guess: guess
        case .result: result
        }
    }

    /// Anúncio para VoiceOver em momentos que mudam a partida (sem falar a cada pista de bot).
    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    // MARK: Preparação

    private var setup: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Novo desafio", systemImage: "eye.slash.fill")
                    .font(.caption.weight(.black)).foregroundStyle(DesignSystem.Palette.accent)
                Text("Todos sabem onde estão, menos o espião.")
                    .font(.system(.title, design: .rounded, weight: .black))
                    .accessibilityAddTraits(.isHeader)
                Text("Cada jogador dá uma pista por rodada. Seja sutil: pista óbvia entrega o local ao espião, pista vaga faz você parecer o espião. No fim, todos votam.")
                    .foregroundStyle(.secondary)
            }
            .dsCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Quantos bots na mesa?").font(.headline)
                Stepper("\(botCount) bots", value: $botCount, in: 3...6)
                Text("Partida offline: você joga com bots, sem internet.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .dsCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Dificuldade").font(.headline)
                Picker("Dificuldade", selection: $difficultyRaw) {
                    ForEach(SpyDifficulty.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Text(difficulty.summary).font(.footnote).foregroundStyle(.secondary)
            }
            .dsCard()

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

    private var statTiles: some View {
        HStack(spacing: 10) {
            statTile("\(gamesPlayed)", "partidas")
            statTile("\(winsAgent)", "vitórias como agente")
            statTile("\(winsSpy)", "vitórias como espião")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title2.weight(.black)).foregroundStyle(DesignSystem.Palette.accent)
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func start() {
        game = SpyGame(botCount: botCount, difficulty: difficulty)
        suspects = []
        round = 1
        turnIndex = 0
        votes = [:]
        outcome = nil
        cardHidden = true
        cluesDone = false
        phase = .reveal
    }

    // MARK: Carta

    @ViewBuilder private var reveal: some View {
        if let game {
            VStack(spacing: 18) {
                Button {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) { cardHidden.toggle() }
                } label: {
                    VStack(spacing: 14) {
                        if cardHidden {
                            Image(systemName: "hand.tap.fill").font(.system(size: 44))
                            Text("Toque para ver sua carta").font(.title3.weight(.bold))
                        } else if game.humanIsSpy {
                            Image(systemName: "eye.slash.fill").font(.system(size: 48))
                            Text("Você é o espião").font(.title.weight(.black))
                            Text("Você não sabe o local. Escute as pistas, disfarce e tente adivinhar.")
                                .multilineTextAlignment(.center)
                        } else {
                            Image(systemName: game.location.symbol).font(.system(size: 48))
                            Text(game.location.name).font(.title.weight(.black))
                            Text("Você é agente. Descubra quem não sabe onde está.")
                                .multilineTextAlignment(.center)
                        }
                    }
                    .scaleEffect(x: cardHidden ? 1 : -1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 260)
                    .padding(20)
                    .background(game.humanIsSpy && !cardHidden ? AnyShapeStyle(DesignSystem.Palette.coral) : AnyShapeStyle(DesignSystem.Gradient.primary),
                                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .rotation3DEffect(.degrees(cardHidden ? 0 : 180), axis: (x: 0, y: 1, z: 0))
                    .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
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

    // MARK: Pistas

    private var currentPlayer: SpyPlayer? {
        guard let game, turnIndex < game.players.count else { return nil }
        return game.players[turnIndex]
    }

    @ViewBuilder private var clues: some View {
        if let game {
            clueHeader(game)
            playerStrip(game)
            transcript(game)
            currentTurn
            if game.humanIsSpy {
                Button {
                    phase = .guess
                } label: {
                    Label("Revelar e chutar o local", systemImage: "eye.fill")
                }
                .buttonStyle(SecondaryButtonStyle())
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
                .font(.headline)
            cardPeek(game)
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .tint(DesignSystem.Palette.violet)
                .accessibilityLabel("Progresso das pistas")
                .accessibilityValue("Turno \(min(done + 1, total)) de \(total)")
            Text("Turno \(current) de \(count) nesta rodada")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var currentTurn: some View {
        if let player = currentPlayer {
            if player.isHuman {
                humanTurn
            } else {
                typingRow(player)
            }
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
        .dsCard()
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
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Bolha de "está pensando" com as três bolinhas, ao lado do avatar do bot.
    private func typingRow(_ player: SpyPlayer) -> some View {
        HStack(alignment: .bottom, spacing: 10) {
            avatar(player, size: 34)
            TypingDotsView()
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(player.name) está pensando")
    }

    /// Mesa: quem fala agora fica destacado; tocar num bot marca suspeita (só para você).
    private func playerStrip(_ game: SpyGame) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(game.players) { p in
                    let speaking = phase == .clues && currentPlayer?.id == p.id
                    let marked = suspects.contains(p.id)
                    Button {
                        guard !p.isHuman else { return }
                        if marked { suspects.remove(p.id) } else { suspects.insert(p.id) }
                    } label: {
                        VStack(spacing: 4) {
                            avatar(p, size: 46)
                                .overlay(Circle().stroke(speaking ? DesignSystem.Palette.gold : .clear, lineWidth: 3))
                                .overlay(alignment: .topTrailing) {
                                    if marked {
                                        Image(systemName: "exclamationmark.circle.fill")
                                            .foregroundStyle(DesignSystem.Palette.coral)
                                            .background(Circle().fill(.white))
                                    }
                                }
                                .scaleEffect(speaking ? 1.08 : 1)
                                .animation(.spring(response: 0.35), value: speaking)
                            Text(p.name).font(.caption.weight(.bold))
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

    private func avatar(_ p: SpyPlayer, size: CGFloat) -> some View {
        SpyAvatarView(player: p, size: size)
    }

    private func cardPeek(_ game: SpyGame) -> some View {
        Text(game.humanIsSpy ? "Você: espião" : "Local: \(game.location.name)")
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.thinMaterial, in: Capsule())
    }

    private func transcript(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if game.clues.isEmpty {
                Text("Ninguém falou ainda.").foregroundStyle(.secondary)
            }
            ForEach(game.clues) { clue in
                clueRow(clue, game)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.snappy, value: game.clues.count)
        .dsCard()
    }

    private func clueRow(_ clue: SpyClue, _ game: SpyGame) -> some View {
        let player = game.player(clue.playerID)
        return HStack(alignment: .top, spacing: 10) {
            avatar(player, size: clue.isReaction ? 26 : 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.name).font(.caption.weight(.bold)).foregroundStyle(.secondary)
                if clue.isReaction {
                    Text(clue.text).font(.subheadline.italic()).foregroundStyle(.secondary)
                } else {
                    Text("“\(clue.text)”").font(.body.weight(.medium))
                }
            }
        }
        .padding(.leading, clue.isReaction ? 24 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func give(_ text: String) {
        game?.record(text, by: 0)
        if let last = game?.clues.last { game?.botReaction(to: last) }
        turnIndex += 1
        advanceTurn()
    }

    /// Passa a vez: bots falam sozinhos com uma pausa curta; no fim das rodadas vai para a votação.
    private func advanceTurn() {
        guard let current = game, outcome == nil else { return }
        if turnIndex >= current.players.count {
            if round < SpyGame.rounds {
                round += 1
                turnIndex = 0
            } else {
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
                return
            }
        }
        let player = current.players[turnIndex]
        if player.isHuman {
            options = current.humanOptions()
            announce("Sua vez de dar uma pista.")
            return
        }
        botThinking = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard var latest = game, outcome == nil else { return }
            latest.botClue(for: player.id)
            if let last = latest.clues.last { latest.botReaction(to: last) }
            game = latest
            botThinking = false
            turnIndex += 1
            advanceTurn()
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
        .dsCard()
    }

    private func discussionCell(_ player: SpyPlayer, _ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                avatar(player, size: 28)
                Text(player.name).font(.subheadline.weight(.bold))
            }
            ForEach(game.clues(of: player.id)) { clue in
                Text("“\(clue.text)”")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignSystem.Palette.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func voteCard(_ game: SpyGame) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quem é o espião?")
                .font(.title2.weight(.black))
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
        .dsCard()
    }

    private func voteOption(_ player: SpyPlayer) -> some View {
        let marked = suspects.contains(player.id)
        return HStack(spacing: 12) {
            avatar(player, size: 36)
            Text("Acusar \(player.name)").font(.headline)
            Spacer(minLength: 8)
            if marked {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(DesignSystem.Palette.coral)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(DesignSystem.Palette.ink)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(marked ? DesignSystem.Palette.coral.opacity(0.6) : .clear, lineWidth: 1.5)
        )
    }

    private func castVotes(human target: Int) {
        guard let game else { return }
        var all: [Int: Int] = [0: target]
        for bot in game.bots { all[bot.id] = game.botVote(bot.id) }
        votes = all
        guard let accused = SpyGame.tally(all) else {
            finish(.noMajority)
            return
        }
        finish(accused == game.spyID ? .spyCaught : .innocentAccused(accused))
    }

    // MARK: Palpite do espião humano

    @ViewBuilder private var guess: some View {
        if let game {
            VStack(alignment: .leading, spacing: 10) {
                Text("Onde vocês estão?")
                    .font(.title2.weight(.black))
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
            .dsCard()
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
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Resultado

    private func finish(_ result: SpyOutcome) {
        guard outcome == nil, let game else { return }
        outcome = result
        gamesPlayed += 1
        let won = game.humanIsSpy ? !result.agentsWin : result.agentsWin
        if won { if game.humanIsSpy { winsSpy += 1 } else { winsAgent += 1 } }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { phase = .result }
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
            .dsCard(padding: 20)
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
            Image(systemName: humanWon ? "trophy.fill" : "xmark.seal.fill")
                .font(.system(size: 44))
                .foregroundStyle(humanWon ? DesignSystem.Palette.gold : DesignSystem.Palette.coral)
                .accessibilityHidden(true)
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
                .foregroundStyle(DesignSystem.Palette.accent)
                .accessibilityHidden(true)
            Text(game.location.name)
                .font(.title2.weight(.black))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(DesignSystem.Palette.canvas, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                avatar(player, size: 26)
                Text(player.name).font(.subheadline.weight(.bold))
            }
            ForEach(game.clues(of: player.id)) { clue in
                clueCheckRow(clue.text, matches: matchesLocation(clue.text, game.location))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignSystem.Palette.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
}

// MARK: - Como jogar

/// Folha "Como jogar": regras curtas, aberta pelo botão da barra em qualquer fase.
private struct SpyRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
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
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
    }

    private func ruleCard(_ icon: String, _ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(DesignSystem.Palette.accent)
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
        .dsCard()
    }
}

// MARK: - Peças visuais

/// Avatar com a inicial do jogador (ou "EU"). Escondido do VoiceOver: o nome sempre aparece ao lado.
private struct SpyAvatarView: View {
    let player: SpyPlayer
    let size: CGFloat

    private static let palette: [Color] = [
        DesignSystem.Palette.violet, DesignSystem.Palette.azure, DesignSystem.Palette.coral,
        DesignSystem.Palette.amber, .teal, .pink, .indigo,
    ]

    var body: some View {
        Text(player.isHuman ? "EU" : String(player.name.prefix(1)))
            .font(.system(size: size * 0.38, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Self.palette[player.id % Self.palette.count].gradient, in: Circle())
            .accessibilityHidden(true)
    }
}

/// Três bolinhas que pulsam em sequência. Com "Reduzir movimento" ligado, ficam estáticas.
private struct TypingDotsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(DesignSystem.Palette.accent)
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
                .background(DesignSystem.Palette.coral, in: Capsule())
            SpyAvatarView(player: player, size: 96)
                .scaleEffect(shown ? 1 : 0.4)
                .opacity(shown ? 1 : 0)
            Text(player.name)
                .font(.title.weight(.black))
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
