import Foundation

/// Atributo que uma pergunta testa. Os valores vêm dos fatos de cada lugar, tirados das pistas.
enum GeoAttribute: Hashable {
    case region(GeoRegion)
    case language(String)
    /// Localização do país, como aparece na pista (ex.: "na Espanha").
    case country(String)

    /// Texto da pergunta de sim ou não.
    var question: String {
        switch self {
        case .region(let region): return "Fica na \(region.label)?"
        case .language(let language): return "Um dos idiomas principais é o \(language)?"
        case .country(let phrase): return "Fica \(phrase)?"
        }
    }
}

/// Resposta a uma pergunta. "Não dá para saber" quando as pistas do lugar secreto não informam o atributo.
enum GeoAnswer: Equatable {
    case yes
    case no
    case unknown

    /// Palavra curta, usada no caderno e no feedback.
    var word: String {
        switch self {
        case .yes: return "sim"
        case .no: return "não"
        case .unknown: return "não dá para saber pelas pistas"
        }
    }
}

/// Resultado de uma pergunta: o atributo, a resposta e os suspeitos que ela descartou.
struct GeoQuestionOutcome {
    let attribute: GeoAttribute
    let answer: GeoAnswer
    let eliminated: [GeoPlace]
}

/// Resultado de uma acusação.
struct GeoAccusationOutcome {
    let suspect: GeoPlace
    let confidence: AccusationConfidence
    let correct: Bool
    /// Variação de pontos desta acusação: bônus se acertou com certeza, penalidade se errou.
    let delta: Int
}

/// Um caso de Onde Estou?: o lugar secreto, os suspeitos, as pistas reveladas, as perguntas e o caderno.
/// Só regras. A tela mostra o que esta estrutura devolve e não calcula nada por conta própria.
struct GeoInvestigation {
    let target: GeoPlace
    let suspects: [GeoPlace]
    private(set) var cluesShown = 1
    private(set) var questionsAsked = 0
    /// Acusações erradas.
    private(set) var misses = 0
    /// Soma das penalidades das acusações erradas (valores negativos).
    private(set) var penalties = 0
    private(set) var eliminatedIDs: Set<String> = []
    private(set) var askedAttributes: Set<GeoAttribute> = []
    private(set) var notebook = DetectiveNotebook()
    private(set) var step = 1
    /// Acusação certeira. Preenchida só quando o caso está resolvido.
    private(set) var solution: GeoAccusationOutcome?

    init(target: GeoPlace, suspects: [GeoPlace]) {
        self.target = target
        self.suspects = suspects
        if let first = target.clues.first {
            notebook.add(.clue, "Pista 1: \(first)", step: 1)
        }
    }

    // MARK: Estado

    var remainingSuspects: [GeoPlace] {
        suspects.filter { !eliminatedIDs.contains($0.id) }
    }

    var revealedClues: [String] {
        Array(target.clues.prefix(cluesShown))
    }

    var hiddenClues: [String] {
        Array(target.clues.dropFirst(cluesShown))
    }

    var canRevealClue: Bool {
        cluesShown < target.clues.count
    }

    var isSolved: Bool {
        solution != nil
    }

    /// Pontos finais do caso resolvido.
    var finalPoints: Int? {
        solution.map { projectedPoints($0.confidence) }
    }

    func isEliminated(_ place: GeoPlace) -> Bool {
        eliminatedIDs.contains(place.id)
    }

    /// Valor do caso antes das acusações: começa em 100 e cai com cada pista ou pergunta extra.
    var baseValue: Int {
        let value = GeoRules.basePoints - (cluesShown - 1) * GeoRules.pointsPerExtraClue - questionsAsked * GeoRules.pointsPerQuestion
        return max(GeoRules.minimumPoints, value)
    }

    /// Pontos que o caso daria se fosse resolvido agora com a confiança dada.
    func projectedPoints(_ confidence: AccusationConfidence) -> Int {
        let bonus = DetectiveScoring.accusationDelta(
            confidence: confidence,
            correct: true,
            caseValue: baseValue,
            missPenalty: GeoRules.pointsPerMiss
        )
        return max(GeoRules.minimumPoints, baseValue + penalties + bonus)
    }

    // MARK: Ações

    /// Mostra a próxima pista e anota no caderno. Devolve false se não há mais pistas.
    @discardableResult
    mutating func revealClue() -> Bool {
        guard canRevealClue else { return false }
        step += 1
        cluesShown += 1
        notebook.add(.clue, "Pista \(cluesShown): \(target.clues[cluesShown - 1])", step: step)
        return true
    }

