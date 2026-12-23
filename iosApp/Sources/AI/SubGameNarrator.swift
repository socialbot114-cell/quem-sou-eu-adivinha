import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Narrador curto dos sub-jogos: uma frase de reação por (jogo, evento), escrita pelo modelo on-device.
/// O prompt recebe só o jogo e o momento, nunca a resposta da rodada. Assim a frase não entrega nada
/// e é válida para qualquer rodada, o que permite o cache por (jogo, evento).
/// Sem iOS 26 ou sem Apple Intelligence, após 4 s ou com saída inválida, devolve `fallback`.
enum SubGameNarrator {
    enum Event: String {
        case start, correct, wrong, win, lose
    }

    private static let timeout: Double = 4
    private static let cache = NarratorCache()

    /// Frase do narrador para o evento, ou `fallback` se a IA não responder a tempo.
    static func line(kind: SubGameKind, event: Event, fallback: String) async -> String {
        let key = "\(kind.rawValue).\(event.rawValue)"
        if let cached = cache.value(for: key) {
            return cached
        }
        guard let generated = await generate(kind: kind, event: event) else {
            return fallback
        }
        cache.store(generated, for: key)
        return generated
    }

    private static func generate(kind: SubGameKind, event: Event) async -> String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard NarratorModel.isReady else { return nil }
            return await race(timeout: timeout) { () async -> String? in
                await NarratorModel.line(kind: kind, event: event)
            }
        }
        #endif
        return nil
    }

    /// Corre `work` contra um relógio. Quem termina primeiro vence; a tarefa perdedora é cancelada e ignorada.
    /// Não espera a perdedora terminar, então o limite de tempo vale mesmo se o modelo travar.
    private static func race(timeout seconds: Double, _ work: @escaping @Sendable () async -> String?) async -> String? {
        await withCheckedContinuation { (continuation: CheckedContinuation<String?, Never>) in
            let gate = NarratorGate(continuation)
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

/// Cache de falas geradas. Protegido por lock, para ser lido de qualquer contexto.
private final class NarratorCache: @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [String: String] = [:]

    func value(for key: String) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return lines[key]
    }

    func store(_ value: String, for key: String) {
        lock.lock()
        defer { lock.unlock() }
        lines[key] = value
    }
}

/// Entrega o resultado a uma continuation uma única vez, mesmo com a tarefa do modelo e o relógio chegando.
private final class NarratorGate: @unchecked Sendable {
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

#if canImport(FoundationModels)
/// Chamada ao modelo on-device. Só `SubGameNarrator` usa, dentro de `if #available(iOS 26.0, *)`.
@available(iOS 26.0, *)
private enum NarratorModel {
    private static let instructions = """
    Você escreve uma frase curta de narrador para um jogo de adivinhação offline, em português do Brasil.
    Tom leve e informal, sem emojis, sem aspas e sem explicações.
    Você não conhece a resposta da rodada: não cite nomes de países, marcas, filmes, palavras nem letras.
    """

    static var isReady: Bool {
        if case .available = SystemLanguageModel.default.availability {
            return true
        }
        return false
    }

    /// Uma frase de até 12 palavras, ou nil se a saída vier vazia, longa demais ou com quebra de linha.
    static func line(kind: SubGameKind, event: SubGameNarrator.Event) async -> String? {
        let session = LanguageModelSession(instructions: instructions)
        let response = try? await session.respond(
            to: prompt(kind: kind, event: event),
            options: GenerationOptions(temperature: 0.8, maximumResponseTokens: 32)
        )
        guard let text = AITextRules.clean(response?.content) else { return nil }
        guard text.split(separator: " ").count <= 12 else { return nil }
        return text
    }

    private static func prompt(kind: SubGameKind, event: SubGameNarrator.Event) -> String {
        let game: String
        switch kind {
        case .flags: game = "Qual bandeira?"
        case .hangman: game = "Forca"
        case .movies: game = "Qual o filme?"
        case .brands: game = "Qual é a marca?"
        }
        let moment: String
        switch event {
        case .start: moment = "início de uma partida"
        case .correct: moment = "acerto em uma rodada"
        case .wrong: moment = "erro em uma rodada"
        case .win: moment = "vitória na partida"
        case .lose: moment = "derrota na partida"
        }
        return "Jogo: \(game). Momento: \(moment). Escreva uma frase de até 10 palavras. Responda só com a frase."
    }
}
#endif
