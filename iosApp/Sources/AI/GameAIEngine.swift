#if canImport(FoundationModels)
import Foundation
import FoundationModels

/// Saída guiada de pickClue: só o número da opção escolhida.
@available(iOS 26.0, *)
@Generable
struct AIClueChoice {
    @Guide(description: "Número inteiro, começando em 0, da opção escolhida.")
    var index: Int
}

/// Saída guiada de interpretAnswer: um dos cinco valores de AIAnswer.
@available(iOS 26.0, *)
@Generable
struct AIAnswerChoice {
    @Guide(.anyOf(["yes", "probablyYes", "unknown", "probablyNo", "no"]))
    var answer: String
}

/// Chamadas ao modelo on-device. Só GameAI usa, dentro de `if #available(iOS 26.0, *)`.
/// Cada chamada abre uma sessão nova (nada vaza entre bots), tem limite de ~4 s e
/// devolve nil em qualquer erro. Quem chama valida o resultado antes de usar.
@available(iOS 26.0, *)
enum GameAIEngine {
    private static let timeout: Double = 4

    static var isModelReady: Bool {
        if case .available = SystemLanguageModel.default.availability {
            return true
        }
        return false
    }

    // MARK: - Spy mode

    static func pickClue(persona: String, isSpy: Bool, location: String?, heard: [String], candidates: [String]) async -> Int? {
        guard isModelReady else { return nil }
        // Com uma opção só não há escolha a fazer; com nenhuma, não há o que dizer.
        guard candidates.count > 1 else { return candidates.isEmpty ? nil : 0 }

        var lines: [String] = [
            "Você está numa rodada de 'Quem é o Impostor?' e vai dar a sua pista agora.",
            "Seu jeito de falar: \(persona).",
        ]
        if !isSpy, let place = location {
            lines.append("Você sabe o local secreto: \(place). Escolha a pista mais sutil: prova que você conhece o lugar sem entregá-lo de graça.")
        } else {
            lines.append("Você é o impostor e não sabe o local. Escolha a pista que soe como de quem conhece o lugar, sem se entregar.")
        }
        if !heard.isEmpty {
            lines.append("Pistas já ditas: \(heard.suffix(8).joined(separator: " | ")).")
        }
        lines.append("Opções:")
        for (offset, option) in candidates.enumerated() {
            lines.append("\(offset). \(option)")
        }
        lines.append("Responda só com o número da opção.")
        let prompt = lines.joined(separator: "\n")
        let instructions = clueInstructions

        let chosen: Int? = await raced(timeout: timeout, fallback: nil) { () async -> Int? in
            let session = LanguageModelSession(instructions: instructions)
            let response = try? await session.respond(
                to: prompt,
                generating: AIClueChoice.self,
                options: GenerationOptions(temperature: 0.5, maximumResponseTokens: 16)
            )
            return response?.content.index
        }
        guard let index = chosen, candidates.indices.contains(index) else { return nil }
        return index
    }

    static func reaction(persona: String, speaker: String, target: String, clue: String, verdict: String) async -> String? {
        guard isModelReady else { return nil }
        var lines: [String] = ["Você é \(speaker), com jeito \(persona), numa mesa de jogo."]
        if target.isEmpty {
            lines.append("Você comenta a pista de outra pessoa, sem citar nomes.")
        } else {
            lines.append("Você comenta a pista que \(target) acabou de dar.")
        }
        lines.append("Pista: \"\(clue)\"")
        lines.append("Avaliação da pista: \(verdict)")
        lines.append("Escreva uma fala curta e informal, com no máximo 12 palavras. Não tente adivinhar nem citar onde vocês estão. Responda só com a fala.")
        let prompt = lines.joined(separator: "\n")

        let raw = await freeText(instructions: reactionInstructions, prompt: prompt, temperature: 0.9, maxTokens: 40)
        return AITextRules.clean(raw)
    }

