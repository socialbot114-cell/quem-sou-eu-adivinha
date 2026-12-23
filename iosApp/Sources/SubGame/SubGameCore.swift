import Foundation

/// Os sub-jogos offline do roadmap 2.2.0 e 2.3.0.
enum SubGameKind: String, CaseIterable {
    case flags, hangman, movies, brands
}

/// Pontuação comum dos sub-jogos (docs/roadmap-2.2.0/SPECS.md, seção 0). Funções puras, sem estado.
enum SubGameScoring {
    /// Pontos de uma rodada. Acerto vale `base - penalty`, com piso de 10. Erro ou rodada pulada vale 0.
    static func roundScore(base: Int = 100, penalty: Int, correct: Bool) -> Int {
        guard correct else { return 0 }
        return max(10, base - penalty)
    }

    /// Índice determinístico do desafio do dia, sempre em 0..<count.
    /// Conta os dias desde 2026-01-01 no fuso America/Sao_Paulo, multiplica por 311 e aplica módulo `count`.
    /// Com `count` menor ou igual a zero, devolve 0.
    static func dailyIndex(count: Int, date: Date = Date()) -> Int {
        guard count > 0 else { return 0 }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current

        var originParts = DateComponents()
        originParts.year = 2026
        originParts.month = 1
        originParts.day = 1
        guard let origin = calendar.date(from: originParts) else { return 0 }

        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: origin),
            to: calendar.startOfDay(for: date)
        ).day ?? 0

        // Datas anteriores a 2026 dão dias negativos; o ajuste final mantém o resultado não negativo.
        return ((days * 311) % count + count) % count
    }
}
