import Foundation

// MARK: - Tipos

/// O que o jogador precisa descobrir: um país ou uma cidade. Cada tipo é uma fila de casos.
enum GeoKind: String, CaseIterable, Identifiable, Hashable {
    case country
    case city

    var id: String { rawValue }

    var title: String {
        switch self {
        case .country: return "Países"
        case .city: return "Cidades"
        }
    }

    var question: String {
        switch self {
        case .country: return "Qual é o país?"
        case .city: return "Qual é a cidade?"
        }
    }
}

/// Região citada nas pistas. O nome aparece na frase "Fica na …".
enum GeoRegion: String, CaseIterable, Hashable {
    case americaDoSul
    case americaCentral
    case americaDoNorte
    case europa
    case asia
    case africa
    case oceania

    var label: String {
        switch self {
        case .americaDoSul: return "América do Sul"
        case .americaCentral: return "América Central"
        case .americaDoNorte: return "América do Norte"
        case .europa: return "Europa"
        case .asia: return "Ásia"
        case .africa: return "África"
        case .oceania: return "Oceania"
        }
    }
}

/// Fatos de um lugar, todos tirados do texto das pistas. Conjunto vazio ou nil quer dizer que as pistas não informam.
struct GeoFacts: Hashable {
    /// Regiões da primeira pista. A Turquia cita duas ("entre a Europa e a Ásia").
    var regions: Set<GeoRegion> = []
    /// Idiomas citados como principais ou oficiais. Só países.
    var languages: Set<String> = []
    /// Localização do país, como aparece na pista ("na Espanha"). Só cidades.
    var countryPhrase: String? = nil
}

/// Um lugar secreto e as pistas do seu caso. As pistas vão do vago ao específico; a última traz só a letra inicial.
struct GeoPlace: Identifiable, Hashable {
    let name: String
    let kind: GeoKind
    /// 1 = mais conhecido, 3 = menos conhecido. Define a ordem dos casos e o número de suspeitos.
    let level: Int
    /// Código ISO 3166-1 alfa-2, usado para montar o emoji da bandeira. Nil para cidades.
    let isoCode: String?
    /// Pistas ordenadas do vago para o específico.
    let clues: [String]
    /// Outros nomes aceitos na busca dos suspeitos (ex.: "EUA" para Estados Unidos).
    var aliases: [String] = []
    /// Fatos usados nas perguntas de sim ou não.
    var facts = GeoFacts()

    var id: String { "\(kind.rawValue)-\(name)" }

    /// Emoji da bandeira montado a partir do código ISO (vazio para cidades).
    var flag: String {
        guard let isoCode = isoCode else { return "" }
        var emoji = ""
        for scalar in isoCode.uppercased().unicodeScalars {
            // Indicadores regionais começam em U+1F1E6, que é a letra A.
            if let regional = Unicode.Scalar(127_397 + scalar.value) {
                emoji.unicodeScalars.append(regional)
            }
        }
        return emoji
    }
}

// MARK: - Regras

enum GeoRules {
    static let basePoints = 100
    static let pointsPerExtraClue = 12
    static let pointsPerQuestion = 4
    static let pointsPerMiss = 8
    static let minimumPoints = 10
    /// Perguntas oferecidas de cada vez. Só entram as que separam os suspeitos restantes.
    static let questionsOffered = 6

    /// Suspeitos na grade: 4 no nível 1, 6 no nível 2 e 8 no nível 3.
    static func suspectCount(level: Int) -> Int {
        switch level {
        case 1: return 4
        case 2: return 6
        default: return 8
        }
    }

    static func tierTitle(level: Int) -> String {
        switch level {
        case 1: return "Fácil"
        case 2: return "Médio"
        default: return "Difícil"
        }
    }

    /// 3 estrelas sem erro de acusação, 2 com um erro e 1 com dois ou mais.
    static func stars(misses: Int) -> Int {
        switch misses {
        case 0: return 3
        case 1: return 2
        default: return 1
        }
    }

    /// Suspeitos do caso: o lugar secreto e outros do mesmo tipo. Até metade dos outros vem da mesma região.
    static func suspects(for target: GeoPlace, pool: [GeoPlace]) -> [GeoPlace] {
        let count = suspectCount(level: target.level)
        let others = pool.filter { $0.id != target.id }.shuffled()
        let shared = others.filter { !$0.facts.regions.isDisjoint(with: target.facts.regions) }
        let distant = others.filter { $0.facts.regions.isDisjoint(with: target.facts.regions) }
        let sharedPicks = Array(shared.prefix((count - 1) / 2))
        let restPool = Array(shared.dropFirst(sharedPicks.count)) + distant
        let restPicks = Array(restPool.prefix(count - 1 - sharedPicks.count))
        return ([target] + sharedPicks + restPicks).shuffled()
    }
}

// MARK: - Dados