    static func answerQuestion(persona: String, isSpy: Bool, location: String?, question: String, heard: [String]) async -> String? {
        guard isModelReady else { return nil }
        // O espião nunca recebe o local, mesmo que o chamador o informe por engano.
        let knownPlace: String? = isSpy ? nil : location
        var lines: [String] = ["Seu jeito de falar: \(persona)."]
        let instructions: String
        if let place = knownPlace {
            instructions = """
            Você joga 'Quem é o Impostor?' e CONHECE o local secreto: \(place).
            Responda à pergunta de forma verdadeira, mas sutil. Até 20 palavras, em português do Brasil, informal.
            NUNCA diga o nome do local (\(place)) nem palavras que o entreguem de graça.
            Não diga que você é agente. Responda só com a resposta.
            """
            lines.append("Você sabe onde estão, mas não pode entregar o local.")
        } else {
            instructions = """
            Você joga 'Quem é o Impostor?' e NÃO conhece o local secreto.
            Blefe com vagueza: responda de forma genérica, sem contradizer as pistas já ditas. Até 20 palavras, em português do Brasil, informal.
            Não diga que é o impostor nem que não sabe o local. Responda só com a resposta.
            """
            if !heard.isEmpty {
                lines.append("Pistas já ditas na mesa: \(heard.suffix(8).joined(separator: " | ")).")
            }
        }
        lines.append("Pergunta: \"\(question)\"")
        let prompt = lines.joined(separator: "\n")
        // Nome do local é proibido na resposta em qualquer caso, inclusive para o espião.
        let forbidden: [String] = location.map { [$0] } ?? []

        let raw = await freeText(instructions: instructions, prompt: prompt, temperature: 0.8, maxTokens: 60)
        guard let line = AITextRules.clean(raw) else { return nil }
        guard !AITextRules.mentions(line, any: forbidden) else { return nil }
        return line
    }

    // MARK: - Modo clássico

    static func interpretAnswer(question: String, reply: String) async -> AIAnswer? {
        guard isModelReady else { return nil }
        let answerText = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !answerText.isEmpty else { return nil }
        let prompt = [
            "Pergunta feita ao jogador: \"\(question)\"",
            "Resposta livre do jogador: \"\(answerText)\"",
            "Classifique a resposta numa opção: yes = sim; probablyYes = provavelmente sim; unknown = não sabe, não responde ou não se aplica; probablyNo = provavelmente não; no = não.",
        ].joined(separator: "\n")
        let instructions = classifyInstructions

        let raw: String? = await raced(timeout: timeout, fallback: nil) { () async -> String? in
            let session = LanguageModelSession(instructions: instructions)
            let response = try? await session.respond(
                to: prompt,
                generating: AIAnswerChoice.self,
                options: GenerationOptions(temperature: 0.1, maximumResponseTokens: 16)
            )
            return response?.content.answer
        }
        guard let value = raw else { return nil }
        return AIAnswer(rawValue: value)
    }

    static func rephrase(_ text: String, style: String, forbidden: [String]) async -> String? {
        guard isModelReady else { return nil }
        let original = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !original.isEmpty else { return nil }
        let banned = forbidden.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        var lines: [String] = [
            "Estilo: \(style).",
            "Dica original: \"\(original)\"",
        ]
        if !banned.isEmpty {
            lines.append("Não use estas palavras: \(banned.joined(separator: ", ")).")
        }
        lines.append("Responda só com a dica reescrita.")
        let prompt = lines.joined(separator: "\n")

        let raw = await freeText(instructions: rephraseInstructions, prompt: prompt, temperature: 0.7, maxTokens: 80)
        guard let rewritten = AITextRules.clean(raw) else { return nil }
        guard !AITextRules.mentions(rewritten, any: banned) else { return nil }
        return rewritten
    }

    // MARK: - Spy mode: falas sobre o que o humano digitou

    /// Reação curta ao texto real do humano. Não recebe o local; a saída é filtrada pelos termos proibidos.
    static func userReaction(persona: String, speaker: String, userText: String, verdict: String, memory: [String], forbidden: [String]) async -> String? {
        guard isModelReady else { return nil }
        var lines: [String] = [
            "Você é \(speaker), com jeito \(persona), numa mesa de jogo.",
            "A pessoa acabou de dizer: \"\(userText)\"",
            "Avaliação da fala dela: \(verdict).",
        ]
        if !memory.isEmpty {
            lines.append("Ela já tinha dito antes: \(memory.joined(separator: " | ")). Se combinar, retome isso (ex.: 'Você falou de X antes').")
        }
        lines.append("Reaja ao que ela disse de verdade, com até 12 palavras, informal. Não tente adivinhar nem citar onde vocês estão. Responda só com a fala.")
        let raw = await freeText(instructions: reactionInstructions, prompt: lines.joined(separator: "\n"), temperature: 0.9, maxTokens: 40)
        guard let line = AITextRules.clean(raw), !AITextRules.mentions(line, any: forbidden) else { return nil }
        return line
    }

    /// Defesa de uma frase para um bot acusado. `tone` diz se é blefe vago ou defesa honesta.
    static func defense(persona: String, speaker: String, accused: String, tone: String, forbidden: [String]) async -> String? {
        guard isModelReady else { return nil }
        let prompt = [
            "Você é \(speaker), com jeito \(persona), numa mesa de jogo.",
            "Estão desconfiando de \(accused), e você responde com tom: \(tone).",
            "Escreva uma defesa de uma frase, com até 14 palavras. Não cite onde vocês estão. Responda só com a frase.",
        ].joined(separator: "\n")
        let raw = await freeText(instructions: defenseInstructions, prompt: prompt, temperature: 0.9, maxTokens: 50)
        guard let line = AITextRules.clean(raw), !AITextRules.mentions(line, any: forbidden) else { return nil }
        return line
    }

