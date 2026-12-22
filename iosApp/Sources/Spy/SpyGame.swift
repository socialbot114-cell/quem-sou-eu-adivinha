import Combine
import Foundation

/// Resultado da checagem de uma pista digitada pelo humano.
enum SpyClueCheck: Equatable {
    case ok, tooShort, mentionsLocation, duplicate
}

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

/// Personalidade de um bot: nome exibido e estilo de fala (ex.: "Tagarela").
struct SpyPersona: Hashable {
    let name: String
    let style: String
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
        "Não sei bem como explicar, mas gosto.",
        "Hoje estou com pressa.",
        "Tem gente de todo tipo por aqui.",
        "Acho que todo mundo já passou por isso.",
        "Quem me conhece sabe que sou exigente.",
        "Isso muda de pessoa para pessoa.",
    ]

    /// Perguntas que um bot faz ao humano no interrogatório (o humano escolhe uma resposta).
    static let botQuestions: [String] = [
        "E você, costuma vir aqui sozinho?",
        "Qual foi a última vez que você esteve aqui?",
        "Você veio até aqui a pé ou de carro?",
        "O que mais te chamou atenção por aqui?",
        "Quanto tempo você costuma ficar por aqui?",
        "Você já se sentiu perdido por aqui?",
    ]

    /// Sugestões de pergunta do humano a um bot no interrogatório.
    static let suggestedQuestions: [String] = [
        "O que você costuma fazer aqui?",
        "Com quem você viria aqui?",
        "Que roupa você usaria aqui?",
        "Em que horário você vem?",
    ]

    /// Local de reserva: nunca é sorteado de fato, existe só para evitar force unwrap.
    static let fallbackLocation = SpyLocation(id: "local", name: "Local", symbol: "questionmark.circle", subtle: [], obvious: [])

    static let locations: [SpyLocation] = [
        SpyLocation(id: "padaria", name: "Padaria", symbol: "birthday.cake.fill",
                    subtle: ["O cheiro de manhã é o melhor.", "Sempre peço a mesma coisa.", "Tem fila no balcão cedo.", "Saio daqui com um saquinho de papel.", "Chego antes do pão sair do forno.", "A atendente já sabe o meu pedido."],
                    obvious: ["O pão francês sai quentinho.", "Pedi um pingado com pão na chapa."]),
        SpyLocation(id: "praia", name: "Praia", symbol: "beach.umbrella.fill",
                    subtle: ["Volto para casa cheio de areia.", "Esqueci o protetor de novo.", "O vendedor passa gritando.", "Melhor ir antes das dez.", "A pele vive queimada de sol.", "Ouço o barulho das ondas o dia inteiro."],
                    obvious: ["A água do mar estava gelada.", "Aluguei um guarda-sol e duas cadeiras."]),
        SpyLocation(id: "estadio", name: "Estádio de futebol", symbol: "sportscourt.fill",
                    subtle: ["Fico rouco no dia seguinte.", "Visto a camisa da sorte.", "O trânsito na saída é terrível.", "Pulo junto com quem nem conheço.", "Passo o jogo inteiro de pé.", "Levo bandeira e cachecol no bolso."],
                    obvious: ["O juiz roubou no segundo tempo.", "A torcida cantou o hino inteiro."]),
        SpyLocation(id: "escola", name: "Escola", symbol: "books.vertical.fill",
                    subtle: ["O sinal toca alto demais.", "Tem sempre alguém atrasado.", "O intervalo passa voando.", "Levo a mochila pesada.", "Tem fila enorme para a cantina no recreio.", "A merenda sempre tinha o mesmo gosto."],
                    obvious: ["A professora passou prova surpresa.", "Copiei a lição do quadro."]),
        SpyLocation(id: "hospital", name: "Hospital", symbol: "cross.case.fill",
                    subtle: ["Ninguém vem aqui por diversão.", "Chamam pelo nome no alto-falante.", "Tem que falar baixo.", "Esperei horas sentado.", "Tem álcool em gel em todo canto.", "Vejo gente de jaleco correndo pelo corredor."],
                    obvious: ["O médico pediu um raio-x.", "A enfermeira mediu minha pressão."]),
        SpyLocation(id: "rodoviaria", name: "Rodoviária", symbol: "bus.fill",
                    subtle: ["Confiro o horário toda hora.", "Carrego a mala para todo lado.", "Despedidas são comuns aqui.", "O café é caro e ruim.", "Ouço anúncios de partida pelo alto-falante.", "Espero o embarque sentado no banco duro."],
                    obvious: ["Meu ônibus sai da plataforma 12.", "Comprei a passagem no guichê."]),
        SpyLocation(id: "churrascaria", name: "Churrascaria", symbol: "flame.fill",
                    subtle: ["Saio daqui sem conseguir andar.", "Venho com fome de propósito.", "Não deixo espaço para salada.", "Tem sempre um aniversário na mesa ao lado.", "Pego mais uma fatia assim que o espeto passa.", "Peço a costela junto com a picanha."],
                    obvious: ["Virei a plaquinha para o verde.", "O garçom trouxe picanha de novo."]),
        SpyLocation(id: "festa-junina", name: "Festa junina", symbol: "party.popper.fill",
                    subtle: ["Uso roupa xadrez.", "Faz frio, mas ninguém liga.", "Tem brincadeira com prenda.", "Sempre tem alguém dançando torto.", "O chão de terra vira lama com a chuva.", "A fogueira esquenta a gente de longe."],
                    obvious: ["Comi pamonha e bebi quentão.", "A quadrilha começou atrasada."]),
        SpyLocation(id: "metro", name: "Metrô", symbol: "tram.fill",
                    subtle: ["Fico em pé quase sempre.", "Seguro firme na curva.", "Uso fone para passar o tempo.", "No horário de pico é apertado.", "Confiro o nome da estação a cada parada.", "Ouço a voz gravada anunciando a próxima parada."],
                    obvious: ["Desci na estação errada.", "Passei o cartão na catraca."]),
        SpyLocation(id: "aeroporto", name: "Aeroporto", symbol: "airplane",
                    subtle: ["Chego com muita antecedência.", "Tiro o cinto e o relógio.", "Tudo aqui custa o dobro.", "Fico olhando o painel.", "Passo pelo detector de metal com o celular na mão.", "Carrego o passaporte na mão o tempo todo."],
                    obvious: ["Meu voo atrasou duas horas.", "Despachei a mala no check-in."]),
        SpyLocation(id: "cinema", name: "Cinema", symbol: "film.fill",
                    subtle: ["Peço para desligarem o celular.", "Escolho a poltrona do meio.", "Fica tudo escuro de repente.", "Não gosto de quem conta o final.", "Fico lendo os créditos até o fim.", "Levo o ingresso impresso no bolso."],
                    obvious: ["Comprei pipoca grande antes da sessão.", "O trailer foi mais longo que o filme."]),
        SpyLocation(id: "academia", name: "Academia", symbol: "dumbbell.fill",
                    subtle: ["Sempre levo uma garrafinha.", "Tem espelho para todo lado.", "Segunda-feira lota.", "Saio todo suado.", "Faço alongamento antes e depois.", "Ouço o barulho das anilhas batendo."],
                    obvious: ["Fiz três séries de supino.", "O personal mandou fazer agachamento."]),
        SpyLocation(id: "salao", name: "Salão de beleza", symbol: "scissors",
                    subtle: ["Saio daqui me sentindo outra pessoa.", "Coloco a fofoca em dia.", "Mostro uma foto do que quero.", "Tem cheiro forte de produto.", "Espero sentado com uma revista na mão.", "A secadora faz barulho e eu cochilo."],
                    obvious: ["Pedi para cortar só as pontas.", "Pintei as unhas de vermelho."]),
        SpyLocation(id: "sambodromo", name: "Sambódromo", symbol: "music.note",
                    subtle: ["A arquibancada treme.", "Passo a madrugada acordado.", "Tem muito brilho para todo lado.", "Só acontece uma vez por ano.", "Canto o samba-enredo do começo ao fim.", "Sinto a bateria vibrar no peito."],
                    obvious: ["A bateria da escola foi nota dez.", "O carro alegórico quebrou na avenida."]),
        SpyLocation(id: "supermercado", name: "Supermercado", symbol: "cart.fill",
                    subtle: ["Esqueci a lista em casa.", "Sempre levo algo que não precisava.", "Escolho a fila errada.", "Confiro a validade de tudo.", "Testo amostra de queijo no corredor.", "Passo a maior parte do tempo na seção de frios."],
                    obvious: ["O carrinho veio com a roda torta.", "Passei as compras no caixa rápido."]),
        SpyLocation(id: "biblioteca", name: "Biblioteca", symbol: "book.fill",
                    subtle: ["Aqui ninguém fala alto.", "Tem prazo para devolver.", "Fico horas sem perceber.", "Cheiro de papel velho.", "Procuro o número da estante no catálogo.", "Carrego uma pilha de livros até a mesa."],
                    obvious: ["Peguei três livros emprestados.", "A bibliotecária pediu silêncio."]),
        SpyLocation(id: "posto", name: "Posto de gasolina", symbol: "fuelpump.fill",
                    subtle: ["Paro rapidinho e já vou.", "Olho o preço antes de entrar.", "Aproveito para ir ao banheiro.", "Tem uma lojinha de conveniência.", "Confiro o nível do óleo antes de sair.", "Pago com cartão sem nem descer do carro."],
                    obvious: ["Mandei completar o tanque.", "O frentista calibrou os pneus."]),
        SpyLocation(id: "feira", name: "Feira livre", symbol: "basket.fill",
                    subtle: ["O melhor é chegar cedo.", "Gritam ofertas o tempo todo.", "Dá para pechinchar.", "No fim o preço cai.", "Trago a sacola de pano de casa.", "Saio com as mãos cheias de verdura."],
                    obvious: ["Comi um pastel com caldo de cana.", "Comprei a dúzia de banana na barraca."]),
        SpyLocation(id: "zoologico", name: "Zoológico", symbol: "pawprint.fill",
                    subtle: ["As crianças adoram.", "Ando muito e canso.", "Tem placa de não alimentar.", "Alguns dormem o dia todo.", "Tiro foto de bicho que nem aparece.", "O sol da tarde deixa todo mundo lerdo."],
                    obvious: ["Os macacos fizeram a maior bagunça.", "Vi a girafa comendo folhas."]),
        SpyLocation(id: "igreja", name: "Casamento", symbol: "heart.fill",
                    subtle: ["Todo mundo arrumado demais.", "Choro sem querer.", "Espero a hora do bolo.", "Tem sempre um tio que exagera.", "Ouço a marcha nupcial na entrada.", "Danço a valsa com a mão suada."],
                    obvious: ["A noiva atrasou meia hora.", "Peguei o buquê!"]),
        SpyLocation(id: "banco", name: "Agência bancária", symbol: "banknote.fill",
                    subtle: ["Pego uma senha e espero.", "Não pode usar boné.", "O ar-condicionado é gelado.", "Saio mais pobre do que entrei.", "Passo pela porta giratória e ela apita.", "Assino um papel que nem li direito."],
                    obvious: ["O caixa eletrônico engoliu meu cartão.", "Fui ver meu extrato com o gerente."]),
        SpyLocation(id: "navio", name: "Cruzeiro", symbol: "ferry.fill",
                    subtle: ["Fico meio enjoado.", "Tem buffet o dia todo.", "Não tem para onde fugir.", "O pôr do sol é lindo daqui.", "A cabine é pequena, mas tem varanda.", "Uso uma pulseira com o número da cabine."],
                    obvious: ["O navio parou num porto novo.", "Fiquei na cabine perto do convés."]),
        SpyLocation(id: "delegacia", name: "Delegacia", symbol: "shield.fill",
                    subtle: ["Ninguém está de bom humor.", "Assino um monte de papel.", "Espero alguém me chamar.", "Prefiro nunca voltar aqui.", "Tem cheiro de café requentado.", "Tem um cartaz de procurado na parede."],
                    obvious: ["Registrei um boletim de ocorrência.", "O delegado tomou meu depoimento."]),
        SpyLocation(id: "parque", name: "Parque de diversões", symbol: "ferriswheel",
                    subtle: ["Grito sem vergonha.", "Fila longa para pouco tempo.", "Tem cheiro de algodão-doce.", "Saio com o estômago revirado.", "Compro a pulseira para usar tudo o dia.", "Tiro foto na frente do brinquedo."],
                    obvious: ["A montanha-russa deu três loopings.", "Andei na roda-gigante lá no alto."]),
        SpyLocation(id: "restaurante-japones", name: "Restaurante japonês", symbol: "fish.fill",
                    subtle: ["Ainda não sei usar direito.", "Peço sempre o combinado.", "Tem que pedir de pouco em pouco.", "Exagero no molho.", "O shoyu fica sempre na mesa.", "Pego o gengibre com o palito."],
                    obvious: ["O sushiman preparou o temaki na hora.", "Comi sashimi com hashi."]),
        SpyLocation(id: "show", name: "Show de música", symbol: "music.mic",
                    subtle: ["Canto tudo errado e nem ligo.", "Chego cedo para ficar na frente.", "Meu ouvido zumbe depois.", "Filmo tudo com o celular.", "Fico espremido entre desconhecidos.", "Compro camiseta da turnê na saída."],
                    obvious: ["O cantor pediu para todos pularem.", "A banda tocou o bis."]),
        SpyLocation(id: "boteco", name: "Boteco", symbol: "wineglass.fill",
                    subtle: ["Sento na mesa da calçada.", "Divido a conta com a turma toda.", "A TV passa o jogo sem som.", "Saio de lá com o papo em dia."],
                    obvious: ["Pedi uma porção de torresmo com cerveja.", "O garçom trouxe bolinho de bacalhau de tira-gosto."]),
        SpyLocation(id: "lan-house", name: "Lan house", symbol: "gamecontroller.fill",
                    subtle: ["Uso o fone com o volume no máximo.", "Quem perde paga a próxima hora.", "O teclado fica meio grudento.", "Levanto a mão para pedir uma pausa."],
                    obvious: ["Paguei a hora no balcão e peguei a senha do computador.", "Meu time perdeu a partida por causa do ping."]),
        SpyLocation(id: "dentista", name: "Consultório odontológico", symbol: "stethoscope",
                    subtle: ["Fico de boca aberta por um tempo.", "Sinto arrepio só de ouvir a broca.", "Saio com a boca dormente.", "Escovo os dentes antes de chegar."],
                    obvious: ["A dentista pediu uma radiografia da arcada.", "Tomei anestesia na gengiva e fiz uma restauração."]),
        SpyLocation(id: "hotel-fazenda", name: "Hotel fazenda", symbol: "leaf.fill",
                    subtle: ["Acordo com o canto do galo.", "Tem piscina de água quente.", "Almoço comida caseira com a família toda.", "O café da manhã é farto demais."],
                    obvious: ["Montei num cavalo manso pela trilha.", "Ordenhei a vaca logo cedo."]),
        SpyLocation(id: "acampamento", name: "Acampamento", symbol: "tent.fill",
                    subtle: ["Durmo com barulho de grilo.", "O banho é de caneca com água fria.", "Acordo com o orvalho na barraca.", "Ando sempre com lanterna de cabeça."],
                    obvious: ["Montei a barraca debaixo de chuva.", "Assei marshmallow na fogueira."]),
        SpyLocation(id: "bloco-carnaval", name: "Bloco de carnaval", symbol: "megaphone.fill",
                    subtle: ["Fico com a camisa grudada de suor.", "Canto marchinha sem saber a letra.", "Tem vendedor de cerveja em cada esquina.", "O trio elétrico passa sem avisar."],
                    obvious: ["O samba-enredo tocou no carro de som.", "Fiquei todo coberto de confete e serpentina."]),
        SpyLocation(id: "pet-shop", name: "Pet shop", symbol: "dog.fill",
                    subtle: ["Tem cheiro de ração no ar.", "Ouço latido assim que entro.", "Saio sempre com um brinquedo a mais.", "Fico olhando os filhotes na vitrine."],
                    obvious: ["O tosador deixou meu cachorro cheiroso.", "Comprei areia higiênica para o gato."]),
        SpyLocation(id: "oficina", name: "Oficina mecânica", symbol: "wrench.and.screwdriver.fill",
                    subtle: ["O cheiro de óleo não sai da roupa.", "Ouço o compressor o tempo todo.", "Fico olhando o mecânico trabalhar.", "Sempre volto com a mesma queixa."],
                    obvious: ["Troquei o óleo e o filtro.", "O mecânico apertou as pastilhas de freio."]),
        SpyLocation(id: "chacara", name: "Chácara", symbol: "house.fill",
                    subtle: ["Churrasqueira no fundo do quintal.", "Como manga direto do pé.", "Acordo com os galos cantando.", "A grama precisa de corte toda semana."],
                    obvious: ["Colhi laranja no pomar.", "Nadei na piscina de azulejo azul."]),
        SpyLocation(id: "rodizio-pizza", name: "Rodízio de pizza", symbol: "fork.knife",
                    subtle: ["Peço sempre a de calabresa.", "Tem sobremesa no fim do buffet.", "Saio pensando na digestão.", "Conto quantos pedaços já comi."],
                    obvious: ["O pizzaiolo trouxe a pizza de borda recheada.", "Comi quatro pedaços de mussarela."]),
        SpyLocation(id: "karaoke", name: "Karaokê", symbol: "mic.fill",
                    subtle: ["Escolho música que não sei cantar.", "Fico vermelho quando chamam meu nome.", "A letra passa na telinha.", "Ninguém presta atenção até eu acabar."],
                    obvious: ["Cantei a música inteira com o microfone sem fio.", "Fiz dueto com o cara da mesa ao lado."]),
        SpyLocation(id: "museu", name: "Museu", symbol: "building.columns.fill",
                    subtle: ["Ando devagar e leio todas as plaquinhas.", "Os guardas ficam de olho em tudo.", "Os pés doem no fim do passeio.", "Ouço o guia explicando em voz alta."],
                    obvious: ["Vi o esqueleto de dinossauro no salão principal.", "Tirei foto de uma pintura, mas era proibido."]),
        SpyLocation(id: "cartorio", name: "Cartório", symbol: "doc.text.fill",
                    subtle: ["Levo a cópia junto com o original.", "Assino em todas as páginas.", "Confiro duas vezes se trouxe os documentos.", "Preciso de um selo para cada papel."],
                    obvious: ["Reconheci firma da minha assinatura.", "Tirei duas vias da certidão de nascimento."]),
        SpyLocation(id: "mercado-municipal", name: "Mercado municipal", symbol: "building.2.fill",
                    subtle: ["Tem cheiro de peixe fresco logo cedo.", "Sempre volto com sacola cheia de queijo.", "Os boxes são todos apertados.", "Levo sacola de pano para tudo."],
                    obvious: ["Comprei um queijo minas na banca de frios.", "O peixeiro limpou a tilápia na hora."]),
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
        case .facil: "Bots distraídos, impostor desajeitado."
        case .normal: "Uma mesa equilibrada."
        case .dificil: "Bots atentos e um impostor que blefa bem."
        }
    }
}