    /// Perguntas que ainda separam os suspeitos restantes: as que têm "sim" e "não" entre eles.
    /// As mais equilibradas vêm primeiro.
    func availableQuestions() -> [GeoAttribute] {
        let pool = remainingSuspects
        let candidates = Set(pool.flatMap { Self.attributes(of: $0) }).subtracting(askedAttributes)
        var scored: [(attribute: GeoAttribute, score: Int)] = []
        for attribute in candidates {
            let answers = pool.compactMap { Self.holds(attribute, in: $0) }
            let yes = answers.filter { $0 }.count
            let no = answers.count - yes
            if yes > 0 && no > 0 {
                scored.append((attribute: attribute, score: min(yes, no)))
            }
        }
        let ordered = scored.sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.attribute.question < rhs.attribute.question
        }
        return ordered.prefix(GeoRules.questionsOffered).map { $0.attribute }
    }

    /// Faz uma pergunta. A resposta vem dos fatos do lugar secreto; os suspeitos que a contradizem são descartados.
    /// Nenhuma resposta verdadeira descarta o lugar secreto, porque ele sempre combina consigo mesmo.
    mutating func ask(_ attribute: GeoAttribute) -> GeoQuestionOutcome {
        step += 1
        questionsAsked += 1
        askedAttributes.insert(attribute)
        let answer = Self.answer(attribute, for: target)
        let contradicted = remainingSuspects.filter { Self.contradicts($0, attribute: attribute, answer: answer) }
        for suspect in contradicted {
            eliminatedIDs.insert(suspect.id)
        }
        if !contradicted.isEmpty {
            let names = contradicted.map { $0.name }.joined(separator: ", ")
            notebook.add(.contradiction, "«\(attribute.question)» \(answer.word). Contradiz: \(names).", step: step)
            for suspect in contradicted {
                notebook.add(.eliminated, "\(suspect.name) descartado.", step: step)
            }
        }
        return GeoQuestionOutcome(attribute: attribute, answer: answer, eliminated: contradicted)
    }

    /// Acusa um suspeito com a confiança dada. Acertar encerra o caso; errar descarta o suspeito e custa pontos.
    mutating func accuse(_ suspect: GeoPlace, confidence: AccusationConfidence) -> GeoAccusationOutcome {
        step += 1
        let correct = suspect.id == target.id
        let delta = DetectiveScoring.accusationDelta(
            confidence: confidence,
            correct: correct,
            caseValue: baseValue,
            missPenalty: GeoRules.pointsPerMiss
        )
        let outcome = GeoAccusationOutcome(suspect: suspect, confidence: confidence, correct: correct, delta: delta)
        if correct {
            solution = outcome
        } else {
            misses += 1
            penalties += delta
            eliminatedIDs.insert(suspect.id)
            notebook.add(.eliminated, "\(suspect.name) descartado: acusação errada.", step: step)
        }
        return outcome
    }

    // MARK: Fatos

    /// Atributos que um lugar tem, segundo as pistas: região, idiomas e país.
    static func attributes(of place: GeoPlace) -> [GeoAttribute] {
        let facts = place.facts
        let regions: [GeoAttribute] = facts.regions.map { GeoAttribute.region($0) }
        let languages: [GeoAttribute] = facts.languages.map { GeoAttribute.language($0) }
        let countries: [GeoAttribute] = facts.countryPhrase.map { [GeoAttribute.country($0)] } ?? []
        return regions + languages + countries
    }

    /// Se o lugar tem o atributo. Nil quando as pistas dele não informam.
    static func holds(_ attribute: GeoAttribute, in place: GeoPlace) -> Bool? {
        let facts = place.facts
        switch attribute {
        case .region(let region):
            return facts.regions.isEmpty ? nil : facts.regions.contains(region)
        case .language(let language):
            return facts.languages.isEmpty ? nil : facts.languages.contains(language)
        case .country(let phrase):
            guard let known = facts.countryPhrase else { return nil }
            return known == phrase
        }
    }

    /// Resposta verdadeira sobre o lugar secreto. Nil nas pistas vira "não dá para saber".
    static func answer(_ attribute: GeoAttribute, for target: GeoPlace) -> GeoAnswer {
        guard let value = holds(attribute, in: target) else { return .unknown }
        return value ? .yes : .no
    }

    /// Um suspeito contradiz a resposta quando o atributo dele é conhecido e vai no sentido oposto.
    static func contradicts(_ suspect: GeoPlace, attribute: GeoAttribute, answer: GeoAnswer) -> Bool {
        guard let has = holds(attribute, in: suspect) else { return false }
        switch answer {
        case .yes: return !has
        case .no: return has
        case .unknown: return false
        }
    }

    /// Filtra suspeitos pelo nome ou pelos apelidos, sem diferença de maiúsculas e acentos.
    static func matching(_ places: [GeoPlace], query: String) -> [GeoPlace] {
        let key = GeoCatalog.searchKey(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !key.isEmpty else { return places }
        return places.filter { place in
            ([place.name] + place.aliases).contains { GeoCatalog.searchKey($0).contains(key) }
        }
    }

    // MARK: Pistas e cena

    /// Tipo de cada pista, para o cartão. A primeira é o cartão-postal; comida vira objeto;
    /// idioma, moeda e a letra inicial viram bilhete; pontos famosos viram cartão-postal.
    static func clueKind(index: Int, text: String) -> DetectiveClueKind {
        if index == 0 { return .postal }
        let folded = GeoCatalog.searchKey(text)
        if folded.contains("comeca com a letra") || folded.contains("idioma") || folded.contains("moeda") {
            return .note
        }
        if ["prato", "comida", "sobremesa", "bandeira"].contains(where: { folded.contains($0) }) {
            return .object
        }
        if folded.contains("famos") {
            return .postal
        }
        return .text
    }

    /// Cena curta do caso, escolhida de forma estável pelo nome. Não revela o lugar.
    static func scene(for place: GeoPlace) -> String {
        let options = place.kind == .country ? countryScenes : cityScenes
        var text = options[stableIndex(of: place.name, count: options.count)]
        let hasFood = place.clues.contains { clue in
            let folded = GeoCatalog.searchKey(clue)
            return folded.contains("prato") || folded.contains("comida")
        }
        if hasFood {
            text += " Um cheiro de comida vem da rua."
        }
        return text
    }

    static func stableIndex(of name: String, count: Int) -> Int {
        let total = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return total % max(count, 1)
    }

    private static let countryScenes: [String] = [
        "Você acorda num lugar desconhecido com um cartão-postal amassado no bolso. Descubra em que país você está.",
        "Não há ninguém por perto para perguntar. No bolso, só um cartão-postal amassado. Em que país você está?",
        "Seu celular está sem sinal e a mala não é sua. O único registro é um cartão-postal amassado. Descubra em que país você está."
    ]

    private static let cityScenes: [String] = [
        "Você acorda num lugar desconhecido com um cartão-postal amassado no bolso. Descubra em que cidade você está.",
        "Não há ninguém por perto para perguntar. No bolso, só um cartão-postal amassado. Em que cidade você está?",
        "Seu celular está sem sinal e a mala não é sua. O único registro é um cartão-postal amassado. Descubra em que cidade você está."
    ]
}