    /// Pergunta curta de um bot sobre o que o humano disse. Tem de terminar com "?".
    static func botQuestion(persona: String, speaker: String, userText: String, memory: [String], forbidden: [String]) async -> String? {
        guard isModelReady else { return nil }
        var lines: [String] = [
            "Você é \(speaker), com jeito \(persona), numa mesa de jogo.",
            "A pessoa acabou de dizer: \"\(userText)\"",
        ]
        if !memory.isEmpty {
            lines.append("Ela já tinha dito antes: \(memory.joined(separator: " | ")).")
        }
        lines.append("Faça UMA pergunta curta e curiosa para ela, com até 12 palavras, terminando com '?'. Responda só com a pergunta.")
        let raw = await freeText(instructions: questionInstructions, prompt: lines.joined(separator: "\n"), temperature: 0.9, maxTokens: 40)
        guard let line = AITextRules.clean(raw), line.hasSuffix("?"), !AITextRules.mentions(line, any: forbidden) else { return nil }
        return line
    }

    private static let defenseInstructions = """
    Você escreve defesas curtas num jogo de festa de dedução, em português do Brasil.
    Tom informal e natural, sem emojis, sem aspas e sem explicações.
    Nunca revele nem adivinhe o lugar secreto.
    """

    private static let questionInstructions = """
    Você faz perguntas curtas e curiosas num jogo de festa de dedução, em português do Brasil.
    Tom informal e natural, sem emojis e sem explicações. A pergunta termina com ponto de interrogação.
    Nunca revele nem adivinhe o lugar secreto.
    """

    // MARK: - Instruções (pt-BR)

    private static let clueInstructions = """
    Você escolhe a pista de um bot num jogo de festa, em português do Brasil.
    Só pode escolher uma das opções numeradas que receber; nunca escreva pista nova.
    Escolha com critério, de acordo com o papel descrito, e responda apenas com o número.
    """

    private static let reactionInstructions = """
    Você escreve falas curtas de bate-papo num jogo de festa, em português do Brasil.
    Tom informal e natural, sem emojis, sem aspas e sem explicações.
    Nunca revele nem adivinhe o lugar secreto.
    """

    private static let classifyInstructions = """
    Você classifica respostas de um jogo de adivinhação, em português do Brasil.
    Responda apenas com uma das opções pedidas. Se a resposta for vaga ou não tratar da pergunta, use unknown.
    """

    private static let rephraseInstructions = """
    Você reescreve dicas de um jogo de adivinhação, em português do Brasil.
    Mantenha exatamente os mesmos fatos da dica original e não acrescente nenhum fato novo.
    Deixe o texto mais vivo e natural. Escreva uma frase só, com menos de 150 caracteres.
    Responda só com o texto reescrito.
    """

    // MARK: - Chamadas com limite de tempo

    /// Texto livre (respond(to:)) com sessão nova. Devolve nil em erro ou tempo esgotado.
    private static func freeText(instructions: String, prompt: String, temperature: Double, maxTokens: Int) async -> String? {
        let text: String? = await raced(timeout: timeout, fallback: nil) { () async -> String? in
            let session = LanguageModelSession(instructions: instructions)
            let response = try? await session.respond(
                to: prompt,
                options: GenerationOptions(temperature: temperature, maximumResponseTokens: maxTokens)
            )
            return response?.content
        }
        return text
    }

    /// Corre `work` contra um relógio. Quem termina primeiro vence; o outro é cancelado ou ignorado.
    /// Não espera a tarefa perdedora terminar, então o limite de tempo vale mesmo se o modelo travar.
    private static func raced<T: Sendable>(timeout seconds: Double, fallback: T, _ work: @escaping @Sendable () async -> T) async -> T {
        await withCheckedContinuation { (continuation: CheckedContinuation<T, Never>) in
            let gate = RaceGate(continuation)
            let worker = Task {
                let value = await work()
                gate.finish(value)
            }
            Task {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                worker.cancel()
                gate.finish(fallback)
            }
        }
    }
}

/// Entrega o resultado a uma continuation uma única vez, mesmo com duas tarefas (modelo e relógio) chegando.
private final class RaceGate<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<T, Never>?

    init(_ continuation: CheckedContinuation<T, Never>) {
        self.continuation = continuation
    }

    func finish(_ value: T) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(returning: value)
    }
}
#endif
