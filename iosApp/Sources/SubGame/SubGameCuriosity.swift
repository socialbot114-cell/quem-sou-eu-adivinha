import Foundation

/// Curiosidade do fim de rodada. O fato vem do banco de dados e é a única fonte: o modelo só reescreve
/// em uma frase. Sem IA, com saída inválida ou fora do tempo, devolve o próprio `fact`.
enum SubGameCuriosity {
    static func line(kind: SubGameKind, subject: String, fact: String) async -> String {
        guard !fact.isEmpty, SubGameAIClient.isAvailable else {
            return fact
        }
        let instructions = """
        Você reescreve um fato curioso em uma frase curta, em português do Brasil, para um jogo de adivinhação.
        Use somente as informações do fato recebido. Não acrescente nenhum fato, nome, data ou número novo.
        Sem emojis, sem aspas e sem explicações. Responda só com a frase.
        """
        let prompt = "Jogo: \(SubGameAIClient.gameName(kind)). Assunto: \(subject). Fato: \(fact)"
        let raw = await SubGameAIClient.generate(instructions: instructions, prompt: prompt, temperature: 0.6, maxTokens: 60)
        return SubGameAIClient.validated(raw, sources: [fact, subject]) ?? fact
    }
}
