import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Ponte única entre os sub-jogos e o modelo on-device (Apple Foundation Models).
/// Cada chamada abre sessão nova, tem limite de `timeout` segundos e devolve nil em erro, indisponibilidade
/// ou tempo esgotado. Quem chama sempre tem um fallback. O motor decide os fatos; a IA só dá a voz.
enum SubGameAIClient {
    static let timeout: Double = 4

    /// Verdadeiro se o modelo pode responder agora e o usuário não desligou a IA nos ajustes.
    static var isAvailable: Bool {
        guard SubGameAIPrefs.aiEnabled else {
            return false
        }
        return isModelReady
    }

    private static var isModelReady: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                return true
            }
        }
        #endif
        return false
    }

    /// Texto bruto do modelo, ou nil se indisponível, com erro ou depois de `timeout`.
    static func generate(instructions: String, prompt: String, temperature: Double, maxTokens: Int) async -> String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard isModelReady else {
                return nil
            }
            return await race(timeout: timeout) { () async -> String? in
                let session = LanguageModelSession(instructions: instructions)
                let response = try? await session.respond(
                    to: prompt,
                    options: GenerationOptions(temperature: temperature, maximumResponseTokens: maxTokens)
                )
                return response?.content
            }
        }
        #endif
        return nil
    }

    /// Texto da IA só se for uma frase limpa e não trouxer número nem nome próprio fora de `sources`.
    /// Caso contrário devolve nil, e quem chama usa o próprio fallback.
    static func validated(_ raw: String?, sources: [String]) -> String? {
        guard let text = AITextRules.clean(raw) else {
            return nil
        }
        guard isOneSentence(text), !introducesNewFact(text, sources: sources) else {
            return nil
        }
        return text
    }

    /// Nome do jogo para o prompt. Nunca inclui a resposta da rodada, só o tipo de jogo.
    static func gameName(_ kind: SubGameKind) -> String {
        switch kind {
        case .flags: return "Qual bandeira?"
        case .hangman: return "Forca"
        case .movies: return "Qual o filme?"
        case .brands: return "Qual é a marca?"
        }
    }

    /// Instrução de estilo para o tom escolhido.
    static func toneInstruction(_ tone: NarratorTone) -> String {
        switch tone {
        case .calm: return "Tom calmo, acolhedor e tranquilo."
        case .playful: return "Tom zoeiro e bem-humorado, com graça leve, sem ofender ninguém."
        case .serious: return "Tom sério e sóbrio, direto, sem piadas."
        }
    }

    /// Verdadeiro se `text` tem no máximo uma marca de fim de frase.
    static func isOneSentence(_ text: String) -> Bool {
        text.filter({ $0 == "." || $0 == "!" || $0 == "?" }).count <= 1
    }

    /// Verdadeiro se `text` traz um número ou um nome próprio (palavra com maiúscula fora do início)
    /// que não aparece em `sources`. Barra fato inventado: a IA só pode repetir o que o banco já tem.
    static func introducesNewFact(_ text: String, sources: [String]) -> Bool {
        var known = Set<String>()
        for source in sources {
            for token in tokens(in: source) {
                known.insert(AITextRules.fold(token))
            }
        }
        for (index, token) in tokens(in: text).enumerated() {
            let hasDigit = token.contains(where: { $0.isNumber })
            let isName = index > 0 && token.first?.isUppercase == true
            guard hasDigit || isName else {
                continue
            }
            if !known.contains(AITextRules.fold(token)) {
                return true
            }
        }
        return false
    }

    private static func tokens(in text: String) -> [String] {
        text.split(whereSeparator: { !($0.isLetter || $0.isNumber) }).map { String($0) }
    }

    /// Corre `work` contra um relógio. Quem termina primeiro vence; a tarefa perdedora é cancelada ou ignorada.
    /// Não espera a perdedora terminar, então o limite de tempo vale mesmo se o modelo travar.
    private static func race(timeout seconds: Double, _ work: @escaping @Sendable () async -> String?) async -> String? {
        await withCheckedContinuation { (continuation: CheckedContinuation<String?, Never>) in
            let gate = SubGameAIGate(continuation)
            let worker = Task {
                let value = await work()
                gate.finish(value)
            }
            Task {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                worker.cancel()
                gate.finish(nil)
            }
        }
    }
}

/// Entrega o resultado a uma continuation uma única vez, mesmo com a tarefa do modelo e o relógio chegando.
private final class SubGameAIGate: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<String?, Never>?

    init(_ continuation: CheckedContinuation<String?, Never>) {
        self.continuation = continuation
    }

    func finish(_ value: String?) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(returning: value)
    }
}
