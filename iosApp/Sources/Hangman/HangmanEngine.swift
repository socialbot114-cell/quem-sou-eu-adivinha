import Foundation

/// Motor puro da Forca Brasileira: normalização, rodada, pontuação, sorteio e dia. Sem SwiftUI.
/// Pontuação e piso de 10 vêm de `SubGameScoring` (docs/roadmap-2.2.0/SPECS.md, seção 4).
enum HangmanEngine {
    static let maxErrors = 6
    /// Nível de cada rodada do solo, na ordem. Cinco palavras, de categorias diferentes.
    static let soloLevels = [1, 1, 2, 2, 3]
    static let errorCost = 12
    static let hintCost = 20
    static let revealCost = 15
    static let wordMaxScore = 100
    static let soloMaxScore = 500
    /// Teclado em quatro fileiras de até sete teclas, em ordem alfabética. A última fileira tem 5 letras; a view completa com vazios.
    static let keyRows = ["ABCDEFG", "HIJKLMN", "OPQRSTU", "VWXYZ"]
    static let letters: Set<String> = Set(keyRows.joined().map { String($0) })
    static let vowels: Set<String> = ["A", "E", "I", "O", "U"]

    /// "1 erro de 6", "0 erros de 6", "2 erros de 6". Pt-BR: o singular vale só para 1.
    static func errorsText(_ count: Int) -> String {
        "\(count) \(count == 1 ? "erro" : "erros") de \(maxErrors)"
    }

    /// Maiúscula sem acento e sem cedilha: "Ilhéus" vira "ILHEUS" e "Ç" vira "C".
    static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
            .uppercased()
    }

    /// Palavra jogável: de 4 a 12 letras, sem espaço, hífen ou número.
    static func isPlayable(_ normalized: String) -> Bool {
        (4...12).contains(normalized.count) && normalized.allSatisfy { letters.contains(String($0)) }
    }

    /// Sorteio do solo: uma palavra por nível de `soloLevels`, todas de categorias diferentes. Nil se o banco não cobre o sorteio.
    /// `preferring` (revisão de erros) põe essas palavras na frente do sorteio; vazio é o sorteio normal.
    static func soloDeck<G: RandomNumberGenerator>(from bank: [HangmanWord], preferring: Set<String> = [], generator: inout G) -> [HangmanWord]? {
        let shuffled = bank.shuffled(using: &generator)
        let ordered = shuffled.filter { preferring.contains($0.id) } + shuffled.filter { !preferring.contains($0.id) }
        var deck: [HangmanWord] = []
        var categories: Set<String> = []
        for level in soloLevels {
            guard let pick = ordered.first(where: { $0.level == level && !categories.contains($0.categoryID) }) else {
                return nil
            }
            deck.append(pick)
            categories.insert(pick.categoryID)
        }
        return deck
    }

    /// Resumo das palavras resolvidas até aqui: pontos somados, máximo (palavras x 100) e quantas foram resolvidas.
    /// Sair no meio grava isso; com as 5 palavras do solo, `max` é `soloMaxScore`.
    static func partialSummary(results: [HangmanWordResult]) -> (score: Int, max: Int, roundsResolved: Int) {
        let score = results.reduce(0) { $0 + $1.points }
        return (score: score, max: results.count * wordMaxScore, roundsResolved: results.count)
    }

    /// Palavra do dia: igual para todos com o mesmo banco, pelo índice de `SubGameScoring.dailyIndex` (dia de Brasília).
    static func dailyWord(from bank: [HangmanWord], date: Date = Date()) -> HangmanWord? {
        guard !bank.isEmpty else { return nil }
        return bank[SubGameScoring.dailyIndex(count: bank.count, date: date)]
    }
}

enum HangmanGuessOutcome: Equatable {
    case correct
    case wrong
    /// Letra já usada: não gasta vida.
    case alreadyUsed
    /// Entrada que não é letra, ou palavra já encerrada.
    case ignored
}

enum HangmanKeyState: Equatable {
    case unused
    case correct
    case wrong
}

struct HangmanWordResult: Equatable {
    let word: HangmanWord
    let won: Bool
    let wrongCount: Int
    let hintUsed: Bool
    let revealUsed: Bool
    let points: Int
}