extension GeoInvestigation {
    /// Suspeitos na forma da grade: a bandeira é o símbolo, os descartados ficam marcados e cada um leva a região do filtro.
    func suspectTiles(_ places: [GeoPlace]) -> [DetectiveSuspect] {
        places.map { place in
            DetectiveSuspect(
                id: place.id,
                name: place.name,
                badge: place.flag.isEmpty ? nil : place.flag,
                isEliminated: isEliminated(place),
                region: Self.detectiveRegion(of: place)
            )
        }
    }

    /// Região do filtro de um lugar, a partir dos fatos de região. Sem fato de região, nil (o suspeito aparece só em "Todos").
    /// Um lugar com duas regiões (a Turquia) leva a primeira na ordem dos chips, para o resultado não variar entre execuções.
    static func detectiveRegion(of place: GeoPlace) -> String? {
        let mapped = place.facts.regions.map { detectiveRegion($0) }
        return DetectiveRegion.order.first(where: { mapped.contains($0) })
    }

    /// Região do filtro para cada região do jogo. As três Américas viram "Américas".
    static func detectiveRegion(_ region: GeoRegion) -> String {
        switch region {
        case .americaDoSul, .americaCentral, .americaDoNorte: return DetectiveRegion.americas
        case .europa: return DetectiveRegion.europe
        case .asia: return DetectiveRegion.asia
        case .africa: return DetectiveRegion.africa
        case .oceania: return DetectiveRegion.oceania
        }
    }
}
