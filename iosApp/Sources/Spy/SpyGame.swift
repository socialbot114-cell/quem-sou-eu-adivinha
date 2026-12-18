import Foundation

/// "Quem é o espião?": jogo de dedução offline contra bots.
/// Todos recebem o mesmo local, menos o espião. Cada um dá uma pista por rodada;
/// no fim todos votam. O espião vence se escapar ou se acertar o local.
struct SpyLocation: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    /// Pistas sutis: provam que a pessoa sabe o local sem entregar ao espião.
    let subtle: [String]
    /// Pistas óbvias: convencem os agentes, mas ajudam o espião a adivinhar.
    let obvious: [String]
}

enum SpyCatalog {
    static let generic: [String] = [
        "Já vim aqui mais de uma vez.",
        "Costuma ter bastante gente.",
        "Depende muito do horário.",
        "Não é um lugar silencioso.",
        "Dá para vir com a família.",
        "Tem que ter paciência às vezes.",
        "Gosto do clima daqui.",
        "Cada um vem por um motivo.",
        "Já gastei dinheiro aqui.",
        "Ninguém fica aqui para sempre.",
    ]

    static let locations: [SpyLocation] = [
        SpyLocation(id: "padaria", name: "Padaria", symbol: "birthday.cake.fill",
                    subtle: ["O cheiro de manhã é o melhor.", "Sempre peço a mesma coisa.", "Tem fila no balcão cedo.", "Saio daqui com um saquinho de papel."],
                    obvious: ["O pão francês sai quentinho.", "Pedi um pingado com pão na chapa."]),
        SpyLocation(id: "praia", name: "Praia", symbol: "beach.umbrella.fill",
                    subtle: ["Volto para casa cheio de areia.", "Esqueci o protetor de novo.", "O vendedor passa gritando.", "Melhor ir antes das dez."],
                    obvious: ["A água do mar estava gelada.", "Aluguei um guarda-sol e duas cadeiras."]),
        SpyLocation(id: "estadio", name: "Estádio de futebol", symbol: "sportscourt.fill",
                    subtle: ["Fico rouco no dia seguinte.", "Visto a camisa da sorte.", "O trânsito na saída é terrível.", "Pulo junto com quem nem conheço."],
                    obvious: ["O juiz roubou no segundo tempo.", "A torcida cantou o hino inteiro."]),
        SpyLocation(id: "escola", name: "Escola", symbol: "books.vertical.fill",
                    subtle: ["O sinal toca alto demais.", "Tem sempre alguém atrasado.", "O intervalo passa voando.", "Levo a mochila pesada."],
                    obvious: ["A professora passou prova surpresa.", "Copiei a lição do quadro."]),
        SpyLocation(id: "hospital", name: "Hospital", symbol: "cross.case.fill",
                    subtle: ["Ninguém vem aqui por diversão.", "Chamam pelo nome no alto-falante.", "Tem que falar baixo.", "Esperei horas sentado."],
                    obvious: ["O médico pediu um raio-x.", "A enfermeira mediu minha pressão."]),
        SpyLocation(id: "rodoviaria", name: "Rodoviária", symbol: "bus.fill",
                    subtle: ["Confiro o horário toda hora.", "Carrego a mala para todo lado.", "Despedidas são comuns aqui.", "O café é caro e ruim."],
                    obvious: ["Meu ônibus sai da plataforma 12.", "Comprei a passagem no guichê."]),
        SpyLocation(id: "churrascaria", name: "Churrascaria", symbol: "flame.fill",
                    subtle: ["Saio daqui sem conseguir andar.", "Venho com fome de propósito.", "Não deixo espaço para salada.", "Tem sempre um aniversário na mesa ao lado."],
                    obvious: ["Virei a plaquinha para o verde.", "O garçom trouxe picanha de novo."]),
        SpyLocation(id: "festa-junina", name: "Festa junina", symbol: "party.popper.fill",
                    subtle: ["Uso roupa xadrez.", "Faz frio, mas ninguém liga.", "Tem brincadeira com prenda.", "Sempre tem alguém dançando torto."],
                    obvious: ["Comi pamonha e bebi quentão.", "A quadrilha começou atrasada."]),
        SpyLocation(id: "metro", name: "Metrô", symbol: "tram.fill",
                    subtle: ["Fico em pé quase sempre.", "Seguro firme na curva.", "Uso fone para passar o tempo.", "No horário de pico é apertado."],
                    obvious: ["Desci na estação errada.", "Passei o cartão na catraca."]),
        SpyLocation(id: "aeroporto", name: "Aeroporto", symbol: "airplane",
                    subtle: ["Chego com muita antecedência.", "Tiro o cinto e o relógio.", "Tudo aqui custa o dobro.", "Fico olhando o painel."],
                    obvious: ["Meu voo atrasou duas horas.", "Despachei a mala no check-in."]),
        SpyLocation(id: "cinema", name: "Cinema", symbol: "film.fill",
                    subtle: ["Peço para desligarem o celular.", "Escolho a poltrona do meio.", "Fica tudo escuro de repente.", "Não gosto de quem conta o final."],
                    obvious: ["Comprei pipoca grande antes da sessão.", "O trailer foi mais longo que o filme."]),
        SpyLocation(id: "academia", name: "Academia", symbol: "dumbbell.fill",
                    subtle: ["Sempre levo uma garrafinha.", "Tem espelho para todo lado.", "Segunda-feira lota.", "Saio todo suado."],
                    obvious: ["Fiz três séries de supino.", "O personal mandou fazer agachamento."]),
        SpyLocation(id: "salao", name: "Salão de beleza", symbol: "scissors",
                    subtle: ["Saio daqui me sentindo outra pessoa.", "Coloco a fofoca em dia.", "Mostro uma foto do que quero.", "Tem cheiro forte de produto."],
                    obvious: ["Pedi para cortar só as pontas.", "Pintei as unhas de vermelho."]),
        SpyLocation(id: "sambodromo", name: "Sambódromo", symbol: "music.note",
                    subtle: ["A arquibancada treme.", "Passo a madrugada acordado.", "Tem muito brilho para todo lado.", "Só acontece uma vez por ano."],
                    obvious: ["A bateria da escola foi nota dez.", "O carro alegórico quebrou na avenida."]),
        SpyLocation(id: "supermercado", name: "Supermercado", symbol: "cart.fill",
                    subtle: ["Esqueci a lista em casa.", "Sempre levo algo que não precisava.", "Escolho a fila errada.", "Confiro a validade de tudo."],
                    obvious: ["O carrinho veio com a roda torta.", "Passei as compras no caixa rápido."]),
        SpyLocation(id: "biblioteca", name: "Biblioteca", symbol: "book.fill",
                    subtle: ["Aqui ninguém fala alto.", "Tem prazo para devolver.", "Fico horas sem perceber.", "Cheiro de papel velho."],
                    obvious: ["Peguei três livros emprestados.", "A bibliotecária pediu silêncio."]),
        SpyLocation(id: "posto", name: "Posto de gasolina", symbol: "fuelpump.fill",
                    subtle: ["Paro rapidinho e já vou.", "Olho o preço antes de entrar.", "Aproveito para ir ao banheiro.", "Tem uma lojinha de conveniência."],
                    obvious: ["Mandei completar o tanque.", "O frentista calibrou os pneus."]),
        SpyLocation(id: "feira", name: "Feira livre", symbol: "basket.fill",
                    subtle: ["O melhor é chegar cedo.", "Gritam ofertas o tempo todo.", "Dá para pechinchar.", "No fim o preço cai."],
                    obvious: ["Comi um pastel com caldo de cana.", "Comprei a dúzia de banana na barraca."]),
        SpyLocation(id: "zoologico", name: "Zoológico", symbol: "pawprint.fill",
                    subtle: ["As crianças adoram.", "Ando muito e canso.", "Tem placa de não alimentar.", "Alguns dormem o dia todo."],
                    obvious: ["Os macacos fizeram a maior bagunça.", "Vi a girafa comendo folhas."]),
        SpyLocation(id: "igreja", name: "Casamento", symbol: "heart.fill",
                    subtle: ["Todo mundo arrumado demais.", "Choro sem querer.", "Espero a hora do bolo.", "Tem sempre um tio que exagera."],
                    obvious: ["A noiva atrasou meia hora.", "Peguei o buquê!"]),
        SpyLocation(id: "banco", name: "Agência bancária", symbol: "banknote.fill",
                    subtle: ["Pego uma senha e espero.", "Não pode usar boné.", "O ar-condicionado é gelado.", "Saio mais pobre do que entrei."],
                    obvious: ["O caixa eletrônico engoliu meu cartão.", "Fui ver meu extrato com o gerente."]),
        SpyLocation(id: "navio", name: "Cruzeiro", symbol: "ferry.fill",
                    subtle: ["Fico meio enjoado.", "Tem buffet o dia todo.", "Não tem para onde fugir.", "O pôr do sol é lindo daqui."],
                    obvious: ["O navio parou num porto novo.", "Fiquei na cabine perto do convés."]),
        SpyLocation(id: "delegacia", name: "Delegacia", symbol: "shield.fill",
                    subtle: ["Ninguém está de bom humor.", "Assino um monte de papel.", "Espero alguém me chamar.", "Prefiro nunca voltar aqui."],
                    obvious: ["Registrei um boletim de ocorrência.", "O delegado tomou meu depoimento."]),
        SpyLocation(id: "parque", name: "Parque de diversões", symbol: "ferriswheel",
                    subtle: ["Grito sem vergonha.", "Fila longa para pouco tempo.", "Tem cheiro de algodão-doce.", "Saio com o estômago revirado."],
                    obvious: ["A montanha-russa deu três loopings.", "Andei na roda-gigante lá no alto."]),
        SpyLocation(id: "restaurante-japones", name: "Restaurante japonês", symbol: "fish.fill",
                    subtle: ["Ainda não sei usar direito.", "Peço sempre o combinado.", "Tem que pedir de pouco em pouco.", "Exagero no molho."],
                    obvious: ["O sushiman preparou o temaki na hora.", "Comi sashimi com hashi."]),
        SpyLocation(id: "show", name: "Show de música", symbol: "music.mic",
                    subtle: ["Canto tudo errado e nem ligo.", "Chego cedo para ficar na frente.", "Meu ouvido zumbe depois.", "Filmo tudo com o celular."],
                    obvious: ["O cantor pediu para todos pularem.", "A banda tocou o bis."]),
    ]
}