/// Estado de uma palavra em andamento. Letras com acento contam como a letra base (Á conta como A, Ç como C).
struct HangmanRound: Equatable {
    let word: HangmanWord
    /// Letras base distintas da palavra, sem repetição.
    private(set) var wordLetters: Set<String>
    /// Todas as letras já usadas, certas ou erradas, inclusive as reveladas.
    private(set) var usedLetters: Set<String> = []
    private(set) var wrongCount = 0
    private(set) var hintUsed = false
    private(set) var revealUsed = false

    init(word: HangmanWord) {
        self.word = word
        self.wordLetters = Set(word.normalized.map { String($0) })
    }

    var isWon: Bool {
        wordLetters.isSubset(of: usedLetters)
    }

    var isLost: Bool {
        wrongCount >= HangmanEngine.maxErrors
    }

    var isOver: Bool {
        isWon || isLost
    }

    var canReveal: Bool {
        !isOver && !revealUsed && !remainingConsonants.isEmpty
    }

    /// Consoantes da palavra que ainda não foram usadas, em ordem alfabética.
    var remainingConsonants: [String] {
        wordLetters.subtracting(usedLetters).subtracting(HangmanEngine.vowels).sorted()
    }

    /// Penalidade da rodada: 12 por erro, 20 pela dica e 15 pela letra revelada.
    var penalty: Int {
        HangmanEngine.errorCost * wrongCount
            + (hintUsed ? HangmanEngine.hintCost : 0)
            + (revealUsed ? HangmanEngine.revealCost : 0)
    }

    /// Resultado final da palavra. Só vale quando `isOver`; antes disso, a pontuação é 0.
    var result: HangmanWordResult {
        let won = isWon
        return HangmanWordResult(
            word: word,
            won: won,
            wrongCount: wrongCount,
            hintUsed: hintUsed,
            revealUsed: revealUsed,
            points: SubGameScoring.roundScore(penalty: penalty, correct: won)
        )
    }

    func keyState(_ letter: String) -> HangmanKeyState {
        guard usedLetters.contains(letter) else { return .unused }
        return wordLetters.contains(letter) ? .correct : .wrong
    }

    /// Uma posição por letra da palavra: a letra com acento quando já foi adivinhada (ou com `revealAll`), nil quando oculta.
    func tiles(revealAll: Bool = false) -> [String?] {
        word.display.map { (char: Character) -> String? in
            let base = HangmanEngine.normalize(String(char))
            return (revealAll || usedLetters.contains(base)) ? String(char).uppercased() : nil
        }
    }

    /// Tenta uma letra. Aceita maiúscula, minúscula e acento; ignora o que não for letra.
    mutating func guess(_ typed: String) -> HangmanGuessOutcome {
        guard !isOver else { return .ignored }
        let letter = HangmanEngine.normalize(typed)
        guard HangmanEngine.letters.contains(letter) else { return .ignored }
        guard !usedLetters.contains(letter) else { return .alreadyUsed }
        usedLetters.insert(letter)
        if wordLetters.contains(letter) {
            return .correct
        }
        wrongCount += 1
        return .wrong
    }

    /// Libera a dica escrita (custa 20). Uma vez por palavra. Devolve falso se já foi usada ou a palavra acabou.
    mutating func useHint() -> Bool {
        guard !isOver, !hintUsed else { return false }
        hintUsed = true
        return true
    }

    /// Revela uma consoante correta, sorteada (custa 15, sem erro). Uma vez por palavra.
    @discardableResult
    mutating func revealConsonant<G: RandomNumberGenerator>(using generator: inout G) -> String? {
        guard canReveal, let letter = remainingConsonants.randomElement(using: &generator) else { return nil }
        revealUsed = true
        usedLetters.insert(letter)
        return letter
    }
}

/// Dia da palavra do dia. Grava "yyyy-MM-dd" (dia de Brasília) em `hangman.daily.lastPlayed`,
/// formato que `DailyChallengeCard.isPlayedToday` também aceita.
enum HangmanDailyStore {
    static let key = "hangman.daily.lastPlayed"

    static func dayKey(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func hasPlayed(today date: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        let today = dayKey(for: date)
        let stored = defaults.object(forKey: key)
        if let text = stored as? String {
            return text == today
        }
        if let stamp = stored as? Date {
            return dayKey(for: stamp) == today
        }
        return false
    }

    static func markPlayed(on date: Date = Date(), defaults: UserDefaults = .standard) {
        defaults.set(dayKey(for: date), forKey: key)
    }
}