struct SpyPlayer: Identifiable, Hashable {
    let id: Int
    let name: String
    let isHuman: Bool
}

/// Tipo de fala na mesa. Só `.clue` entra na dedução (a resposta do humano a uma pergunta também é `.clue`).
enum SpyMessageKind: Hashable {
    case clue, reaction, question, answer
}

struct SpyClue: Identifiable, Hashable {
    let id = UUID()
    let playerID: Int
    let text: String
    var kind: SpyMessageKind = .clue

    var isReaction: Bool { kind == .reaction }
}

/// Comentário de bot já sorteado: a view pode trocar a fala pela versão da IA.
struct SpyReactionPlan {
    let speakerID: Int
    /// Nome a quem o comentário se dirige; nil quando a pista é do humano.
    let target: String?
    /// Veredito para a IA: "óbvia", "vaga", "fora do lugar" ou "boa".
    let verdict: String
    /// Fala de reserva (sem IA), já com o nome preenchido.
    let fallback: String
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

/// Partida contra bots. Classe observável: pistas, suspeita, defesas e a dica avisam a tela ao mudar.
@MainActor
final class SpyGame: ObservableObject {
    static let botNames = ["Bia", "Léo", "Duda", "Caio", "Nina", "Theo"]
    static let rounds = 2

    /// Estilo de cada bot. Define o tom das reações e do comentário.
    nonisolated static let personas: [SpyPersona] = [
        SpyPersona(name: "Bia", style: "Desconfiada"),
        SpyPersona(name: "Léo", style: "Tagarela"),
        SpyPersona(name: "Duda", style: "Calmo"),
        SpyPersona(name: "Caio", style: "Brincalhão"),
        SpyPersona(name: "Nina", style: "Analítica"),
        SpyPersona(name: "Theo", style: "Tímido"),
    ]