enum SpyDifficulty: String, CaseIterable, Identifiable {
    case facil = "Fácil", normal = "Normal", dificil = "Difícil"
    var id: String { rawValue }
    /// Ruído na votação dos bots: quanto maior, mais erram.
    var voteNoise: Double { switch self { case .facil: 1.6; case .normal: 0.8; case .dificil: 0.35 } }
    /// Chance de o espião bot imitar uma pista do local que deduziu.
    var spyMimic: Double { switch self { case .facil: 0.3; case .normal: 0.55; case .dificil: 0.8 } }
    /// Pontos de pista necessários para o espião bot se revelar.
    var revealThreshold: Double { switch self { case .facil: 6; case .normal: 4; case .dificil: 3 } }
    var summary: String {
        switch self {
        case .facil: "Bots distraídos, espião desajeitado."
        case .normal: "Uma mesa equilibrada."
        case .dificil: "Bots atentos e um espião que blefa bem."
        }
    }
}

struct SpyPlayer: Identifiable, Hashable {
    let id: Int
    let name: String
    let isHuman: Bool
}

struct SpyClue: Identifiable, Hashable {
    let id = UUID()
    let playerID: Int
    let text: String
    /// Comentário de bot sobre a pista anterior (não conta como pista).
    var isReaction = false
}

