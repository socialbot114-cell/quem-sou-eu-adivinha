import Foundation

/// Uma rodada de Qual bandeira?: a resposta e as 4 opções, já embaralhadas.
struct FlagsRound: Equatable {
    /// Número da rodada, de 1 a 10.
    let number: Int
    /// Nível de dificuldade pedido para a rodada (1, 2 ou 3).
    let level: Int
    let answer: FlagsCountry
    let options: [FlagsCountry]
}

/// Uma rodada já resolvida: pontos ganhos e se foi acerto. Alimenta o resumo da partida, inclusive a parcial.
struct FlagsRoundResult: Equatable {
    let points: Int
    let correct: Bool
}

/// Regras puras do Qual bandeira?: rodadas, distratores, emoji da bandeira, descrição de cores e pontuação.
/// Sem UI e sem Bundle. A pontuação final (piso de 10 e zero para erro) fica em SubGameScoring.
enum FlagsEngine {
    static let roundCount = 10
    static let optionCount = 4
    /// Máximo de uma rodada, antes de descontar erros e pistas.
    static let maxRoundScore = 100
    /// Custo de cada erro. A opção errada some.
    static let wrongGuessCost = 25
    /// Erro número 3: a rodada termina com 0 e mostra a resposta.
    static let wrongGuessLimit = 3
    /// Custo das pistas pagas, na ordem em que aparecem: dica 2, dica 3 e primeira letra.
    static let paidHintCosts = [15, 15, 20]

    /// Resumo das rodadas resolvidas até aqui: pontos somados, máximo (rodadas x 100) e quantas foram resolvidas.
    /// Sair no meio grava isso; com as 10 rodadas, `max` é o mesmo máximo da partida.
    static func partialSummary(results: [FlagsRoundResult]) -> (score: Int, max: Int, roundsResolved: Int) {
        let score = results.reduce(0) { $0 + $1.points }
        return (score: score, max: results.count * maxRoundScore, roundsResolved: results.count)
    }

    /// Nível da rodada: 1 a 3 é nível 1, 4 a 7 é nível 2 e 8 a 10 é nível 3.
    static func level(forRound number: Int) -> Int {
        if number <= 3 {
            return 1
        }
        if number <= 7 {
            return 2
        }
        return 3
    }

    /// Pontos descontados até aqui: erros e pistas pagas. `paidHintsUsed` vai de 0 a 3 e é limitado a esse intervalo.
    static func penalty(wrongGuesses: Int, paidHintsUsed: Int) -> Int {
        let wrong = max(0, wrongGuesses)
        let hints = min(max(0, paidHintsUsed), paidHintCosts.count)
        return wrong * wrongGuessCost + paidHintCosts.prefix(hints).reduce(0, +)
    }

    static func isCorrect(_ option: FlagsCountry, in round: FlagsRound) -> Bool {
        option.id == round.answer.id
    }

    /// Bandeira em emoji, feita com os indicadores regionais do código ISO alfa-2. Nil se o código não tem 2 letras A a Z.
    static func flagEmoji(iso: String) -> String? {
        let letters = iso.uppercased()
        guard letters.count == 2 else {
            return nil
        }
        var result = ""
        for scalar in letters.unicodeScalars {
            // Indicadores regionais começam em U+1F1E6, a letra A. Só A a Z são aceitos.
            guard scalar.value >= 65, scalar.value <= 90, let regional = Unicode.Scalar(127_397 + scalar.value) else {
                return nil
            }
            result.unicodeScalars.append(regional)
        }
        return result
    }

    /// Descrição neutra das cores, para o VoiceOver. Não cita o país.
    static func colorDescription(_ colors: [String]) -> String {
        switch colors.count {
        case 0:
            return "Cores não informadas."
        case 1:
            return "Cor: \(colors[0])."
        default:
            let head = colors.dropLast().joined(separator: ", ")
            return "Cores: \(head) e \(colors[colors.count - 1])."
        }
    }

    /// Primeira letra do nome, em maiúscula. É a pista paga de letra.
    static func firstLetter(of name: String) -> String {
        String(name.prefix(1)).uppercased()
    }

    /// Sorteia a partida com o gerador do sistema.
    static func makeMatch(from catalog: [FlagsCountry], preferring: Set<String> = []) -> [FlagsRound] {
        var generator = SystemRandomNumberGenerator()
        return makeMatch(from: catalog, preferring: preferring, using: &generator)
    }

    /// Sorteia a partida: 10 rodadas, 4 opções em cada uma e nenhum país como resposta mais de uma vez.
    /// Os níveis seguem `level(forRound:)`. Com gerador de semente fixa, a partida se repete.
    /// `preferring` (revisão de erros) põe essas bandeiras na frente do sorteio de cada nível; vazio é o sorteio normal.
    static func makeMatch<G: RandomNumberGenerator>(from catalog: [FlagsCountry], preferring: Set<String> = [], using generator: inout G) -> [FlagsRound] {
        var byId: [String: FlagsCountry] = [:]
        for country in catalog where byId[country.id] == nil {
            byId[country.id] = country
        }

        var answeredIDs = Set<String>()
        var rounds: [FlagsRound] = []
        for number in 1...roundCount {
            let roundLevel = level(forRound: number)
            let fresh = catalog
                .filter { $0.nivel == roundLevel && !answeredIDs.contains($0.id) }
                .shuffled(using: &generator)
            // Bandeiras de `preferring` vêm antes; a ordem sorteada se mantém dentro de cada grupo.
            let pool = fresh.filter { preferring.contains($0.id) } + fresh.filter { !preferring.contains($0.id) }

            var found: (answer: FlagsCountry, wrong: [FlagsCountry])?
            for candidate in pool {
                let wrong = distractors(for: candidate, in: catalog, byId: byId, using: &generator)
                if wrong.count == optionCount - 1 {
                    found = (candidate, wrong)
                    break
                }
            }
            guard let pick = found else {
                break
            }

            answeredIDs.insert(pick.answer.id)
            let options = ([pick.answer] + pick.wrong).shuffled(using: &generator)
            rounds.append(FlagsRound(number: number, level: roundLevel, answer: pick.answer, options: options))
        }
        return rounds
    }

    /// Três distratores do mesmo nível da resposta, nesta ordem de preferência:
    /// 1. `alternativas` (similares); 2. mesmo continente; 3. qualquer país do mesmo nível.
    /// Não repete e nunca é a própria resposta. Pode devolver menos de três se o nível for muito pequeno.
    static func distractors<G: RandomNumberGenerator>(
        for answer: FlagsCountry,
        in catalog: [FlagsCountry],
        byId: [String: FlagsCountry],
        using generator: inout G
    ) -> [FlagsCountry] {
        let similar = answer.alternativas
            .compactMap { byId[$0] }
            .filter { $0.nivel == answer.nivel && $0.id != answer.id }
        let sameContinent = catalog.filter {
            $0.nivel == answer.nivel && $0.categoria == answer.categoria && $0.id != answer.id
        }
        let sameLevel = catalog.filter { $0.nivel == answer.nivel && $0.id != answer.id }

        let needed = optionCount - 1
        var chosen: [FlagsCountry] = []
        var taken = Set<String>([answer.id])
        for tier in [similar, sameContinent, sameLevel] {
            let shuffled = tier.shuffled(using: &generator)
            for candidate in shuffled {
                if chosen.count >= needed {
                    break
                }
                if taken.contains(candidate.id) {
                    continue
                }
                chosen.append(candidate)
                taken.insert(candidate.id)
            }
            if chosen.count >= needed {
                break
            }
        }
        return chosen
    }
}