enum GeoCatalog {
    /// Lugares de um tipo, em ordem alfabética.
    static func places(kind: GeoKind) -> [GeoPlace] {
        let list = kind == .country ? countries : cities
        return list.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    /// Casos de um tipo, na ordem da campanha: nível 1 primeiro, depois 2 e 3; dentro de cada nível, por nome.
    static func cases(kind: GeoKind) -> [GeoPlace] {
        let byName = places(kind: kind)
        return [1, 2, 3].flatMap { level in byName.filter { $0.level == level } }
    }

    /// Nomes alternativos mais comuns. O nome oficial continua valendo; estes são só atalhos de busca.
    private static let aliasTable: [String: [String]] = [
        "Estados Unidos": ["EUA", "USA"],
        "Reino Unido": ["UK", "Grã-Bretanha"],
        "Países Baixos": ["Holanda"],
        "Nova York": ["Nova Iorque"],
        "Madri": ["Madrid"],
        "Amsterdã": ["Amsterdam"],
        "Tóquio": ["Tokyo"],
        "Pequim": ["Beijing"],
        "Nova Délhi": ["Nova Deli"],
        "Sydney": ["Sidney"],
        "São Paulo": ["Sampa"],
        "Rio de Janeiro": ["Rio"],
        "Belo Horizonte": ["BH"],
        "Florianópolis": ["Floripa"],
        "Porto Alegre": ["POA"]
    ]

    /// Fatos de cada lugar, tirados do texto das pistas (ver `countries` e `cities`).
    /// Região: a primeira pista ("Fica na …"). Idiomas: os citados como principais ou oficiais.
    /// Localização do país (cidades): a pista "Fica …" que nomeia o país.
    private static let factTable: [String: GeoFacts] = [
        "Brasil": countryFacts([.americaDoSul], ["português"]),
        "Argentina": countryFacts([.americaDoSul], ["espanhol"]),
        "Uruguai": countryFacts([.americaDoSul], ["espanhol"]),
        "Paraguai": countryFacts([.americaDoSul], ["espanhol", "guarani"]),
        "Chile": countryFacts([.americaDoSul], ["espanhol"]),
        "Peru": countryFacts([.americaDoSul], ["espanhol"]),
        "Colômbia": countryFacts([.americaDoSul], ["espanhol"]),
        "Equador": countryFacts([.americaDoSul], ["espanhol"]),
        "Estados Unidos": countryFacts([.americaDoNorte], ["inglês"]),
        "Canadá": countryFacts([.americaDoNorte], ["inglês", "francês"]),
        "México": countryFacts([.americaDoNorte], ["espanhol"]),
        "Cuba": countryFacts([], ["espanhol"]),
        "Costa Rica": countryFacts([.americaCentral], ["espanhol"]),
        "França": countryFacts([.europa], ["francês"]),
        "Itália": countryFacts([.europa], ["italiano"]),
        "Alemanha": countryFacts([.europa], ["alemão"]),
        "Portugal": countryFacts([.europa], ["português"]),
        "Espanha": countryFacts([.europa], ["espanhol"]),
        "Reino Unido": countryFacts([.europa], ["inglês"]),
        "Irlanda": countryFacts([.europa], ["irlandês", "inglês"]),
        "Países Baixos": countryFacts([.europa], ["neerlandês"]),
        "Bélgica": countryFacts([.europa], ["neerlandês", "francês", "alemão"]),
        "Suíça": countryFacts([.europa], ["alemão", "francês", "italiano", "romanche"]),
        "Áustria": countryFacts([.europa], ["alemão"]),
        "Grécia": countryFacts([.europa], ["grego"]),
        "Noruega": countryFacts([.europa], ["norueguês"]),
        "Suécia": countryFacts([.europa], ["sueco"]),
        "Finlândia": countryFacts([.europa], ["finlandês", "sueco"]),
        "Islândia": countryFacts([.europa], ["islandês"]),
        "Polônia": countryFacts([.europa], ["polonês"]),
        "Turquia": countryFacts([.europa, .asia], ["turco"]),
        "Egito": countryFacts([.africa], ["árabe"]),
        "Marrocos": countryFacts([.africa], ["árabe"]),
        "Quênia": countryFacts([.africa], ["suaíli", "inglês"]),
        "Nigéria": countryFacts([.africa], ["inglês"]),
        "África do Sul": countryFacts([.africa], []),
        "Japão": countryFacts([.asia], ["japonês"]),
        "China": countryFacts([.asia], ["mandarim"]),
        "Índia": countryFacts([.asia], ["hindi", "inglês"]),
        "Coreia do Sul": countryFacts([.asia], ["coreano"]),
        "Tailândia": countryFacts([.asia], ["tailandês"]),
        "Indonésia": countryFacts([.asia], ["indonésio"]),
        "Filipinas": countryFacts([.asia], ["filipino", "inglês"]),
        "Austrália": countryFacts([.oceania], ["inglês"]),
        "Nova Zelândia": countryFacts([.oceania], ["inglês", "māori"]),
        "São Paulo": cityFacts([.americaDoSul], "no Brasil"),
        "Rio de Janeiro": cityFacts([.americaDoSul], "no Brasil"),
        "Salvador": cityFacts([.americaDoSul], "no Brasil"),
        "Brasília": cityFacts([.americaDoSul], "no Brasil"),
        "Fortaleza": cityFacts([.americaDoSul], "no Brasil"),
        "Recife": cityFacts([.americaDoSul], "no Brasil"),
        "Manaus": cityFacts([.americaDoSul], "no Brasil"),
        "Curitiba": cityFacts([.americaDoSul], "no Brasil"),
        "Porto Alegre": cityFacts([.americaDoSul], "no Brasil"),
        "Belo Horizonte": cityFacts([.americaDoSul], "no Brasil"),
        "Florianópolis": cityFacts([.americaDoSul], "no Brasil"),
        "Nova York": cityFacts([.americaDoNorte], "nos Estados Unidos"),
        "Cidade do México": cityFacts([.americaDoNorte], "no México"),
        "Buenos Aires": cityFacts([.americaDoSul], "na Argentina"),
        "Santiago": cityFacts([.americaDoSul], "no Chile"),
        "Lima": cityFacts([.americaDoSul], "no Peru"),
        "Bogotá": cityFacts([.americaDoSul], "na Colômbia"),
        "Montevidéu": cityFacts([.americaDoSul], "no Uruguai"),
        "Paris": cityFacts([.europa], "na França"),
        "Roma": cityFacts([.europa], "na Itália"),
        "Londres": cityFacts([.europa], "no Reino Unido"),
        "Lisboa": cityFacts([.europa], "em Portugal"),
        "Madri": cityFacts([.europa], "na Espanha"),
        "Berlim": cityFacts([.europa], "na Alemanha"),
        "Tóquio": cityFacts([.asia], "no Japão"),
        "Pequim": cityFacts([.asia], "na China"),
        "Cairo": cityFacts([.africa], "no Egito"),
        "Sydney": cityFacts([.oceania], "na Austrália"),
        "Nova Délhi": cityFacts([.asia], "na Índia"),
        "Bangcoc": cityFacts([.asia], "na Tailândia"),
        "Cidade do Cabo": cityFacts([.africa], "na África do Sul"),
        "Amsterdã": cityFacts([.europa], "nos Países Baixos"),
        "Atenas": cityFacts([.europa], "na Grécia"),
        "Viena": cityFacts([.europa], "na Áustria"),
        "Barcelona": cityFacts([.europa], "na Espanha")
    ]

    private static func countryFacts(_ regions: Set<GeoRegion>, _ languages: Set<String>) -> GeoFacts {
        GeoFacts(regions: regions, languages: languages, countryPhrase: nil)
    }

    private static func cityFacts(_ regions: Set<GeoRegion>, _ countryPhrase: String) -> GeoFacts {
        GeoFacts(regions: regions, languages: [], countryPhrase: countryPhrase)
    }

    /// Texto sem diferença de maiúsculas e acentos, para comparar nomes e buscas.
    static func searchKey(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static func country(_ name: String, _ iso: String, _ level: Int, _ clues: [String]) -> GeoPlace {
        GeoPlace(name: name, kind: .country, level: level, isoCode: iso, clues: clues, aliases: aliasTable[name] ?? [], facts: factTable[name] ?? GeoFacts())
    }

    private static func city(_ name: String, _ level: Int, _ clues: [String]) -> GeoPlace {
        GeoPlace(name: name, kind: .city, level: level, isoCode: nil, clues: clues, aliases: aliasTable[name] ?? [], facts: factTable[name] ?? GeoFacts())
    }

    private static let countries: [GeoPlace] = [
        country("Brasil", "BR", 1, [
            "Fica na América do Sul.",
            "Abriga a maior parte da Floresta Amazônica.",
            "O idioma principal é o português.",
            "A moeda usada é o real.",
            "Um prato típico é a feijoada.",
            "Um ponto famoso é o Cristo Redentor, no Rio de Janeiro.",
            "A bandeira tem as cores verde, amarelo, azul e branco.",
            "Começa com a letra B."
        ]),
        country("Argentina", "AR", 1, [
            "Fica na América do Sul.",
            "Tem a Cordilheira dos Andes a oeste e os pampas, planícies extensas.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso argentino.",
            "Um prato típico é o asado, um churrasco.",
            "Um ponto famoso é o Glaciar Perito Moreno, na Patagônia.",
            "A bandeira é azul-celeste e branca, com um sol no centro.",
            "Começa com a letra A."
        ]),
        country("Uruguai", "UY", 3, [
            "Fica na América do Sul.",
            "Tem campos e planícies suaves, sem grandes montanhas.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso uruguaio.",
            "Um prato típico é o chivito, um sanduíche.",
            "Um ponto famoso é a praia de Punta del Este.",
            "A bandeira tem nove listras azuis e brancas e um sol no canto.",
            "Começa com a letra U."
        ]),
        country("Paraguai", "PY", 3, [
            "Fica na América do Sul.",
            "É um país sem litoral, atravessado por um grande rio.",
            "Os idiomas oficiais são o espanhol e o guarani.",
            "A moeda usada é o guarani.",
            "Um prato típico é a chipa, um pão de queijo feito com polvilho.",
            "Um ponto histórico são as ruínas jesuíticas de Trinidad.",
            "A bandeira é vermelha, branca e azul, em faixas horizontais.",
            "Começa com a letra P."
        ]),
        country("Chile", "CL", 2, [
            "Fica na América do Sul.",
            "É um país comprido e estreito, entre a Cordilheira dos Andes e o Oceano Pacífico.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso chileno.",
            "Um prato típico é o pastel de choclo.",
            "Um ponto famoso são as estátuas moai da Ilha de Páscoa.",
            "A bandeira é branca, vermelha e azul, com uma estrela branca.",
            "Começa com a letra C."
        ]),
        country("Peru", "PE", 2, [
            "Fica na América do Sul.",
            "Tem a Cordilheira dos Andes, a Amazônia e a costa do Oceano Pacífico.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o sol.",
            "Um prato típico é o ceviche.",
            "Um ponto famoso é Machu Picchu.",
            "A bandeira é vermelha, branca e vermelha, na vertical.",
            "Começa com a letra P."
        ]),
        country("Colômbia", "CO", 2, [
            "Fica na América do Sul.",
            "Tem costas no Mar do Caribe e no Oceano Pacífico.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso colombiano.",
            "Um prato típico é a bandeja paisa.",
            "Um ponto famoso é a Catedral de Sal de Zipaquirá.",
            "A bandeira tem as cores amarelo, azul e vermelho.",
            "Começa com a letra C."
        ]),
        country("Equador", "EC", 3, [
            "Fica na América do Sul.",
            "O território é cortado pela linha de latitude zero.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o dólar americano.",
            "Um prato típico é o encebollado, uma sopa de peixe.",
            "Um ponto famoso são as Ilhas Galápagos.",
            "A bandeira tem amarelo, azul e vermelho, com um brasão no centro.",
            "Começa com a letra E."
        ]),
        country("Estados Unidos", "US", 1, [
            "Fica na América do Norte.",
            "Tem desertos, montanhas e o Alasca, separado do resto do país por território canadense.",
            "O idioma mais falado é o inglês.",
            "A moeda usada é o dólar.",
            "Um prato típico é o hambúrguer.",
            "Um ponto famoso é a Estátua da Liberdade.",
            "A bandeira tem listras vermelhas e brancas e um campo azul com estrelas.",
            "Começa com a letra E."
        ]),
        country("Canadá", "CA", 1, [
            "Fica na América do Norte.",
            "É o segundo maior país do mundo em área, com muitos lagos e florestas.",
            "Os idiomas oficiais são o inglês e o francês.",
            "A moeda usada é o dólar canadense.",
            "Um prato típico é a poutine, batata frita com queijo e molho.",
            "Um ponto famoso são as Cataratas do Niágara.",
            "A bandeira é vermelha e branca, com uma folha de bordo.",
            "Começa com a letra C."
        ]),
        country("México", "MX", 1, [
            "Fica na América do Norte.",
            "Tem costas no Oceano Pacífico e no Mar do Caribe.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso mexicano.",
            "Um prato típico são os tacos.",
            "Um ponto famoso é a cidade maia de Chichén Itzá.",
            "A bandeira é verde, branca e vermelha, com uma águia no centro.",
            "Começa com a letra M."
        ]),
        country("Cuba", "CU", 2, [
            "Fica no Mar do Caribe.",
            "É a maior ilha do Caribe.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o peso cubano.",
            "Um prato típico é a ropa vieja, carne desfiada com molho.",
            "Um ponto famoso é a Havana Velha.",
            "A bandeira tem listras azuis e brancas, um triângulo vermelho e uma estrela branca.",
            "Começa com a letra C."
        ]),
        country("Costa Rica", "CR", 3, [
            "Fica na América Central.",
            "Tem vulcões, florestas tropicais e costas no Caribe e no Pacífico.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o colón.",
            "Um prato típico é o gallo pinto, arroz com feijão.",
            "Um ponto famoso é o Vulcão Arenal.",
            "A bandeira tem as cores azul, branco e vermelho.",
            "Começa com a letra C."
        ]),
        country("França", "FR", 1, [
            "Fica na Europa Ocidental.",
            "Tem costas no Oceano Atlântico e no Mar Mediterrâneo, além dos Alpes.",
            "O idioma principal é o francês.",
            "A moeda usada é o euro.",
            "Um prato típico é o croissant.",
            "Um ponto famoso é a Torre Eiffel.",
            "A bandeira é azul, branca e vermelha, na vertical.",
            "Começa com a letra F."
        ]),
        country("Itália", "IT", 1, [
            "Fica na Europa do Sul.",
            "Tem o formato de uma bota e é cercada pelo Mar Mediterrâneo.",
            "O idioma principal é o italiano.",
            "A moeda usada é o euro.",
            "Um prato típico é a pizza.",
            "Um ponto famoso é o Coliseu, em Roma.",
            "A bandeira é verde, branca e vermelha, na vertical.",
            "Começa com a letra I."
        ]),
        country("Alemanha", "DE", 1, [
            "Fica na Europa Central.",
            "É atravessada pelo Rio Reno.",
            "O idioma principal é o alemão.",
            "A moeda usada é o euro.",
            "Um prato típico é a bratwurst, uma salsicha.",
            "Um ponto famoso é o Castelo de Neuschwanstein, na Baviera.",
            "A bandeira é preta, vermelha e amarela.",
            "Começa com a letra A."
        ]),
        country("Portugal", "PT", 1, [
            "Fica na Europa, na Península Ibérica.",
            "Tem litoral no Oceano Atlântico e faz fronteira só com a Espanha.",
            "O idioma principal é o português.",
            "A moeda usada é o euro.",
            "Um prato típico é o bacalhau.",
            "Um ponto famoso é a Torre de Belém, em Lisboa.",
            "A bandeira é verde e vermelha, com um escudo.",
            "Começa com a letra P."
        ]),
        country("Espanha", "ES", 1, [
            "Fica na Europa, na Península Ibérica.",
            "Ocupa a maior parte da Península Ibérica.",
            "O idioma principal é o espanhol.",
            "A moeda usada é o euro.",
            "Um prato típico é a paella.",
            "Um ponto famoso é a Sagrada Família, em Barcelona.",
            "A bandeira tem faixas vermelha, amarela e vermelha, na horizontal.",
            "Começa com a letra E."
        ]),
        country("Reino Unido", "GB", 1, [
            "Fica na Europa, em ilhas no Oceano Atlântico.",
            "É formado por Inglaterra, Escócia, País de Gales e Irlanda do Norte.",
            "O idioma principal é o inglês.",
            "A moeda usada é a libra esterlina.",
            "Um prato típico é o fish and chips.",
            "Um ponto famoso é o Stonehenge.",
            "A bandeira tem as cores azul, vermelha e branca.",
            "Começa com a letra R."
        ]),
        country("Irlanda", "IE", 2, [
            "Fica na Europa, em uma ilha no Oceano Atlântico.",
            "Tem paisagens verdes, por isso é chamada de ilha esmeralda.",
            "Os idiomas oficiais são o irlandês e o inglês.",
            "A moeda usada é o euro.",
            "Um prato típico é o Irish stew, um ensopado de carne e legumes.",
            "Um ponto famoso são as Falésias de Moher.",
            "A bandeira é verde, branca e laranja, na vertical.",
            "Começa com a letra I."
        ]),
        country("Países Baixos", "NL", 2, [
            "Fica na Europa Ocidental.",
            "Parte do território fica abaixo do nível do mar e é protegida por diques.",
            "O idioma principal é o neerlandês.",
            "A moeda usada é o euro.",
            "Um prato típico é o stroopwafel, um biscoito de calda.",
            "Um ponto famoso são os Moinhos de Kinderdijk.",
            "A bandeira é vermelha, branca e azul, na horizontal.",
            "Começa com a letra P."
        ]),
        country("Bélgica", "BE", 3, [
            "Fica na Europa Ocidental.",
            "Tem um pequeno litoral no Mar do Norte.",
            "Tem três idiomas oficiais: neerlandês, francês e alemão.",
            "A moeda usada é o euro.",
            "Um prato típico é o waffle belga.",
            "Um ponto famoso é a Grand-Place, em Bruxelas.",
            "A bandeira é preta, amarela e vermelha, na vertical.",
            "Começa com a letra B."
        ]),
        country("Suíça", "CH", 2, [
            "Fica na Europa Central.",
            "Não tem litoral e tem muitas montanhas dos Alpes.",
            "Tem quatro idiomas nacionais: alemão, francês, italiano e romanche.",
            "A moeda usada é o franco suíço.",
            "Um prato típico é o fondue.",
            "Um ponto famoso é o Matterhorn, também chamado de Cervino.",
            "A bandeira é vermelha, com uma cruz branca no centro.",
            "Começa com a letra S."
        ]),
        country("Áustria", "AT", 3, [
            "Fica na Europa Central.",
            "Não tem litoral e tem paisagens alpinas.",
            "O idioma principal é o alemão.",
            "A moeda usada é o euro.",
            "Um prato típico é o Wiener schnitzel, um escalope empanado.",
            "Um ponto famoso é o Palácio de Schönbrunn, em Viena.",
            "A bandeira é vermelha, branca e vermelha, em faixas horizontais.",
            "Começa com a letra A."
        ]),
        country("Grécia", "GR", 2, [
            "Fica na Europa do Sul.",
            "Tem milhares de ilhas, muitas no Mar Egeu.",
            "O idioma principal é o grego.",
            "A moeda usada é o euro.",
            "Um prato típico é o souvlaki, um espetinho de carne.",
            "Um ponto famoso é o Partenon, em Atenas.",
            "A bandeira é azul e branca, com uma cruz no canto.",
            "Começa com a letra G."
        ]),
        country("Noruega", "NO", 2, [
            "Fica na Europa do Norte, na Escandinávia.",
            "Tem a costa recortada por fiordes.",
            "O idioma principal é o norueguês.",
            "A moeda usada é a coroa norueguesa.",
            "Um prato típico é o salmão.",
            "Um ponto famoso é o Fiorde de Geiranger.",
            "A bandeira é vermelha, com uma cruz azul bordeada de branco.",
            "Começa com a letra N."
        ]),
        country("Suécia", "SE", 2, [
            "Fica na Europa do Norte, na Escandinávia.",
            "Tem muitas florestas e milhares de lagos.",
            "O idioma principal é o sueco.",
            "A moeda usada é a coroa sueca.",
            "Um prato típico são as almôndegas, chamadas köttbullar.",
            "Um ponto famoso é Gamla Stan, a cidade velha de Estocolmo.",
            "A bandeira é azul, com uma cruz amarela.",
            "Começa com a letra S."
        ]),
        country("Finlândia", "FI", 3, [
            "Fica na Europa do Norte.",
            "É conhecida como a terra dos mil lagos.",
            "Os idiomas oficiais são o finlandês e o sueco.",
            "A moeda usada é o euro.",
            "Um prato típico é a karjalanpiirakka, uma torta de massa de centeio.",
            "Um ponto famoso é a aurora boreal vista na Lapônia.",
            "A bandeira é branca, com uma cruz azul.",
            "Começa com a letra F."
        ]),
        country("Islândia", "IS", 3, [
            "Fica na Europa do Norte, no Oceano Atlântico.",
            "É uma ilha vulcânica, com geleiras e gêiseres.",
            "O idioma principal é o islandês.",
            "A moeda usada é a coroa islandesa.",
            "Um prato típico é o skyr, um laticínio parecido com iogurte.",
            "Um ponto famoso é o gêiser Strokkur.",
            "A bandeira é azul, com uma cruz vermelha bordeada de branco.",
            "Começa com a letra I."
        ]),
        country("Polônia", "PL", 3, [
            "Fica na Europa Central.",
            "Tem litoral no Mar Báltico.",
            "O idioma principal é o polonês.",
            "A moeda usada é o zloty.",
            "Um prato típico são os pierogi, pastéis recheados.",
            "Um ponto famoso é o Castelo de Wawel, em Cracóvia.",
            "A bandeira é branca em cima e vermelha embaixo.",
            "Começa com a letra P."
        ]),
        country("Turquia", "TR", 2, [
            "Fica entre a Europa e a Ásia.",
            "Tem costas no Mar Negro e no Mar Mediterrâneo.",
            "O idioma principal é o turco.",
            "A moeda usada é a lira turca.",
            "Um prato típico é o kebab.",
            "Um ponto famoso são os balões da Capadócia.",
            "A bandeira é vermelha, com uma lua crescente e uma estrela brancas.",
            "Começa com a letra T."
        ]),
        country("Egito", "EG", 1, [
            "Fica no nordeste da África.",
            "O Rio Nilo atravessa o país, e grande parte do território é deserto.",
            "O idioma principal é o árabe.",
            "A moeda usada é a libra egípcia.",
            "Um prato típico é o koshari, uma mistura de arroz, lentilha e macarrão.",
            "Um ponto famoso são as Pirâmides de Gizé.",
            "A bandeira é vermelha, branca e preta, com uma águia dourada.",
            "Começa com a letra E."
        ]),
        country("Marrocos", "MA", 3, [
            "Fica no norte da África.",
            "Tem costas no Oceano Atlântico e no Mar Mediterrâneo.",
            "O idioma principal é o árabe.",
            "A moeda usada é o dirham marroquino.",
            "Um prato típico é o tagine, cozido em panela de barro.",
            "Um ponto famoso é a Praça Jemaa el-Fna, em Marrakech.",
            "A bandeira é vermelha, com uma estrela verde no centro.",
            "Começa com a letra M."
        ]),
        country("Quênia", "KE", 3, [
            "Fica na África Oriental.",
            "Tem savanas e parte da Grande Fenda do Vale do Rift.",
            "Os idiomas oficiais são o suaíli e o inglês.",
            "A moeda usada é o xelim queniano.",
            "Um prato típico é o ugali, uma massa de farinha de milho.",
            "Um ponto famoso é a Reserva Masai Mara.",
            "A bandeira tem preto, vermelho, verde e branco, com um escudo masai.",
            "Começa com a letra Q."
        ]),
        country("Nigéria", "NG", 3, [
            "Fica na África Ocidental.",
            "É o país mais populoso da África.",
            "O idioma oficial é o inglês.",
            "A moeda usada é a naira.",
            "Um prato típico é o jollof rice, arroz temperado com tomate.",
            "Um ponto conhecido é a cidade de Lagos, uma das maiores da África.",
            "A bandeira é verde, branca e verde, na vertical.",
            "Começa com a letra N."
        ]),
        country("África do Sul", "ZA", 1, [
            "Fica no extremo sul da África.",
            "Tem savanas, desertos e costas no Oceano Atlântico e no Índico.",
            "Tem mais de dez idiomas oficiais.",
            "A moeda usada é o rand.",
            "Um prato típico é o braai, um churrasco.",
            "Um ponto famoso é o Parque Nacional Kruger.",
            "A bandeira tem seis cores: verde, amarelo, preto, branco, vermelho e azul.",
            "Começa com a letra A."
        ]),
        country("Japão", "JP", 1, [
            "Fica na Ásia Oriental.",
            "É um arquipélago com quatro ilhas principais.",
            "O idioma principal é o japonês.",
            "A moeda usada é o iene.",
            "Um prato típico é o sushi.",
            "Um ponto famoso é o Monte Fuji.",
            "A bandeira é branca, com um círculo vermelho no centro.",
            "Começa com a letra J."
        ]),
        country("China", "CN", 1, [
            "Fica na Ásia Oriental.",
            "Tem o Rio Yangtzé, o mais longo da Ásia.",
            "O idioma principal é o mandarim.",
            "A moeda usada é o yuan.",
            "Um prato típico é o pato laqueado de Pequim.",
            "Um ponto famoso é a Grande Muralha.",
            "A bandeira é vermelha, com cinco estrelas amarelas.",
            "Começa com a letra C."
        ]),
        country("Índia", "IN", 1, [
            "Fica no sul da Ásia.",
            "Tem o Himalaia ao norte e costas no Oceano Índico.",
            "Os idiomas oficiais do governo federal são o hindi e o inglês.",
            "A moeda usada é a rúpia indiana.",
            "Um prato típico é o biryani, um arroz com carne e especiarias.",
            "Um ponto famoso é o Taj Mahal.",
            "A bandeira tem as cores laranja, branca e verde, com uma roda azul.",
            "Começa com a letra I."
        ]),
        country("Coreia do Sul", "KR", 2, [
            "Fica na Ásia Oriental.",
            "Ocupa a metade sul da Península Coreana, com muitas montanhas.",
            "O idioma principal é o coreano.",
            "A moeda usada é o won.",
            "Um prato típico é o kimchi, um acompanhamento de vegetais fermentados.",
            "Um ponto famoso é o Palácio Gyeongbokgung, em Seul.",
            "A bandeira é branca, com um círculo vermelho e azul no centro.",
            "Começa com a letra C."
        ]),
        country("Tailândia", "TH", 2, [
            "Fica no Sudeste Asiático.",
            "Tem praias no Golfo do Sião e no Mar de Andamão.",
            "O idioma principal é o tailandês.",
            "A moeda usada é o baht.",
            "Um prato típico é o pad thai, um macarrão frito.",
            "Um ponto famoso é o Grande Palácio, em Bangcoc.",
            "A bandeira é vermelha, branca e azul, com a faixa azul mais larga.",
            "Começa com a letra T."
        ]),
        country("Indonésia", "ID", 3, [
            "Fica no Sudeste Asiático.",
            "É formada por milhares de ilhas, mais de 17 mil.",
            "O idioma principal é o indonésio.",
            "A moeda usada é a rupia indonésia.",
            "Um prato típico é o nasi goreng, um arroz frito.",
            "Um ponto famoso é o Templo de Borobudur, em Java.",
            "A bandeira é vermelha e branca, na horizontal.",
            "Começa com a letra I."
        ]),
        country("Filipinas", "PH", 3, [
            "Fica no Sudeste Asiático.",
            "É um arquipélago com mais de 7 mil ilhas.",
            "Os idiomas oficiais são o filipino e o inglês.",
            "A moeda usada é o peso filipino.",
            "Um prato típico é o adobo, carne cozida no vinagre e molho de soja.",
            "Um ponto famoso são os terraços de arroz de Banaue.",
            "A bandeira é azul e vermelha, com um triângulo branco e um sol.",
            "Começa com a letra F."
        ]),
        country("Austrália", "AU", 1, [
            "Fica na Oceania.",
            "Ocupa um continente inteiro e tem o Outback, um interior de deserto.",
            "O idioma principal é o inglês.",
            "A moeda usada é o dólar australiano.",
            "Um prato típico é a meat pie, uma torta de carne.",
            "Um ponto famoso é a Ópera de Sydney.",
            "A bandeira é azul-marinho, com a Union Jack e o Cruzeiro do Sul.",
            "Começa com a letra A."
        ]),
        country("Nova Zelândia", "NZ", 2, [
            "Fica na Oceania, no Oceano Pacífico Sul.",
            "Tem duas ilhas principais e muitas ilhas menores.",
            "Os idiomas mais falados são o inglês e o māori.",
            "A moeda usada é o dólar neozelandês.",
            "Um prato típico é o hangi, cozido num forno de terra.",
            "Um ponto famoso é o fiorde de Milford Sound.",
            "A bandeira é azul-marinho, com a Union Jack e quatro estrelas vermelhas.",
            "Começa com a letra N."
        ])
    ]

    private static let cities: [GeoPlace] = [
        city("São Paulo", 1, [
            "Fica na América do Sul.",
            "Fica no planalto, em altitude, com clima mais fresco que o da costa.",
            "É a maior cidade do Brasil e uma das maiores do mundo.",
            "Uma comida muito associada à cidade é a pizza.",
            "Um ponto famoso é a Avenida Paulista.",
            "Fica no Brasil, no estado mais populoso do país.",
            "Começa com a letra S."
        ]),
        city("Rio de Janeiro", 1, [
            "Fica na América do Sul.",
            "Tem praias famosas, como Copacabana e Ipanema, cercadas por montanhas.",
            "Já foi a capital do Brasil.",
            "Um prato típico é a feijoada.",
            "Um ponto famoso é o Cristo Redentor.",
            "Fica no Brasil, num estado que faz divisa com São Paulo e Minas Gerais.",
            "Começa com a letra R."
        ]),
        city("Salvador", 1, [
            "Fica na América do Sul.",
            "Tem clima tropical quente e úmido, com praias no Oceano Atlântico.",
            "Foi a primeira capital do Brasil.",
            "Um prato típico é o acarajé.",
            "Um ponto famoso é o Elevador Lacerda.",
            "Fica no Brasil, no estado da Bahia.",
            "Começa com a letra S."
        ]),
        city("Brasília", 1, [
            "Fica na América do Sul.",
            "Tem clima de cerrado, com uma estação seca bem marcada.",
            "Foi construída para ser a capital do país e inaugurada em 1960.",
            "Uma comida típica da região é o pequi.",
            "Um ponto famoso é o Congresso Nacional, projeto de Oscar Niemeyer.",
            "Fica no Brasil, no Distrito Federal.",
            "Começa com a letra B."
        ]),
        city("Fortaleza", 2, [
            "Fica na América do Sul.",
            "Tem clima quente o ano inteiro e muitas praias.",
            "Fica no litoral do Nordeste, à beira do Oceano Atlântico.",
            "Um prato típico é o cuscuz.",
            "Um ponto famoso é a Praia de Iracema.",
            "Fica no Brasil, no estado do Ceará.",
            "Começa com a letra F."
        ]),
        city("Recife", 2, [
            "Fica na América do Sul.",
            "Tem clima tropical quente e úmido, com rios e canais.",
            "É conhecida como a Veneza brasileira, por causa dos rios e pontes.",
            "Um prato típico é o bolo de rolo.",
            "Um ponto famoso é a Praia de Boa Viagem.",
            "Fica no Brasil, no estado de Pernambuco.",
            "Começa com a letra R."
        ]),
        city("Manaus", 2, [
            "Fica na América do Sul.",
            "Fica no meio da Floresta Amazônica, com clima quente e úmido.",
            "Fica onde se encontram os rios Negro e Solimões.",
            "Um prato típico é o tambaqui, um peixe da região.",
            "Um ponto famoso é o Teatro Amazonas.",
            "Fica no Brasil, no estado do Amazonas.",
            "Começa com a letra M."
        ]),
        city("Curitiba", 2, [
            "Fica na América do Sul.",
            "Tem clima subtropical, com invernos frios e chuvas o ano todo.",
            "É conhecida pelo planejamento urbano e pelos parques.",
            "Um prato típico é o pinhão, semente da araucária.",
            "Um ponto famoso é o Jardim Botânico.",
            "Fica no Brasil, no estado do Paraná.",
            "Começa com a letra C."
        ]),
        city("Porto Alegre", 2, [
            "Fica na América do Sul.",
            "Tem clima subtropical e fica às margens do Lago Guaíba.",
            "É a capital do estado mais ao sul do Brasil.",
            "Um prato típico é o churrasco.",
            "Um ponto famoso é o Mercado Público.",
            "Fica no Brasil, no estado do Rio Grande do Sul.",
            "Começa com a letra P."
        ]),
        city("Belo Horizonte", 2, [
            "Fica na América do Sul.",
            "Fica numa região de serras e morros, com clima tropical de altitude.",
            "Foi uma das primeiras cidades planejadas do Brasil, fundada em 1897.",
            "Um prato típico é o pão de queijo.",
            "Um ponto famoso é a Igreja da Pampulha, projetada por Oscar Niemeyer.",
            "Fica no Brasil, no estado de Minas Gerais.",
            "Começa com a letra B."
        ]),
        city("Florianópolis", 2, [
            "Fica na América do Sul.",
            "Tem clima subtropical e muitas praias.",
            "Fica numa ilha, ligada ao continente por pontes.",
            "Um prato típico são as ostras.",
            "Um ponto famoso é a Ponte Hercílio Luz.",
            "Fica no Brasil, no estado de Santa Catarina.",
            "Começa com a letra F."
        ]),
        city("Nova York", 1, [
            "Fica na América do Norte.",
            "Tem invernos frios, com neve, e verões quentes e úmidos.",
            "Tem a Ilha de Manhattan, uma das mais conhecidas do mundo.",
            "Uma comida muito associada à cidade é a pizza em fatias.",
            "Um ponto famoso é a Times Square.",
            "Fica nos Estados Unidos, num estado do nordeste, na costa do Atlântico.",
            "Começa com a letra N."
        ]),
        city("Cidade do México", 1, [
            "Fica na América do Norte.",
            "Fica em altitude elevada, no planalto central do país.",
            "É a capital do país.",
            "Uma comida muito associada à cidade são os tacos.",
            "Um ponto famoso é o Palácio de Belas Artes.",
            "Fica no México.",
            "Começa com a letra C."
        ]),
        city("Buenos Aires", 1, [
            "Fica na América do Sul.",
            "Tem clima temperado, numa planície.",
            "Fica à beira do Rio da Prata.",
            "Uma comida típica é o asado.",
            "Um ponto famoso é o Obelisco.",
            "Fica na Argentina, onde é a capital federal.",
            "Começa com a letra B."
        ]),
        city("Santiago", 3, [
            "Fica na América do Sul.",
            "Fica num vale cercado pela Cordilheira dos Andes.",
            "É a capital do país.",
            "Uma comida típica é a empanada.",
            "Um ponto famoso é o Cerro San Cristóbal.",
            "Fica no Chile.",
            "Começa com a letra S."
        ]),
        city("Lima", 3, [
            "Fica na América do Sul.",
            "Fica na costa do Oceano Pacífico, com clima de deserto e neblina frequente no inverno.",
            "É a capital do país.",
            "Um prato típico é o ceviche.",
            "Um ponto famoso é o centro histórico, Patrimônio Mundial da UNESCO.",
            "Fica no Peru.",
            "Começa com a letra L."
        ]),
        city("Bogotá", 3, [
            "Fica na América do Sul.",
            "Fica em altitude elevada, na Cordilheira dos Andes.",
            "É a capital do país.",
            "Um prato típico é o ajiaco, uma sopa com frango e batata.",
            "Um ponto famoso é o Monserrate, um morro com uma igreja no topo.",
            "Fica na Colômbia.",
            "Começa com a letra B."
        ]),
        city("Montevidéu", 3, [
            "Fica na América do Sul.",
            "Fica à beira do Rio da Prata, com uma orla extensa.",
            "É a capital do país.",
            "Um prato típico é o chivito.",
            "Um ponto famoso é o Mercado del Puerto.",
            "Fica no Uruguai.",
            "Começa com a letra M."
        ]),
        city("Paris", 1, [
            "Fica na Europa Ocidental.",
            "Fica numa planície cortada pelo Rio Sena.",
            "É a capital do país.",
            "Um prato típico é o croissant.",
            "Um ponto famoso é a Torre Eiffel.",
            "Fica na França.",
            "Começa com a letra P."
        ]),
        city("Roma", 1, [
            "Fica na Europa do Sul.",
            "Tem clima mediterrâneo, com verões quentes e secos.",
            "É a capital do país.",
            "Um prato típico é a carbonara.",
            "Um ponto famoso é o Coliseu.",
            "Fica na Itália.",
            "Começa com a letra R."
        ]),
        city("Londres", 1, [
            "Fica na Europa Ocidental.",
            "Fica às margens do Rio Tâmisa.",
            "É a capital do país.",
            "Um prato típico é o fish and chips.",
            "Um ponto famoso é a Tower Bridge.",
            "Fica na Inglaterra, no Reino Unido.",
            "Começa com a letra L."
        ]),
        city("Lisboa", 1, [
            "Fica na Europa, na Península Ibérica.",
            "Fica à beira do Rio Tejo, perto do Oceano Atlântico.",
            "É a capital do país.",
            "Um prato típico é o pastel de nata.",
            "Um ponto famoso é a Torre de Belém.",
            "Fica em Portugal.",
            "Começa com a letra L."
        ]),
        city("Madri", 2, [
            "Fica na Europa, na Península Ibérica.",
            "Fica no centro da Espanha, num planalto.",
            "É a capital do país.",
            "Um prato típico é o cocido madrileño, um cozido.",
            "Um ponto famoso é o Museu do Prado.",
            "Fica na Espanha.",
            "Começa com a letra M."
        ]),
        city("Berlim", 2, [
            "Fica na Europa Central.",
            "Fica às margens do Rio Spree.",
            "Foi dividida por um muro durante a Guerra Fria.",
            "Um prato típico é o currywurst, uma salsicha com molho de curry.",
            "Um ponto famoso é a Porta de Brandemburgo.",
            "Fica na Alemanha, da qual é a capital.",
            "Começa com a letra B."
        ]),
        city("Tóquio", 1, [
            "Fica na Ásia Oriental.",
            "Fica na ilha de Honshu, com clima úmido e chuvas no verão.",
            "É a capital do país.",
            "Uma comida muito associada à cidade é o ramen.",
            "Um ponto famoso é o cruzamento de Shibuya, um dos mais movimentados do mundo.",
            "Fica no Japão.",
            "Começa com a letra T."
        ]),
        city("Pequim", 1, [
            "Fica na Ásia Oriental.",
            "Tem verões quentes e invernos secos e frios.",
            "É a capital do país.",
            "Um prato típico é o pato laqueado.",
            "Um ponto famoso é a Cidade Proibida.",
            "Fica na China.",
            "Começa com a letra P."
        ]),
        city("Cairo", 1, [
            "Fica na África.",
            "Fica às margens do Rio Nilo, perto do deserto.",
            "É a capital do país.",
            "Um prato típico é o koshari.",
            "Um ponto famoso são as pirâmides de Gizé, nos arredores.",
            "Fica no Egito.",
            "Começa com a letra C."
        ]),
        city("Sydney", 2, [
            "Fica na Oceania.",
            "Fica à beira de uma grande baía, com muitas praias.",
            "Foi sede dos Jogos Olímpicos de 2000.",
            "Uma praia famosa é a Bondi Beach.",
            "Um ponto famoso é a Ópera, com cobertura em forma de velas.",
            "Fica na Austrália, no estado de Nova Gales do Sul.",
            "Começa com a letra S."
        ]),
        city("Nova Délhi", 3, [
            "Fica na Ásia, no sul do continente.",
            "Tem verões muito quentes e chuvas de monção.",
            "É a capital do país.",
            "Uma comida muito conhecida é o chaat, petiscos de rua.",
            "Um ponto famoso é o Portão da Índia.",
            "Fica na Índia.",
            "Começa com a letra N."
        ]),
        city("Bangcoc", 3, [
            "Fica no Sudeste Asiático.",
            "Fica numa planície à beira do Rio Chao Phraya, com muitos canais.",
            "É a capital do país.",
            "Uma sopa picante e azeda famosa é o tom yum.",
            "Um ponto famoso é o Grande Palácio.",
            "Fica na Tailândia.",
            "Começa com a letra B."
        ]),
        city("Cidade do Cabo", 3, [
            "Fica na África, no extremo sul do continente.",
            "Tem clima mediterrâneo, com invernos chuvosos e verões secos.",
            "É a capital legislativa do país.",
            "Uma comida típica é o bobotie, carne assada com cobertura de ovo.",
            "Um ponto famoso é a Montanha da Mesa.",
            "Fica na África do Sul, na província do Cabo Ocidental.",
            "Começa com a letra C."
        ]),
        city("Amsterdã", 2, [
            "Fica na Europa Ocidental.",
            "Tem muitos canais que cortam a cidade.",
            "Tem muitas bicicletas e ciclovias.",
            "Uma comida típica é o stroopwafel.",
            "Um ponto famoso é o Museu Van Gogh.",
            "Fica nos Países Baixos.",
            "Começa com a letra A."
        ]),
        city("Atenas", 2, [
            "Fica na Europa do Sul.",
            "Tem clima mediterrâneo, com verões quentes e secos.",
            "É uma das cidades habitadas mais antigas do mundo.",
            "Uma comida típica é o souvlaki.",
            "Um ponto famoso é a Acrópole.",
            "Fica na Grécia.",
            "Começa com a letra A."
        ]),
        city("Viena", 2, [
            "Fica na Europa Central.",
            "Fica às margens do Rio Danúbio.",
            "É a capital do país.",
            "Uma sobremesa famosa é a Sachertorte, um bolo de chocolate.",
            "Um ponto famoso é a Catedral de Santo Estêvão.",
            "Fica na Áustria.",
            "Começa com a letra V."
        ]),
        city("Barcelona", 2, [
            "Fica na Europa, na Península Ibérica.",
            "Fica à beira do Mar Mediterrâneo.",
            "É a capital da Catalunha, região do nordeste da Espanha.",
            "Uma comida típica é o pan con tomate.",
            "Um ponto famoso é a Sagrada Família, obra de Gaudí.",
            "Fica na Espanha, na Catalunha.",
            "Começa com a letra B."
        ])
    ]
}