struct SpyClueOption: Identifiable, Hashable {
    let id = UUID()
    let text: String
    /// Dica para o jogador agente sobre o risco da pista.
    let hint: String?
}

enum SpyOutcome: Equatable {
    case spyCaught
    case innocentAccused(Int)
    case noMajority
    case spyGuessed(right: Bool)

    var agentsWin: Bool {
        switch self {
        case .spyCaught: true
        case .innocentAccused, .noMajority: false
        case .spyGuessed(let right): !right
        }
    }
}

struct SpyGame {
    static let botNames = ["Bia", "Léo", "Duda", "Caio", "Nina", "Theo"]
    static let rounds = 2

    let players: [SpyPlayer]
    let location: SpyLocation
    let spyID: Int
    let difficulty: SpyDifficulty
    private(set) var clues: [SpyClue] = []
    private var usedTexts: Set<String> = []

    init(botCount: Int, difficulty: SpyDifficulty = .normal) {
        self.difficulty = difficulty
        var list = [SpyPlayer(id: 0, name: "Você", isHuman: true)]
        for (index, name) in Self.botNames.shuffled().prefix(botCount).enumerated() {
            list.append(SpyPlayer(id: index + 1, name: name, isHuman: false))
        }
        players = list
        location = SpyCatalog.locations.randomElement()!
        spyID = list.randomElement()!.id
    }

