import Foundation

/// Uma rodada de Qual o filme?: o título sorteado e o nível pedido (1, 2 ou 3). A resposta é digitada, sem opções.
struct MoviesRound: Equatable {
    /// Número da rodada, de 1 a 8. No filme do dia, 1.
    let number: Int
    let level: Int
    let film: MoviesFilm
}

/// Uma rodada já resolvida: pontos ganhos e se foi acerto. Alimenta o resumo da partida, inclusive a parcial.
struct MoviesRoundResult: Equatable {
    let points: Int
    let correct: Bool
}

/// Resultado de um palpite (texto digitado ou sugestão tocada).
enum MoviesGuess: Equatable {
    /// É o título da rodada, por nome ou alias, sem caixa, acento, pontuação ou artigo inicial.
    case correct
    /// Quase: um erro de ortografia no título da rodada. Não custa pontos. `reason` vem de NearMiss e não revela a resposta.
    case nearMiss(reason: String)
    /// Outro título do banco. Custa pontos e conta como tentativa.
    case wrong(MoviesFilm)
    /// Texto que não corresponde a nenhum título do banco. Não é erro e não custa pontos.
    case notInList
}

/// Regras puras do Qual o filme?: rodadas, normalização, palpites, sugestões, pontuação e filme do dia.
/// Sem UI e sem Bundle. A pontuação final (piso de 10 e zero para erro) fica em SubGameScoring.
enum MoviesEngine {
    static let roundCount = 8
    /// Linhas de emoji por filme: a primeira é grátis; a segunda e a terceira são pagas.
    static let clueLineCount = 3
    /// Máximo de uma rodada, antes de descontar erros e pistas.
    static let maxRoundScore = 100
    /// Custo de cada erro. No erro número `wrongGuessLimit`, a rodada termina com 0 e mostra o título.
    static let wrongGuessCost = 20
    static let wrongGuessLimit = 3
    /// Custo de cada linha de emoji paga (a 2ª e a 3ª).
    static let extraLineCost = 10
    static let genreCost = 15
    static let decadeCost = 15
    /// Sugestões mostradas sob o campo.
    static let suggestionLimit = 5
    /// Com menos letras que isso, não há sugestões.
    static let minimumQueryLength = 2
    /// Artigos iniciais que não contam na comparação ("O Tubarão" é igual a "Tubarão").
    static let articles: Set<String> = ["o", "a", "os", "as", "um", "uma"]

    /// Nível da rodada: 1 a 3 é nível 1, 4 a 6 é nível 2 e 7 a 8 é nível 3.
    static func level(forRound number: Int) -> Int {
        if number <= 3 {
            return 1
        }
        if number <= 6 {
            return 2
        }
        return 3
    }

    /// Resumo das rodadas resolvidas até aqui: pontos somados, máximo (rodadas x 100) e quantas foram resolvidas.
    /// Sair no meio grava isso; com as 8 rodadas, `max` é o mesmo máximo da partida.
    static func partialSummary(results: [MoviesRoundResult]) -> (score: Int, max: Int, roundsResolved: Int) {
        let score = results.reduce(0) { $0 + $1.points }
        return (score: score, max: results.count * maxRoundScore, roundsResolved: results.count)
    }

    /// Pontos descontados até aqui. `extraLines` é o número de linhas pagas reveladas (0 a 2) e é limitado a esse intervalo.
    static func penalty(wrongGuesses: Int, extraLines: Int, genreShown: Bool, decadeShown: Bool) -> Int {
        let wrong = max(0, wrongGuesses)
        let lines = min(max(0, extraLines), clueLineCount - 1)
        let genre = genreShown ? genreCost : 0
        let decade = decadeShown ? decadeCost : 0
        return wrong * wrongGuessCost + lines * extraLineCost + genre + decade
    }

    /// Rótulo da pista de década: 2002 vira "anos 2000".
    static func decadeLabel(ano: Int) -> String {
        "anos \((ano / 10) * 10)"
    }

    /// Forma de comparação: sem acento, sem caixa, só letras e números, sem espaços e sem artigo inicial.
    /// "O Tubarão" e "tubarao" viram a mesma chave.
    static func key(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        var words = folded
            .split(whereSeparator: { !($0.isLetter || $0.isNumber) })
            .map { String($0) }
        if words.count > 1, articles.contains(words[0]) {
            words.removeFirst()
        }
        return words.joined()
    }

