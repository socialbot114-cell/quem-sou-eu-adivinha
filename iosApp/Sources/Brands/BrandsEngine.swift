import Foundation

/// Uma rodada de Qual é a marca?: a marca e 4 opções (a certa e 3 do mesmo setor), já embaralhadas.
struct BrandsRound: Equatable {
    /// Número da rodada, de 1 a 10. A marca do dia tem uma rodada só, com número 1.
    let number: Int
    /// Nível pedido para a rodada (1, 2 ou 3).
    let level: Int
    let answer: BrandsBrand
    let options: [BrandsBrand]
}

/// Uma rodada já resolvida: pontos ganhos e se foi acerto. Alimenta o resumo da partida, inclusive a parcial.
struct BrandsRoundResult: Equatable {
    let points: Int
    let correct: Bool
}

/// Regras puras do Qual é a marca?: rodadas, distratores, pistas, pontuação e dia. Sem UI e sem Bundle.
/// A pontuação final (piso de 10 e zero para erro) fica em SubGameScoring.
enum BrandsEngine {
    static let roundCount = 10
    static let optionCount = 4
    /// Máximo de uma rodada, antes de descontar erros e pistas.
    static let maxRoundScore = 100
    /// Custo de cada erro. A opção errada some.
    static let wrongGuessCost = 25
    /// Erro número 3: a rodada termina com 0 e mostra a resposta.
    static let wrongGuessLimit = 3
    /// Custo de cada pista paga (pistas 2, 3 e 4).
    static let paidClueCost = 15
    /// Pistas pagas por rodada: as três últimas, na ordem.
    static let maxPaidClues = BrandsCatalog.clueCount - 1
    /// Custo da primeira letra. Uma vez por rodada.
    static let letterCost = 20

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

    /// Pontos descontados até aqui: erros, pistas pagas e letra. Pistas pagas são limitadas a `maxPaidClues`.
    static func penalty(wrongGuesses: Int, paidClues: Int, letterUsed: Bool) -> Int {
        let wrong = max(0, wrongGuesses)
        let clues = min(max(0, paidClues), maxPaidClues)
        return wrong * wrongGuessCost + clues * paidClueCost + (letterUsed ? letterCost : 0)
    }

    /// Resumo das rodadas resolvidas até aqui: pontos somados, máximo (rodadas x 100) e quantas foram resolvidas.
    /// Sair no meio grava isso; com as 10 rodadas, `max` é o máximo da partida.
    static func partialSummary(results: [BrandsRoundResult]) -> (score: Int, max: Int, roundsResolved: Int) {
        let score = results.reduce(0) { $0 + $1.points }
        return (score: score, max: results.count * maxRoundScore, roundsResolved: results.count)
    }

    static func isCorrect(_ option: BrandsBrand, in round: BrandsRound) -> Bool {
        option.id == round.answer.id
    }

    /// Primeira letra do nome, em maiúscula. É a pista paga de letra.
    static func firstLetter(of name: String) -> String {
        String(name.prefix(1)).uppercased()
    }

    /// Sorteia a partida com o gerador do sistema.
    static func makeMatch(from catalog: [BrandsBrand]) -> [BrandsRound] {
        var generator = SystemRandomNumberGenerator()
        return makeMatch(from: catalog, using: &generator)
    }

    /// Sorteia a partida: 10 rodadas, 4 opções em cada uma e nenhuma marca como resposta mais de uma vez.
    /// Os níveis seguem `level(forRound:)`. Se o nível esgota, a rodada usa o banco geral. Com semente fixa, a partida se repete.
    /// Devolve menos de 10 rodadas só se o banco não tiver marcas suficientes para as opções.
    static func makeMatch<G: RandomNumberGenerator>(from catalog: [BrandsBrand], using generator: inout G) -> [BrandsRound] {
        var answeredIDs = Set<String>()
        var rounds: [BrandsRound] = []
        for number in 1...roundCount {
            let roundLevel = level(forRound: number)
            let fresh = catalog
                .filter { !answeredIDs.contains($0.id) }
                .shuffled(using: &generator)
            let pool = fresh.filter { $0.nivel == roundLevel } + fresh.filter { $0.nivel != roundLevel }

            var found: (answer: BrandsBrand, wrong: [BrandsBrand])?
            for candidate in pool {
                let wrong = distractors(for: candidate, in: catalog, using: &generator)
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
            rounds.append(BrandsRound(number: number, level: roundLevel, answer: pick.answer, options: options))
        }
        return rounds
    }

    /// Três distratores do mesmo setor da resposta. Primeiro os do mesmo nível; depois os de outros níveis do setor.
    /// Não repete e nunca é a própria resposta. Pode devolver menos de três se o setor for muito pequeno.
    static func distractors<G: RandomNumberGenerator>(
        for answer: BrandsBrand,
        in catalog: [BrandsBrand],
        using generator: inout G
    ) -> [BrandsBrand] {
        let sameSector = catalog.filter { $0.categoria == answer.categoria && $0.id != answer.id }
        let tiers = [
            sameSector.filter { $0.nivel == answer.nivel },
            sameSector.filter { $0.nivel != answer.nivel }
        ]

        let needed = optionCount - 1
        var chosen: [BrandsBrand] = []
        var taken = Set<String>([answer.id])
        for tier in tiers {
            for candidate in tier.shuffled(using: &generator) {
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

    /// Marca do dia: igual para todos com o mesmo banco. A resposta vem de `SubGameScoring.dailyIndex`
    /// sobre o banco ordenado por id. Os distratores e a ordem das opções usam o gerador dado.
    static func dailyRound<G: RandomNumberGenerator>(
        from catalog: [BrandsBrand],
        date: Date = Date(),
        using generator: inout G
    ) -> BrandsRound? {
        let ordered = catalog.sorted { $0.id < $1.id }
        guard !ordered.isEmpty else {
            return nil
        }
        let answer = ordered[SubGameScoring.dailyIndex(count: ordered.count, date: date)]
        let wrong = distractors(for: answer, in: catalog, using: &generator)
        guard wrong.count == optionCount - 1 else {
            return nil
        }
        let options = ([answer] + wrong).shuffled(using: &generator)
        return BrandsRound(number: 1, level: answer.nivel, answer: answer, options: options)
    }

    /// Marca do dia com o gerador do sistema para as opções.
    static func dailyRound(from catalog: [BrandsBrand], date: Date = Date()) -> BrandsRound? {
        var generator = SystemRandomNumberGenerator()
        return dailyRound(from: catalog, date: date, using: &generator)
    }
}

/// Marca do dia já jogada: uma por dia de Brasília e por aparelho. Fica em UserDefaults, chave `brands.daily.lastPlayed`.
enum BrandsDailyStore {
    static let key = "brands.daily.lastPlayed"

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