    var humanIsSpy: Bool { spyID == 0 }
    var bots: [SpyPlayer] { players.filter { !$0.isHuman } }
    func player(_ id: Int) -> SpyPlayer { players.first { $0.id == id }! }
    func clues(of id: Int) -> [SpyClue] { clues.filter { $0.playerID == id && !$0.isReaction } }
    var spokenClues: [SpyClue] { clues.filter { !$0.isReaction } }

    // MARK: Pistas

    /// Opções de pista para o jogador humano.
    func humanOptions() -> [SpyClueOption] {
        if humanIsSpy {
            // O espião não sabe o local: mistura pistas de vários lugares e uma genérica.
            let others = SpyCatalog.locations.shuffled().prefix(3)
            var options = others.compactMap { loc in
                (loc.subtle + loc.obvious).first { !usedTexts.contains($0) }
            }.map { SpyClueOption(text: $0, hint: nil) }
            if let generic = SpyCatalog.generic.shuffled().first(where: { !usedTexts.contains($0) }) {
                options.append(SpyClueOption(text: generic, hint: nil))
            }
            return options.shuffled()
        }
        var options: [SpyClueOption] = []
        if let s = location.subtle.shuffled().first(where: { !usedTexts.contains($0) }) {
            options.append(SpyClueOption(text: s, hint: "Sutil"))
        }
        if let o = location.obvious.shuffled().first(where: { !usedTexts.contains($0) }) {
            options.append(SpyClueOption(text: o, hint: "Óbvia: ajuda o espião"))
        }
        if let g = SpyCatalog.generic.shuffled().first(where: { !usedTexts.contains($0) }) {
            options.append(SpyClueOption(text: g, hint: "Vaga: pode parecer espião"))
        }
        return options.shuffled()
    }

    mutating func record(_ text: String, by playerID: Int) {
        usedTexts.insert(text)
        clues.append(SpyClue(playerID: playerID, text: text))
    }

    /// Pista escolhida por um bot.
    mutating func botClue(for playerID: Int) {
        let text: String
        if playerID == spyID {
            // O espião bot copia o estilo do que ouviu: se já dá para chutar o local, usa uma pista sutil dele.
            let guess = bestGuess(excluding: playerID)
            if let guess, spokenClues.count >= 2, Double.random(in: 0...1) < difficulty.spyMimic,
               let s = guess.subtle.shuffled().first(where: { !usedTexts.contains($0) }) {
                text = s
            } else {
                text = SpyCatalog.generic.shuffled().first { !usedTexts.contains($0) } ?? SpyCatalog.generic[0]
            }
        } else {
            let roll = Double.random(in: 0...1)
            let pool = roll < 0.72 ? location.subtle : (roll < 0.88 ? location.obvious : SpyCatalog.generic)
            text = pool.shuffled().first { !usedTexts.contains($0) }
                ?? (location.subtle + location.obvious).shuffled().first { !usedTexts.contains($0) }
                ?? SpyCatalog.generic.randomElement()!
        }
        record(text, by: playerID)
    }