    /// Estilo (ex.: "Tagarela") de um bot pelo nome. Nomes desconhecidos viram "Calmo".
    nonisolated static func persona(for name: String) -> String {
        personas.first { $0.name == name }?.style ?? "Calmo"
    }

    let players: [SpyPlayer]
    let location: SpyLocation
    let spyID: Int
    let difficulty: SpyDifficulty
    @Published private(set) var clues: [SpyClue] = []
    private var usedTexts: Set<String> = []

    /// Suspeita de cada jogador, 0...1, chave = id em texto. Começa em 0.2 e muda a cada pista ou defesa.
    @Published private(set) var suspicion: [String: Double] = [:]
    /// Defesa de cada jogador acusado (chave = id em texto), uma frase.
    @Published private(set) var accusedDefenses: [String: String] = [:]
    /// Dica curta para o humano antes de digitar a pista.
    @Published private(set) var userClueDraftHint: String?
    /// Últimas falas digitadas pelo humano, por bot (até 3), para retomar assuntos.
    private(set) var memories: [Int: [String]] = [:]
    private var userClueCount = 0
    private var lastBotQuestionAt = -10

    init(botCount: Int, difficulty: SpyDifficulty = .normal) {
        self.difficulty = difficulty
        var list = [SpyPlayer(id: 0, name: "Você", isHuman: true)]
        let count = min(max(botCount, 0), Self.botNames.count)
        for (index, name) in Self.botNames.shuffled().prefix(count).enumerated() {
            list.append(SpyPlayer(id: index + 1, name: name, isHuman: false))
        }
        players = list
        location = SpyCatalog.locations.randomElement() ?? SpyCatalog.fallbackLocation
        spyID = list.randomElement()?.id ?? 0
        suspicion = Dictionary(uniqueKeysWithValues: list.map { (String($0.id), 0.2) })
        for bot in list where !bot.isHuman { memories[bot.id] = [] }
        userClueDraftHint = engineDraftHint()
    }

