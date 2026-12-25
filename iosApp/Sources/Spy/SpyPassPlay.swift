import Combine
import Foundation

/// Modo de partida escolhido na preparação: contra bots (padrão) ou "Passa o celular".
enum SpyPlayMode: String, CaseIterable, Identifiable {
    case bots = "Contra bots"
    case passAndPlay = "Passa o celular"

    var id: String { rawValue }
}

/// Voto do grupo: uma pessoa, ou ninguém (sem acusação).
enum SpyVoteChoice: Equatable {
    case player(Int)
    case nobody
}

/// Desfecho de uma rodada do modo "Passa o celular".
enum SpyPassOutcome: Equatable {
    /// Impostor descoberto e errou o palpite do local: os agentes vencem.
    case caughtGuessedWrong
    /// Impostor descoberto, mas acertou o local no palpite: o impostor vence.
    case caughtGuessedRight
    /// O grupo acusou um agente (índice do jogador): o impostor escapa e vence.
    case accusedInnocent(Int)
    /// Ninguém foi acusado: o impostor escapa e vence.
    case nobodyAccused

    var agentsWin: Bool {
        switch self {
        case .caughtGuessedWrong: return true
        case .caughtGuessedRight, .accusedInnocent, .nobodyAccused: return false
        }
    }
}

/// Partida do modo "Passa o celular": de 3 a 8 pessoas no mesmo aparelho, um impostor sorteado e um local.
/// Guarda os dados e as transições de etapa; as telas (SpyPassPlayViews.swift) só mostram a etapa atual.
@MainActor
final class SpyPassPlayGame: ObservableObject {
    static let minPlayers = 3
    static let maxPlayers = 8
    static let maxNameLength = 16
    /// Tempos de discussão que o lobby oferece (7.18). O padrão continua 300 s.
    static let discussionChoices: [TimeInterval] = [60, 120, 300]
    static let defaultDiscussionSeconds: TimeInterval = 300
    static let guessChoiceCount = 8
    /// Resumo de três linhas de regras na tela de passar o celular (7.20).
    static let handoffRules: [String] = [
        "Agentes veem o local e dão pistas. O impostor não vê e precisa disfarçar.",
        "Perguntem sem entregar o local: pista óbvia ajuda o impostor.",
        "Acusar um agente dá a vitória ao impostor. Acusar o impostor abre o palpite."
    ]

    /// Etapas da rodada, em ordem. Cada jogador passa por `handoff` e `secret` antes da discussão.
    enum Stage: Hashable {
        case lobby
        case handoff(Int)
        case secret(Int)
        case discussion
        case vote
        case guess
        case result
    }

    /// Nomes editáveis no lobby. Nome vazio vira "Jogador N" ao jogar.
    @Published var names: [String] = ["Jogador 1", "Jogador 2", "Jogador 3", "Jogador 4"]
    @Published private(set) var stage: Stage = .lobby
    @Published private(set) var round = 0
    @Published private(set) var impostorIndex = 0
    @Published private(set) var firstAskerIndex = 0
    @Published private(set) var location: SpyLocation = SpyCatalog.fallbackLocation
    @Published private(set) var discussionStart: Date?
    @Published private(set) var guessChoices: [SpyLocation] = []
    @Published private(set) var guessedLocation: SpyLocation?
    @Published private(set) var outcome: SpyPassOutcome?
    @Published private(set) var agentsScore = 0
    @Published private(set) var impostorScore = 0
    /// Tempo da discussão desta partida, escolhido no lobby.
    @Published private(set) var discussionSeconds: TimeInterval = SpyPassPlayGame.defaultDiscussionSeconds

    var playerCount: Int { names.count }

    /// O resumo de regras aparece só na primeira rodada.
    var showsHandoffRules: Bool { round == 1 }

    var impostorName: String { displayName(impostorIndex) }

    /// Nome usado na partida: sem espaços nas pontas; vazio vira "Jogador N".
    func displayName(_ index: Int) -> String {
        guard names.indices.contains(index) else { return "Jogador \(index + 1)" }
        let trimmed = names[index].trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Jogador \(index + 1)" : trimmed
    }

    func isImpostor(_ index: Int) -> Bool {
        index == impostorIndex
    }

    // MARK: Lobby

    func addPlayer() {
        guard names.count < Self.maxPlayers else { return }
        names.append("Jogador \(names.count + 1)")
    }

    func removePlayer(at index: Int) {
        guard names.count > Self.minPlayers, names.indices.contains(index) else { return }
        names.remove(at: index)
    }

    /// Escolhe o tempo de discussão. Valores fora de `discussionChoices` são ignorados.
    func chooseDiscussionSeconds(_ seconds: TimeInterval) {
        guard Self.discussionChoices.contains(seconds) else { return }
        discussionSeconds = seconds
    }

    // MARK: Fluxo da rodada

    /// Começa uma partida nova: zera o placar e sorteia a primeira rodada.
    func startSession() {
        agentsScore = 0
        impostorScore = 0
        round = 0
        startRound()
    }

    /// Sorteia impostor, local e quem pergunta primeiro. A rodada começa na entrega ao jogador 1.
    func startRound() {
        let count = names.count
        guard count >= Self.minPlayers else { return }
        round += 1
        impostorIndex = Int.random(in: 0..<count)
        firstAskerIndex = Int.random(in: 0..<count)
        location = SpyCatalog.locations.randomElement() ?? SpyCatalog.fallbackLocation
        discussionStart = nil
        guessChoices = []
        guessedLocation = nil
        outcome = nil
        stage = .handoff(0)
    }

    /// A pessoa `index` pegou o celular e confirmou: a carta dela pode aparecer.
    func readyToSee(_ index: Int) {
        guard stage == .handoff(index) else { return }
        stage = .secret(index)
    }

    /// A carta foi escondida: o celular passa para o próximo. Depois do último, começa a discussão.
    func hideAndContinue(_ index: Int) {
        guard stage == .secret(index) else { return }
        if index + 1 < names.count {
            stage = .handoff(index + 1)
        } else {
            discussionStart = Date()
            stage = .discussion
        }
    }

    func beginVote() {
        guard stage == .discussion else { return }
        stage = .vote
    }

    /// Apuração do voto em grupo. Acusar o impostor abre o último palpite; qualquer outro voto encerra a rodada.
    func submitVote(_ choice: SpyVoteChoice) {
        guard stage == .vote else { return }
        switch choice {
        case .nobody:
            finish(.nobodyAccused)
        case .player(let index):
            if isImpostor(index) {
                guessChoices = makeGuessChoices()
                stage = .guess
            } else {
                finish(.accusedInnocent(index))
            }
        }
    }

    /// Último palpite do impostor (só quando ele foi descoberto).
    func submitGuess(_ guess: SpyLocation) {
        guard stage == .guess else { return }
        guessedLocation = guess
        finish(guess.id == location.id ? .caughtGuessedRight : .caughtGuessedWrong)
    }

    private func finish(_ result: SpyPassOutcome) {
        outcome = result
        if result.agentsWin {
            agentsScore += 1
        } else {
            impostorScore += 1
        }
        stage = .result
    }

    /// Oito locais no palpite, o certo entre eles, em ordem aleatória.
    private func makeGuessChoices() -> [SpyLocation] {
        let others = SpyCatalog.locations
            .filter { $0.id != location.id }
            .shuffled()
            .prefix(Self.guessChoiceCount - 1)
        return (Array(others) + [location]).shuffled()
    }
}