    /// Às vezes um bot agente comenta a última pista: vaga demais, óbvia demais ou fora do lugar.
    mutating func botReaction(to clue: SpyClue) {
        guard Double.random(in: 0...1) < 0.45 else { return }
        let speaker = players.filter { !$0.isHuman && $0.id != clue.playerID && $0.id != spyID }.randomElement()
        guard let speaker else { return }
        let target = player(clue.playerID).name
        let line: String?
        if location.obvious.contains(clue.text) {
            line = ["Calma, \(target), assim o espião descobre!", "Entregou demais, hein.", "Pista fácil essa."].randomElement()
        } else if SpyCatalog.generic.contains(clue.text) {
            line = ["Hum… isso serve para qualquer lugar, \(target).", "Vago, \(target). Muito vago.", "Fiquei com uma pulga atrás da orelha."].randomElement()
        } else if Self.score(clue.text, location) == 0 {
            line = ["Como assim, \(target)?", "Isso não tem nada a ver.", "Anotado, \(target)…"].randomElement()
        } else {
            line = Double.random(in: 0...1) < 0.3 ? ["Faz sentido.", "Boa.", "Concordo."].randomElement() : nil
        }
        if let line { clues.append(SpyClue(playerID: speaker.id, text: line, isReaction: true)) }
    }

    // MARK: Dedução

    /// Quanto uma pista combina com um local: óbvia 2, sutil 1, senão 0.
    static func score(_ text: String, _ loc: SpyLocation) -> Double {
        if loc.obvious.contains(text) { return 2 }
        if loc.subtle.contains(text) { return 1 }
        return 0
    }

    /// Local mais provável a partir das pistas dos outros (o que um espião deduziria).
    func bestGuess(excluding playerID: Int) -> SpyLocation? {
        let heard = spokenClues.filter { $0.playerID != playerID }.map(\.text)
        let ranked = SpyCatalog.locations
            .map { loc in (loc, heard.reduce(0) { $0 + Self.score($1, loc) }) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
        return ranked.first?.0
    }

    /// Suspeita que um agente bot tem de cada jogador: pistas que não batem com o local.
    func suspicion(of id: Int) -> Double {
        clues(of: id).reduce(0) { total, clue in
            if Self.score(clue.text, location) > 0 { return total }
            return total + (SpyCatalog.generic.contains(clue.text) ? 0.6 : 1.5)
        }
    }

    func botVote(_ botID: Int) -> Int {
        let candidates = players.filter { $0.id != botID }
        if botID == spyID {
            // O espião vota em quem pareceu mais vago, para desviar a atenção.
            let byGeneric = candidates.max { a, b in
                genericCount(a.id) + Double.random(in: 0...0.9) < genericCount(b.id) + Double.random(in: 0...0.9)
            }
            return byGeneric!.id
        }
        return candidates.max { a, b in
            suspicion(of: a.id) + Double.random(in: 0...difficulty.voteNoise) < suspicion(of: b.id) + Double.random(in: 0...difficulty.voteNoise)
        }!.id
    }

    private func genericCount(_ id: Int) -> Double {
        Double(clues(of: id).filter { SpyCatalog.generic.contains($0.text) }.count)
    }

    /// Apuração: precisa de maioria simples; empate no topo não acusa ninguém.
    static func tally(_ votes: [Int: Int]) -> Int? {
        var counts: [Int: Int] = [:]
        for target in votes.values { counts[target, default: 0] += 1 }
        let sorted = counts.sorted { $0.value > $1.value }
        guard let top = sorted.first else { return nil }
        if sorted.count > 1, sorted[1].value == top.value { return nil }
        return top.key
    }

    /// Opções de local para o palpite do espião humano.
    func guessOptions() -> [SpyLocation] {
        SpyCatalog.locations.sorted { $0.name < $1.name }
    }
}