    var humanIsSpy: Bool { spyID == 0 }
    var bots: [SpyPlayer] { players.filter { !$0.isHuman } }

    /// Termos que a IA não pode citar numa fala: o nome do local e as palavras longas dele.
    var locationTerms: [String] {
        let words = location.name
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
            .filter { $0.count > 3 }
        return [location.name] + words
    }
    func player(_ id: Int) -> SpyPlayer {
        players.first { $0.id == id } ?? SpyPlayer(id: id, name: "Jogador", isHuman: false)
    }
    /// Pistas de um jogador (inclui a resposta do humano a uma pergunta, que conta como pista).
    func clues(of id: Int) -> [SpyClue] { clues.filter { $0.playerID == id && $0.kind == .clue } }
    /// Todas as pistas ditas até agora.
    var spokenClues: [SpyClue] { clues.filter { $0.kind == .clue } }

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
            options.append(SpyClueOption(text: o, hint: "Óbvia: ajuda o impostor"))
        }
        if let g = SpyCatalog.generic.shuffled().first(where: { !usedTexts.contains($0) }) {
            options.append(SpyClueOption(text: g, hint: "Vaga: pode parecer impostor"))
        }
        return options.shuffled()
    }

    func record(_ text: String, by playerID: Int) {
        say(text, by: playerID, kind: .clue)
    }

    /// Publica uma fala na mesa. Pistas e respostas ficam marcadas como ditas, para não se repetirem.
    /// Pistas e respostas também ajustam a suspeita de quem falou (só o motor calcula).
    func say(_ text: String, by playerID: Int, kind: SpyMessageKind) {
        let isClueLike = kind == .clue || kind == .answer
        if isClueLike { usedTexts.insert(text) }
        clues.append(SpyClue(playerID: playerID, text: text, kind: kind))
        if isClueLike { updateSuspicion(after: text, by: playerID) }
    }

    /// Suspeita de quem falou. O impostor é julgado pela plausibilidade; os agentes, pela especificidade.
    private func updateSuspicion(after text: String, by playerID: Int) {
        let score = playerID == spyID
            ? plausibility(of: text, excluding: playerID)
            : specificity(of: text)
        adjustSuspicion(playerID, by: score, weight: 0.25)
    }

    /// Move a suspeita para cima quando a fala é vaga (score baixo) e para baixo quando é específica ou plausível.
    private func adjustSuspicion(_ id: Int, by score: Double, weight: Double) {
        let key = String(id)
        let current = suspicion[key] ?? 0.2
        suspicion[key] = Self.clamp(current + (0.5 - score) * weight)
    }

    /// Suspeita atual de um jogador (0...1). Jogador desconhecido começa em 0.2.
    func suspicionValue(_ id: Int) -> Double {
        suspicion[String(id)] ?? 0.2
    }

    static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }

    // MARK: Pistas digitadas pelo humano

    /// Palavras que não contam como pista: conectivos e termos muito comuns (sem acento, em minúsculas).
    private static let stopwords: Set<String> = [
        "para", "pela", "pelo", "com", "sem", "uma", "umas", "uns", "mais", "menos", "isso", "esse", "essa",
        "este", "esta", "aqui", "tudo", "todo", "todos", "todas", "muito", "muita", "sempre", "nunca", "quando",
        "depois", "antes", "onde", "como", "que", "nao", "sobre", "mesmo", "mesma", "coisa", "coisas", "algo",
        "alguma", "alguem", "lugar", "pessoa", "pessoas", "vezes", "acho", "tenho", "tinha", "foi", "fui",
        "estou", "estava", "sao", "meu", "minha", "seu", "sua", "dele", "dela", "nos", "eles", "elas", "voce",
        "ainda", "tambem", "porque", "entao", "hoje", "ontem", "toda", "cada", "pode", "podia", "gente",
        "essas", "esses", "aquele", "aquela", "pra",
    ]

    /// Palavras de quatro letras ou mais, sem acento e sem caixa, fora as de parada.
    static func keywords(_ text: String) -> Set<String> {
        let words = AITextRules.fold(text)
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
        return Set(words.filter { $0.count >= 4 && !Self.stopwords.contains($0) })
    }

    /// Palavras-chave de todas as pistas (óbvias e sutis) de um local.
    private func keywordSet(for loc: SpyLocation) -> Set<String> {
        Self.keywords((loc.subtle + loc.obvious).joined(separator: " "))
    }

    /// Termos que nenhuma fala de IA pode conter: o local e a palavra "espião" (a IA diz "impostor").
    var moderationTerms: [String] { locationTerms + ["espião"] }

    /// Checa a pista digitada. Agente não pode citar o local; o impostor não conhece o local, então nunca é barrado por isso.
    /// Repetida é a mesma pista já dita na partida (sem caixa, acento, pontuação nem espaço).
    func validateUserClue(_ text: String) -> SpyClueCheck {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.filter({ $0.isLetter }).count >= 3 else { return .tooShort }
        if !humanIsSpy, AITextRules.mentions(clean, any: locationTerms) { return .mentionsLocation }
        let key = Self.letterKey(clean)
        if spokenClues.contains(where: { Self.sameClue(Self.letterKey($0.text), key) }) { return .duplicate }
        return .ok
    }

    private static func letterKey(_ text: String) -> String {
        AITextRules.fold(text).filter({ $0.isLetter })
    }

    /// Mesma pista: igual, ou quase igual (uma contém a outra e a diferença é pequena).
    private static func sameClue(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let shorter = min(a.count, b.count)
        let longer = max(a.count, b.count)
        guard shorter >= 12, Double(shorter) / Double(longer) >= 0.85 else { return false }
        return a.contains(b) || b.contains(a)
    }

    /// Especificidade para o agente: 1 = fato do local, 0.9 = palavra do local, 0.5 = detalhe sem fato conhecido, 0.15 = vaga.
    func specificity(of text: String) -> Double {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if location.subtle.contains(clean) || location.obvious.contains(clean) { return 1 }
        let words = Self.keywords(clean)
        if !keywordSet(for: location).isDisjoint(with: words) { return 0.9 }
        let generic = Self.keywords(SpyCatalog.generic.joined(separator: " "))
        if words.count >= 4, generic.isDisjoint(with: words) { return 0.5 }
        return 0.15
    }

    /// Plausibilidade para o impostor: a pista parece de quem conhece um dos locais que os outros mais sugerem.
    /// 0.8 sim, 0.2 não, 0.5 sem dados suficientes.
    func plausibility(of text: String, excluding playerID: Int) -> Double {
        let words = Self.keywords(text)
        let guesses = Array(sharedLocations(excluding: playerID).prefix(3))
        guard !guesses.isEmpty else { return 0.5 }
        let fits = guesses.contains(where: { !keywordSet(for: $0).isDisjoint(with: words) })
        return fits ? 0.8 : 0.2
    }

    /// Registra a pista digitada (ou sugerida) pelo humano: fala, suspeita, contagem e dica do motor.
    /// Não gera reações nem perguntas: a tela faz os bots falarem com as bolinhas
    /// (`humanClueReactionPlan` + `userReactionLine`, depois `questionAsker` + `botQuestionLine`).
    /// Devolve a fala publicada, ou nil se a pista for barrada por `validateUserClue`.
    func submitUserClue(_ text: String) -> SpyClue? {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validateUserClue(clean) == .ok else { return nil }
        say(clean, by: 0, kind: .clue)
        userClueCount += 1
        // Já guarda a fala: as falas anteriores (sem esta) são as que `priorMemory` devolve.
        remember(clean)
        userClueDraftHint = engineDraftHint()
        return clues.last
    }

    /// Quem comenta a pista que o humano acabou de dar: sempre um bot que não é o impostor. O veredito vem do score do motor.
    func humanClueReactionPlan(for clue: SpyClue) -> SpyReactionPlan? {
        let text = clue.text
        let score = humanIsSpy ? plausibility(of: text, excluding: 0) : specificity(of: text)
        let pool = players.filter { !$0.isHuman && $0.id != spyID }
        guard let speaker = (pool.isEmpty ? bots : pool).randomElement() else { return nil }
        let kind: ReactionKind
        if !humanIsSpy, location.obvious.contains(text) {
            kind = .tooObvious
        } else if score >= 0.8 {
            kind = .fits
        } else if score <= 0.2 {
            kind = .tooVague
        } else {
            kind = humanIsSpy ? .offTopic : .fits
        }
        let lines = Self.reactionLines(kind, tone: Self.tone(of: speaker.name)).filter { !$0.contains("{alvo}") }
        guard let line = lines.randomElement() else { return nil }
        return SpyReactionPlan(speakerID: speaker.id, target: nil, verdict: Self.verdict(kind), fallback: line)
    }

    /// Fala de um bot ao texto real do humano: IA (com as falas anteriores dele, sem o local) ou a fala de reserva.
    /// Não grava nada; a tela publica a fala com as bolinhas.
    func userReactionLine(_ plan: SpyReactionPlan, about text: String) async -> String {
        let speaker = player(plan.speakerID)
        let forbidden = moderationTerms
        if GameAI.shared.isAvailable {
            let raw = await GameAI.shared.userReaction(
                persona: Self.persona(for: speaker.name),
                speaker: speaker.name,
                userText: text,
                verdict: plan.verdict,
                memory: priorMemory(for: speaker.id),
                forbidden: forbidden
            )
            if let line = Self.safeLine(raw, maxLength: 90, forbidden: forbidden) {
                return line
            }
        }
        return plan.fallback
    }

    /// Fala da IA só vale se for curta e não citar o local nem "espião". Caso contrário, nil (entra a reserva).
    private static func safeLine(_ raw: String?, maxLength: Int, forbidden: [String]) -> String? {
        guard let line = AITextRules.clean(raw), line.count <= maxLength else { return nil }
        guard !AITextRules.mentions(line, any: forbidden) else { return nil }
        return line
    }

    /// Quem faz uma pergunta ao humano logo depois da pista dele: no máximo a cada 3 pistas e com 30% de chance.
    /// Chamar uma vez por pista do humano (marca o intervalo). Nil se ninguém pergunta desta vez.
    func questionAsker() -> SpyPlayer? {
        guard userClueCount - lastBotQuestionAt >= 3, Double.random(in: 0...1) < 0.3 else { return nil }
        guard let asker = bots.randomElement() else { return nil }
        lastBotQuestionAt = userClueCount
        return asker
    }

    /// Pergunta de um bot ao humano sobre a pista dele: IA (tem de terminar com "?") ou a pergunta de reserva.
    /// Não grava nada; a tela publica a pergunta com as bolinhas.
    func botQuestionLine(from asker: SpyPlayer, about text: String) async -> String {
        let forbidden = moderationTerms
        let past = priorMemory(for: asker.id)
        if GameAI.shared.isAvailable {
            let raw = await GameAI.shared.botQuestion(
                persona: Self.persona(for: asker.name),
                speaker: asker.name,
                userText: text,
                memory: past,
                forbidden: forbidden
            )
            if let line = Self.safeLine(raw, maxLength: 90, forbidden: forbidden), line.hasSuffix("?") {
                return line
            }
        }
        if let earlier = past.first, !AITextRules.mentions(earlier, any: forbidden) {
            return "Antes você falou de \(earlier.prefix(40)). Era isso mesmo?"
        }
        return Self.questionLines.randomElement() ?? "Você tem certeza disso mesmo?"
    }

    /// Perguntas de reserva dos bots (usadas sem IA).
    private static let questionLines: [String] = [
        "Você disse isso de propósito?",
        "Dá para explicar melhor o que você quis dizer?",
        "Você já esteve nesse lugar ou só ouviu falar?",
        "Isso veio de alguma experiência sua?",
        "Qual parte você mais curtiu?",
        "Você tem certeza disso mesmo?",
    ]

    /// Guarda a fala digitada pelo humano na memória de cada bot (as três últimas).
    private func remember(_ text: String) {
        for bot in bots {
            var list = memories[bot.id] ?? []
            list.append(text)
            memories[bot.id] = Array(list.suffix(3))
        }
    }

    /// Memória de um bot: as últimas falas digitadas pelo humano.
    func memory(for id: Int) -> [String] {
        memories[id] ?? []
    }

    /// Falas anteriores do humano para um bot, sem a última (a pista que acabou de ser registrada por `submitUserClue`).
    private func priorMemory(for id: Int) -> [String] {
        Array(memory(for: id).dropLast())
    }

    /// Dica do motor para o próximo turno do humano. A IA só reescreve a dica, sem mudar o sentido.
    private func engineDraftHint() -> String {
        if humanIsSpy {
            return suspicionValue(0) >= 0.5
                ? "Os bots estão de olho em você. Diga algo parecido com o que já se ouviu."
                : "Ouça os outros e seja parecido."
        }
        let lastOwn = spokenClues.last(where: { $0.playerID == 0 })
        if let lastOwn = lastOwn, specificity(of: lastOwn.text) <= 0.2 {
            return "Dica vaga demais já levanta suspeita."
        }
        if suspicionValue(0) >= 0.5 {
            return "Os bots estão desconfiando de você. Seja mais concreto, sem entregar o local."
        }
        return "Uma pista sutil basta. Detalhe demais entrega o local."
    }

    /// Reescreve a dica do motor com a IA, em paralelo com as falas dos bots. Só troca se a dica ainda for a mesma
    /// (o humano pode ter jogado de novo enquanto a IA pensava) e a reescrita for curta; senão, fica a do motor.
    func polishDraftHint() async {
        let hint = engineDraftHint()
        guard GameAI.shared.isAvailable else { return }
        guard let rewritten = await GameAI.shared.rephrase(hint, style: "dica curta e animada para quem vai digitar uma pista", forbidden: moderationTerms) else {
            return
        }
        guard engineDraftHint() == hint, rewritten.count <= 90 else { return }
        userClueDraftHint = rewritten
    }

    /// Pista de reserva de um bot, escolhida pelo próprio engine (usada sem IA ou se a IA falhar).
    func fallbackClue(for playerID: Int) -> String {
        playerID == spyID ? spyClueText(for: playerID) : agentClueText()
    }

    /// Textos que um bot pode dizer. Todos vêm do catálogo e ainda não foram ditos,
    /// então a IA só escolhe entre opções válidas e nunca escreve a pista.
    func clueCandidates(for playerID: Int) -> [String] {
        var pool: [String] = []
        if playerID == spyID {
            if spokenClues.count >= 2 {
                let guesses: [SpyLocation] = difficulty == .dificil
                    ? Array(sharedLocations(excluding: playerID).prefix(3))
                    : (bestGuess(excluding: playerID).map { [$0] } ?? [])
                for loc in guesses { pool += unusedSample(loc.subtle, 1) }
            }
            pool += unusedSample(SpyCatalog.generic, 1)
        } else {
            pool += unusedSample(location.subtle, 2)
            if difficulty != .dificil { pool += unusedSample(location.obvious, 1) }
            pool += unusedSample(SpyCatalog.generic, 1)
        }
        var seen: Set<String> = []
        return pool.filter { seen.insert($0).inserted }
    }

    /// Até `count` textos do grupo que ainda não foram ditos, em ordem aleatória.
    private func unusedSample(_ pool: [String], _ count: Int) -> [String] {
        Array(pool.filter { !usedTexts.contains($0) }.shuffled().prefix(count))
    }

    /// Três respostas para a pergunta de um bot. Agente: sutil, óbvia e vaga. Espião: uma mistura de locais.
    func replyOptions() -> [SpyClueOption] {
        if humanIsSpy {
            let shuffled = SpyCatalog.locations.shuffled()
            let texts = unusedSample(shuffled.first?.subtle ?? [], 1)
                + unusedSample(shuffled.dropFirst().first?.obvious ?? [], 1)
                + unusedSample(SpyCatalog.generic, 1)
            return texts.map { SpyClueOption(text: $0, hint: nil) }
        }
        return [
            unusedSample(location.subtle, 1).first.map { SpyClueOption(text: $0, hint: "Sutil") },
            unusedSample(location.obvious, 1).first.map { SpyClueOption(text: $0, hint: "Óbvia: ajuda o impostor") },
            unusedSample(SpyCatalog.generic, 1).first.map { SpyClueOption(text: $0, hint: "Vaga: pode parecer impostor") },
        ].compactMap { $0 }
    }

    /// Resposta de reserva a uma pergunta: o agente cita uma pista sutil ainda não dita; o espião diz algo genérico.
    func cannedAnswer(isSpy: Bool) -> String {
        if !isSpy, let subtle = unusedSample(location.subtle, 1).first { return subtle }
        return unusedSample(SpyCatalog.generic, 1).first ?? "Hum, deixa eu pensar."
    }

    /// Pista de um agente bot. Quanto mais difícil, menos ele entrega a óbvia (ver `agentChances`).
    private func agentClueText() -> String {
        let chances = agentChances
        let roll = Double.random(in: 0...1)
        let preferred: [String]
        if roll < chances.obvious {
            preferred = location.obvious
        } else if roll < chances.obvious + chances.generic {
            preferred = SpyCatalog.generic
        } else {
            preferred = location.subtle
        }
        // Sem pista preferida disponível: sutil antes de genérica, e a óbvia só como último recurso.
        return firstUnused(preferred)
            ?? firstUnused(location.subtle)
            ?? firstUnused(SpyCatalog.generic)
            ?? firstUnused(location.obvious)
            ?? SpyCatalog.generic.first
            ?? ""
    }

    /// Chances de um agente bot escolher pista óbvia ou genérica; o restante é sutil.
    private var agentChances: (obvious: Double, generic: Double) {
        switch difficulty {
        case .facil: return (obvious: 0.25, generic: 0.15)
        case .normal: return (obvious: 0.16, generic: 0.12)
        case .dificil: return (obvious: 0.05, generic: 0.10)
        }
    }

    /// Pista do espião bot. No fácil e no normal ele copia uma sutil do local mais provável;
    /// no difícil prefere os locais que mais se repetem nas pistas ouvidas.
    private func spyClueText(for playerID: Int) -> String {
        let generic = firstUnused(SpyCatalog.generic) ?? SpyCatalog.generic.first ?? ""
        guard spokenClues.count >= 2, Double.random(in: 0...1) < difficulty.spyMimic else { return generic }
        let candidates: [SpyLocation]
        if difficulty == .dificil {
            candidates = Array(sharedLocations(excluding: playerID).prefix(3))
        } else {
            candidates = bestGuess(excluding: playerID).map { [$0] } ?? []
        }
        for loc in candidates {
            if let subtle = firstUnused(loc.subtle) { return subtle }
        }
        return generic
    }

    /// Primeira pista do grupo que ainda não foi dita (em ordem aleatória).
    private func firstUnused(_ pool: [String]) -> String? {
        pool.shuffled().first { !usedTexts.contains($0) }
    }

    // MARK: Reações

    private enum ReactionKind { case tooObvious, tooVague, offTopic, fits }
    private enum ReactionTone { case skeptical, chatty, quiet }

    /// Às vezes um bot agente comenta a última pista: vaga demais, óbvia demais ou fora do lugar.
    /// Chance total de comentário: cerca de 40%. O tom depende do estilo do bot.
    /// Devolve o plano (quem fala, veredito para a IA e a fala de reserva); nil se ninguém comenta.
    func reactionPlan(to clue: SpyClue) -> SpyReactionPlan? {
        guard clue.kind == .clue, Double.random(in: 0...1) < 0.4 else { return nil }
        let speakers = players.filter { !$0.isHuman && $0.id != clue.playerID && $0.id != spyID }
        guard let speaker = speakers.randomElement() else { return nil }
        let kind: ReactionKind
        if location.obvious.contains(clue.text) {
            kind = .tooObvious
        } else if SpyCatalog.generic.contains(clue.text) {
            kind = .tooVague
        } else if Self.score(clue.text, location) == 0 {
            kind = .offTopic
        } else {
            kind = .fits
        }
        // Quando a pista é do jogador humano, usa só falas sem nome ("Você" não funciona como vocativo).
        let author = player(clue.playerID)
        let target: String? = author.isHuman ? nil : author.name
        let lines = Self.reactionLines(kind, tone: Self.tone(of: speaker.name))
            .filter { target != nil || !$0.contains("{alvo}") }
        guard let line = lines.randomElement() else { return nil }
        return SpyReactionPlan(
            speakerID: speaker.id,
            target: target,
            verdict: Self.verdict(kind),
            fallback: line.replacingOccurrences(of: "{alvo}", with: target ?? "")
        )
    }

    private static func verdict(_ kind: ReactionKind) -> String {
        switch kind {
        case .tooObvious: "óbvia"
        case .tooVague: "vaga"
        case .offTopic: "fora do lugar"
        case .fits: "boa"
        }
    }

    private static func tone(of name: String) -> ReactionTone {
        switch persona(for: name) {
        case "Desconfiada", "Analítica": return .skeptical
        case "Tagarela", "Brincalhão": return .chatty
        default: return .quiet
        }
    }

    private static func reactionLines(_ kind: ReactionKind, tone: ReactionTone) -> [String] {
        switch (tone, kind) {
        case (.skeptical, .tooObvious):
            return ["Calma, {alvo}, assim o impostor descobre!", "Desconfio de pista tão direta.", "Entregou demais, hein."]
        case (.skeptical, .tooVague):
            return ["Vago demais, {alvo}. Não me convence.", "Isso serve para qualquer lugar.", "Hum… não diz nada de útil."]
        case (.skeptical, .offTopic):
            return ["Como assim, {alvo}? Não bate com nada.", "Isso não tem nada a ver com o resto.", "Anotado, mas não encaixa."]
        case (.skeptical, .fits):
            return ["Faz sentido.", "Bate com o que eu já ouvi.", "Boa pista, {alvo}."]
        case (.chatty, .tooObvious):
            return ["Ai, {alvo}, falou tudo de uma vez!", "Uau, foi direto ao ponto, hein!", "Hahaha, entregou de bandeja!"]
        case (.chatty, .tooVague):
            return ["Ué, {alvo}, isso serve pra tudo, kkk.", "Isso serve pra qualquer lugar, hahaha.", "Nem sei o que responder a isso!"]
        case (.chatty, .offTopic):
            return ["Peraí, {alvo}, isso não tem nada a ver!", "Eita, saiu totalmente do assunto.", "Hahaha, perdeu o rumo, {alvo}?"]
        case (.chatty, .fits):
            return ["Boa! Isso combina direitinho.", "Isso me lembrou de um monte de coisa!", "Adoro essa pista, {alvo}!"]
        case (.quiet, .tooObvious):
            return ["{alvo}, cuidado com o que revela.", "Acho que foi longe demais.", "Hum, bem direto."]
        case (.quiet, .tooVague):
            return ["Isso é bem genérico, {alvo}.", "Hum… pode ser qualquer lugar.", "Pouca coisa para pensar aqui."]
        case (.quiet, .offTopic):
            return ["Não sei se isso combina…", "Talvez eu esteja perdido, mas isso não encaixa.", "Anotei, mas fiquei na dúvida, {alvo}."]
        case (.quiet, .fits):
            return ["Concordo.", "Isso faz sentido, sim.", "Boa pista, {alvo}."]
        }
    }

    // MARK: Dedução

    /// Quanto uma pista combina com um local: óbvia 2, sutil 1, senão 0.
    static func score(_ text: String, _ loc: SpyLocation) -> Double {
        if loc.obvious.contains(text) { return 2 }
        if loc.subtle.contains(text) { return 1 }
        return 0
    }

    /// Locais ordenados pela soma de pontos das pistas dos outros (só os que pontuaram).
    func rankedLocations(excluding playerID: Int) -> [SpyLocation] {
        let heard = spokenClues.filter { $0.playerID != playerID }.map(\.text)
        return SpyCatalog.locations
            .map { loc -> (SpyLocation, Double) in
                (loc, heard.reduce(0.0) { $0 + Self.score($1, loc) })
            }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
    }

    /// Local mais provável a partir das pistas dos outros (o que um espião deduziria).
    func bestGuess(excluding playerID: Int) -> SpyLocation? {
        rankedLocations(excluding: playerID).first
    }

    /// Locais ordenados por quantas pistas dos outros combinam com eles (desempate pelos pontos).
    func sharedLocations(excluding playerID: Int) -> [SpyLocation] {
        let heard = spokenClues.filter { $0.playerID != playerID }.map(\.text)
        return SpyCatalog.locations
            .map { loc -> (SpyLocation, Int, Double) in
                let shared = heard.filter { Self.score($0, loc) > 0 }.count
                return (loc, shared, heard.reduce(0.0) { $0 + Self.score($1, loc) })
            }
            .filter { $0.1 > 0 }
            .sorted { ($0.1, $0.2) > ($1.1, $1.2) }
            .map { $0.0 }
    }

    /// Palpite final do espião bot (último recurso antes da votação).
    func spyBotFinalGuess() -> SpyLocation? {
        bestGuess(excluding: spyID)
    }

    /// Confiança de 0 a 1 de que `id` é o espião: a suspeita dele dividida pela do jogador mais suspeito.
    func confidence(for id: Int) -> Double {
        let top = players.map { suspicionValue($0.id) }.max() ?? 0
        guard top > 0 else { return 0 }
        return Self.clamp(suspicionValue(id) / top)
    }

    func botVote(_ botID: Int) -> Int {
        let candidates = players.filter { $0.id != botID }
        if botID == spyID {
            // O espião vota em quem pareceu mais vago, para desviar a atenção.
            let byGeneric = candidates.max { a, b in
                genericCount(a.id) + Double.random(in: 0...0.9) < genericCount(b.id) + Double.random(in: 0...0.9)
            }
            return byGeneric?.id ?? botID
        }
        let accused = candidates.max { a, b in
            suspicionValue(a.id) + Double.random(in: 0...difficulty.voteNoise) < suspicionValue(b.id) + Double.random(in: 0...difficulty.voteNoise)
        }
        return accused?.id ?? botID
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

    // MARK: Defesas (antes da votação)

    /// Defesas de reserva do impostor (blefe vago).
    private static let bluffDefenses: [String] = [
        "Quem é mais vago aqui? Eu só fui sincero.",
        "Calma, todo mundo tem um jeito de falar, não é crime.",
        "Acusar sem prova é fácil. Qual pista te convenceu?",
        "Eu até entendo a dúvida, mas vou seguir com a minha.",
        "Minha pista é tão boa quanto a sua, só que mais curta.",
        "Não vou cair nessa armadilha de discutir sem sentido.",
    ]

    /// Defesas de reserva de um agente (honestas e diretas).
    private static let honestDefenses: [String] = [
        "Não fui eu, juro. Falei só o que vi por aqui.",
        "Acho que você está olhando para a pessoa errada.",
        "Minhas pistas são normais, quem acha isso não prestou atenção.",
        "Se eu fosse o impostor, não teria dado essa pista.",
        "Tenho certeza do que disse. Pode perguntar de novo.",
        "Vou continuar falando normalmente, acredite em mim.",
    ]

    /// Defesas de reserva de um colega que sai em defesa de outro bot. `{alvo}` vira o nome do acusado.
    private static let allyDefenses: [String] = [
        "Acho que {alvo} não é o impostor, eu ouvi as pistas dela.",
        "Não vejo motivo para acusar {alvo} assim.",
        "{alvo} foi claro comigo, pode deixar.",
        "Essa acusação contra {alvo} não faz sentido.",
        "Eu confio no jeito que {alvo} fala.",
        "{alvo} está só tentando ajudar, gente.",
    ]

    /// Uma defesa a pedir à IA: quem é acusado, quem fala (o próprio acusado ou um aliado) e o tom.
    private struct DefenseJob {
        let targetID: Int
        let targetName: String
        let speakerID: Int
        let speakerName: String
        let persona: String
        let tone: String
        let ally: Bool
    }

    /// Antes da votação: os dois bots mais suspeitos ganham uma defesa curta em `accusedDefenses`.
    /// Às vezes um colega sai em defesa (aliança). O motor escolhe quem fala; a IA só redige, e as duas
    /// defesas são pedidas ao mesmo tempo (cada chamada tem prazo de 4 s). Sem IA, valem as frases de reserva.
    func prepareDefenses() async {
        accusedDefenses = [:]
        let targets = bots.sorted { suspicionValue($0.id) > suspicionValue($1.id) }.prefix(2)
        let jobs: [DefenseJob] = targets.map { (target: SpyPlayer) -> DefenseJob in
            let others = bots.filter { $0.id != target.id }
            let ally: SpyPlayer? = Double.random(in: 0...1) < 0.35 ? others.randomElement() : nil
            let speaker = ally ?? target
            return DefenseJob(
                targetID: target.id,
                targetName: target.name,
                speakerID: speaker.id,
                speakerName: speaker.name,
                persona: Self.persona(for: speaker.name),
                tone: speaker.id == spyID ? "blefe com vagueza, sem se entregar" : "honesto e direto",
                ally: ally != nil
            )
        }
        let forbidden = moderationTerms
        async let firstLine = defenseLine(jobs.first, forbidden: forbidden)
        async let secondLine = defenseLine(jobs.dropFirst().first, forbidden: forbidden)
        let first = await firstLine
        let second = await secondLine
        for (job, line) in zip(jobs, [first, second]) {
            accusedDefenses[String(job.targetID)] = defenseSentence(job, line: line)
        }
    }

    /// Frase de defesa de um alvo: a da IA se veio; senão, a de aliado ou a de reserva (blefe do impostor ou honesta).
    private func defenseSentence(_ job: DefenseJob, line: String?) -> String {
        if let line = line {
            return job.ally ? "\(job.speakerName): \(line)" : line
        }
        if job.ally {
            let template = Self.allyDefenses.randomElement() ?? "Não vejo motivo para acusar {alvo}."
            return "\(job.speakerName): " + template.replacingOccurrences(of: "{alvo}", with: job.targetName)
        }
        let pool = job.speakerID == spyID ? Self.bluffDefenses : Self.honestDefenses
        return pool.randomElement() ?? "Não fui eu."
    }

    /// Uma frase de defesa da IA para o alvo, ou nil (IA indisponível, fora do prazo ou frase inválida).
    private func defenseLine(_ job: DefenseJob?, forbidden: [String]) async -> String? {
        guard let job = job, GameAI.shared.isAvailable else { return nil }
        let raw = await GameAI.shared.defense(
            persona: job.persona,
            speaker: job.speakerName,
            accused: job.targetName,
            tone: job.tone,
            forbidden: forbidden
        )
        return Self.safeLine(raw, maxLength: 90, forbidden: forbidden)
    }

    /// Defesa digitada pelo humano (quando ele é acusado): guarda a frase em `accusedDefenses["0"]` e ajusta a suspeita
    /// dele pelo peso da defesa. Sem reação de bot aqui: a defesa aparece na própria tela de defesa.
    func submitUserDefense(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validateUserDefense(clean) else { return }
        accusedDefenses[String(0)] = clean
        let score = humanIsSpy ? plausibility(of: clean, excluding: 0) : specificity(of: clean)
        adjustSuspicion(0, by: score, weight: 0.1)
    }

    /// Defesa aceita: pelo menos 3 letras e, para o agente, sem citar o local.
    func validateUserDefense(_ text: String) -> Bool {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.filter({ $0.isLetter }).count >= 3 else { return false }
        return humanIsSpy || !AITextRules.mentions(clean, any: locationTerms)
    }

    /// Opções de local para o palpite do espião humano.
    func guessOptions() -> [SpyLocation] {
        SpyCatalog.locations.sorted { $0.name < $1.name }
    }
}
