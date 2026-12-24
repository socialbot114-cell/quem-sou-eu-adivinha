import Foundation

/// Resultado da comparação entre o palpite e a resposta. O motivo de `close` nunca revela a resposta.
enum NearMissResult: Equatable {
    case exact
    case close(reason: String)
    case far
}

/// Detecta palpite quase certo, para o jogador corrigir a ortografia sem receber a resposta.
/// Acento, caixa, pontuação e espaços não contam. Aceita até 1 erro em resposta de 5 a 8 letras
/// e até 2 em resposta de 9 letras ou mais. Um alias vale como resposta.
enum NearMiss {
    static func check(guess: String, answer: String, aliases: [String]) -> NearMissResult {
        let typed = compact(guess)
        guard !typed.isEmpty else {
            return .far
        }

        let targets = ([answer] + aliases).map { compact($0) }.filter { !$0.isEmpty }
        if targets.contains(typed) {
            return .exact
        }

        for target in targets {
            let allowed = allowedDistance(for: target.count)
            guard allowed > 0 else {
                continue
            }
            let distance = levenshtein(typed, target)
            guard distance > 0, distance <= allowed else {
                continue
            }
            let missingLetter = distance == 1 && typed.count + 1 == target.count
            return .close(reason: missingLetter ? "faltou uma letra" : "quase! confira a ortografia")
        }
        return .far
    }

    /// Erros aceitos para uma resposta com `letters` letras: 0 até 4, 1 de 5 a 8, 2 a partir de 9.
    static func allowedDistance(for letters: Int) -> Int {
        if letters >= 9 {
            return 2
        }
        if letters >= 5 {
            return 1
        }
        return 0
    }

    /// Forma de comparação: sem acento, sem caixa, só letras e números, sem espaços nem pontuação.
    static func compact(_ text: String) -> [Character] {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        return Array(folded.filter({ $0.isLetter || $0.isNumber }))
    }

    /// Distância de Levenshtein (inserção, remoção e troca custam 1).
    static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty {
            return b.count
        }
        if b.isEmpty {
            return a.count
        }
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [Int](repeating: 0, count: b.count + 1)
            current[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            previous = current
        }
        return previous[b.count]
    }
}
