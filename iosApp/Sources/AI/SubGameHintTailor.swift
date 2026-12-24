import Foundation

/// Reescreve a dica do banco depois de um palpite errado. O motor não passa a resposta: a IA só vê a dica
/// original e o palpite, então não tem como citar a resposta. Sem IA, com saída inválida ou fora do tempo,
/// devolve a dica original.
enum SubGameHintTailor {
    static func line(kind: SubGameKind, hint: String, wrongGuess: String) async -> String {
        guard !hint.isEmpty, SubGameAIClient.isAvailable else {
            return hint
        }
        let instructions = """
        Você reescreve uma dica de um jogo de adivinhação, em português do Brasil, em uma frase curta.
        Use somente as informações da dica original. Não acrescente nenhum nome, número ou fato novo.
        Sem emojis, sem aspas e sem explicações. Responda só com a frase reescrita.
        """
        let prompt = "Jogo: \(SubGameAIClient.gameName(kind)). Dica original: \(hint). Palpite errado: \(wrongGuess). Reescreva a dica levando em conta que o palpite está errado."
        let raw = await SubGameAIClient.generate(instructions: instructions, prompt: prompt, temperature: 0.7, maxTokens: 60)
        return SubGameAIClient.validated(raw, sources: [hint, wrongGuess]) ?? hint
    }
}