    /// Julga um palpite digitado contra o título da rodada e os outros títulos do banco.
    /// Ordem: acerto na resposta; título exato de outro filme; quase na resposta; e, por último, texto fora da lista.
    static func judge(_ typed: String, answer: MoviesFilm, catalog: [MoviesFilm]) -> MoviesGuess {
        let guess = key(typed)
        guard !guess.isEmpty else {
            return .notInList
        }
        let answerCheck = NearMiss.check(
            guess: guess,
            answer: key(answer.nome),
            aliases: answer.aliases.map { key($0) }
        )
        if answerCheck == .exact {
            return .correct
        }
        for film in catalog where film.id != answer.id {
            let check = NearMiss.check(guess: guess, answer: key(film.nome), aliases: film.aliases.map { key($0) })
            if check == .exact {
                return .wrong(film)
            }
        }
        if case let .close(reason) = answerCheck {
            return .nearMiss(reason: reason)
        }
        return .notInList
    }

    /// Sugestões para o texto digitado: até `suggestionLimit` títulos do banco, a partir de `minimumQueryLength` letras.
    /// Quem começa com o texto vem antes de quem só contém o texto. Títulos já errados na rodada ficam de fora.
    static func suggestions(for typed: String, in catalog: [MoviesFilm], excluding tried: Set<String>) -> [MoviesFilm] {
        let query = key(typed)
        guard query.count >= minimumQueryLength else {
            return []
        }
        var starts: [MoviesFilm] = []
        var inside: [MoviesFilm] = []
        for film in catalog where !tried.contains(film.id) {
            let names = ([film.nome] + film.aliases).map { key($0) }
            if names.contains(where: { $0.hasPrefix(query) }) {
                starts.append(film)
            } else if names.contains(where: { $0.contains(query) }) {
                inside.append(film)
            }
        }
        return Array((starts + inside).prefix(suggestionLimit))
    }

    /// Sorteia a partida com o gerador do sistema.
    static func makeMatch(from catalog: [MoviesFilm]) -> [MoviesRound] {
        var generator = SystemRandomNumberGenerator()
        return makeMatch(from: catalog, using: &generator)
    }

    /// Sorteia a partida: 8 rodadas, níveis 1, 1, 1, 2, 2, 2, 3, 3 e nenhum título repetido.
    /// Com gerador de semente fixa, a partida se repete. Um nível sem títulos suficientes encerra a lista mais cedo.
    static func makeMatch<G: RandomNumberGenerator>(from catalog: [MoviesFilm], using generator: inout G) -> [MoviesRound] {
        var usedIDs = Set<String>()
        var rounds: [MoviesRound] = []
        for number in 1...roundCount {
            let roundLevel = level(forRound: number)
            let pool = catalog
                .filter { $0.nivel == roundLevel && !usedIDs.contains($0.id) }
                .shuffled(using: &generator)
            guard let film = pool.first else {
                break
            }
            usedIDs.insert(film.id)
            rounds.append(MoviesRound(number: number, level: roundLevel, film: film))
        }
        return rounds
    }

    /// Filme do dia: o mesmo para todos no dia, pelo índice de `SubGameScoring.dailyIndex` sobre o banco ordenado por id.
    static func dailyFilm(from catalog: [MoviesFilm], date: Date = Date()) -> MoviesFilm? {
        let ordered = catalog.sorted { $0.id < $1.id }
        guard !ordered.isEmpty else {
            return nil
        }
        return ordered[SubGameScoring.dailyIndex(count: ordered.count, date: date)]
    }

    /// Rodada única do filme do dia.
    static func dailyRound(for film: MoviesFilm) -> MoviesRound {
        MoviesRound(number: 1, level: film.nivel, film: film)
    }
}

/// Filme do dia: uma partida por dia de Brasília por aparelho. Grava "yyyy-MM-dd" em `movies.daily.lastPlayed`.
enum MoviesDailyStore {
    static let key = "movies.daily.lastPlayed"

    static func dayKey(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func hasPlayed(today date: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        defaults.string(forKey: key) == dayKey(for: date)
    }

    static func markPlayed(on date: Date = Date(), defaults: UserDefaults = .standard) {
        defaults.set(dayKey(for: date), forKey: key)
    }
}
