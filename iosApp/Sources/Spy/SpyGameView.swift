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

            Button {
                start()
            } label: {
                Label("Distribuir cartas", systemImage: "rectangle.stack.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func start() {
        game = SpyGame(botCount: botCount)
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
                    withAnimation(.snappy) { cardHidden.toggle() }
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
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 260)
                    .padding(20)
                    .background(game.humanIsSpy && !cardHidden ? AnyShapeStyle(DesignSystem.Palette.coral) : AnyShapeStyle(DesignSystem.Gradient.primary),
                                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                }
                .buttonStyle(.plain)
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
                    Text(String(player.name.prefix(1)))
                        .font(.headline.weight(.black)).foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(player.isHuman ? DesignSystem.Palette.violet : DesignSystem.Palette.azure, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.name).font(.caption.weight(.bold)).foregroundStyle(.secondary)
                        Text(clue.text)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }

    private func give(_ text: String) {
        game?.record(text, by: 0)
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
                   current.clues.filter({ $0.playerID != current.spyID })
                    .reduce(0, { $0 + SpyGame.score($1.text, guess) }) >= 4 {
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
                        Label("Acusar \(player.name)", systemImage: "hand.point.right.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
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
        outcome = result
        phase = .result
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
