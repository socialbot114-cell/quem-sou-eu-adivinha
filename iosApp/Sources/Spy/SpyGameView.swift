import SwiftUI

struct SpyGameView: View {
    @Environment(\.dismiss) private var dismiss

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
    @AppStorage("spy.difficulty") private var difficultyRaw = SpyDifficulty.normal.rawValue
    @AppStorage("spy.games") private var gamesPlayed = 0
    @AppStorage("spy.winsAgent") private var winsAgent = 0
    @AppStorage("spy.winsSpy") private var winsSpy = 0

    private var difficulty: SpyDifficulty { SpyDifficulty(rawValue: difficultyRaw) ?? .normal }

    var body: some View {
        NavigationStack {
            DSDecorativeBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        content
                    }
                    .frame(maxWidth: DesignSystem.Metric.contentMaxWidth)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Quem é o espião?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sair") { dismiss() }
                }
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

    // MARK: Preparação

    private var setup: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Novo desafio", systemImage: "eye.slash.fill")
                    .font(.caption.weight(.black)).foregroundStyle(DesignSystem.Palette.accent)
                Text("Todos sabem onde estão, menos o espião.")
                    .font(.system(.title, design: .rounded, weight: .black))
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
                HStack(spacing: 10) {
                    statTile("\(gamesPlayed)", "partidas")
                    statTile("\(winsAgent)", "vitórias como agente")
                    statTile("\(winsSpy)", "vitórias como espião")
                }
            }

            Button {
                start()
            } label: {
                Label("Distribuir cartas", systemImage: "rectangle.stack.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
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
            HStack {
                Text("Rodada \(round) de \(SpyGame.rounds)").font(.headline)
                Spacer()
                cardPeek(game)
            }

            playerStrip(game)
            transcript(game)

            if let player = currentPlayer {
                if player.isHuman {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Sua vez: escolha uma pista").font(.headline)
                        ForEach(options) { option in
                            Button {
                                give(option.text)
                            } label: {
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
                            .buttonStyle(AnswerButtonStyle())
                            .foregroundStyle(DesignSystem.Palette.ink)
                        }
                    }
                    .dsCard()
                } else {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("\(player.name) está pensando…").foregroundStyle(.secondary)
                    }
                    .dsCard()
                }
            }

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

    /// Mesa: quem fala agora fica destacado; tocar num bot marca suspeita (só para você).
    private func playerStrip(_ game: SpyGame) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(game.players) { p in
                    let speaking = phase == .clues && currentPlayer?.id == p.id
                    Button {
                        guard !p.isHuman else { return }
                        if suspects.contains(p.id) { suspects.remove(p.id) } else { suspects.insert(p.id) }
                    } label: {
                        VStack(spacing: 4) {
                            avatar(p, size: 46)
                                .overlay(Circle().stroke(speaking ? DesignSystem.Palette.gold : .clear, lineWidth: 3))
                                .overlay(alignment: .topTrailing) {
                                    if suspects.contains(p.id) {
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
                    .accessibilityLabel(p.isHuman ? "Você" : "\(p.name)\(suspects.contains(p.id) ? ", marcado como suspeito" : "")")
                    .accessibilityHint(p.isHuman ? "" : "Toque para marcar ou desmarcar suspeita")
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func avatar(_ p: SpyPlayer, size: CGFloat) -> some View {
        let colors: [Color] = [DesignSystem.Palette.violet, DesignSystem.Palette.azure, DesignSystem.Palette.coral,
                               DesignSystem.Palette.amber, .teal, .pink, .indigo]
        return Text(p.isHuman ? "EU" : String(p.name.prefix(1)))
            .font(.system(size: size * 0.38, weight: .black, design: .rounded)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(colors[p.id % colors.count].gradient, in: Circle())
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
                let player = game.player(clue.playerID)
                HStack(alignment: .top, spacing: 10) {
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
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.snappy, value: game.clues.count)
        .dsCard()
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
                if phase == .clues { phase = .vote }
                return
            }
        }
        let player = current.players[turnIndex]
        if player.isHuman {
            options = current.humanOptions()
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
            VStack(alignment: .leading, spacing: 10) {
                Text("Quem é o espião?").font(.title2.weight(.black))
                Text("Vote em quem você acha que não sabe o local.").foregroundStyle(.secondary)
                ForEach(game.players.filter { !$0.isHuman }) { player in
                    Button {
                        castVotes(human: player.id)
                    } label: {
                        HStack(spacing: 12) {
                            avatar(player, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Acusar \(player.name)").font(.headline)
                                Text(game.clues(of: player.id).map { "“\($0.text)”" }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            }
                            Spacer()
                            if suspects.contains(player.id) {
                                Image(systemName: "exclamationmark.circle.fill").foregroundStyle(DesignSystem.Palette.coral)
                            }
                        }
                        .foregroundStyle(DesignSystem.Palette.ink)
                        .padding(12)
                        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(suspects.contains(player.id) ? DesignSystem.Palette.coral.opacity(0.6) : .clear, lineWidth: 1.5))
                    }
                    .buttonStyle(AnswerButtonStyle())
                }
            }
            .dsCard()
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
                Text("Onde vocês estão?").font(.title2.weight(.black))
                Text("Se acertar, você vence. Se errar, os agentes vencem.").foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(game.guessOptions()) { loc in
                        Button {
                            finish(.spyGuessed(right: loc == game.location))
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: loc.symbol).font(.title3)
                                Text(loc.name).font(.footnote.weight(.bold)).multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 78)
                            .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(AnswerButtonStyle())
                        .foregroundStyle(DesignSystem.Palette.ink)
                    }
                }
            }
            .dsCard()
            Button("Voltar") { phase = cluesDone ? .vote : .clues }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: Resultado

    private func finish(_ result: SpyOutcome) {
        guard outcome == nil, let game else { return }
        outcome = result
        gamesPlayed += 1
        let won = game.humanIsSpy ? !result.agentsWin : result.agentsWin
        if won { if game.humanIsSpy { winsSpy += 1 } else { winsAgent += 1 } }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { phase = .result }
    }

    private var humanWon: Bool {
        guard let game, let outcome else { return false }
        return game.humanIsSpy ? !outcome.agentsWin : outcome.agentsWin
    }

    @ViewBuilder private var result: some View {
        if let game, let outcome {
            VStack(spacing: 12) {
                Image(systemName: humanWon ? "trophy.fill" : "xmark.seal.fill")
                    .font(.system(size: 52)).foregroundStyle(humanWon ? DesignSystem.Palette.gold : DesignSystem.Palette.coral)
                Text(humanWon ? "Você venceu!" : "Você perdeu").font(.largeTitle.weight(.black))
                Text(explanation(outcome, game)).multilineTextAlignment(.center)
                Divider()
                Text("Espião: \(game.player(game.spyID).name)").font(.headline)
                Text("Local: \(game.location.name)").font(.headline)
                if !votes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(game.players) { p in
                            if let target = votes[p.id] {
                                Text("\(p.name) votou em \(game.player(target).name)")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .dsCard(padding: 20)
            .transition(.scale(scale: 0.92).combined(with: .opacity))
            .sensoryFeedback(humanWon ? .success : .error, trigger: outcome)

            Button("Jogar de novo") { start() }
                .buttonStyle(PrimaryButtonStyle())
            Button("Sair") { dismiss() }
                .buttonStyle(SecondaryButtonStyle())
        }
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
