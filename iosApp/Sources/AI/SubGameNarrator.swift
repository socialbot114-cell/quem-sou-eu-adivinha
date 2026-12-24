import Foundation

/// Narrador curto dos sub-jogos: uma frase de reação por (jogo, evento, tom), escrita pelo modelo on-device.
/// O prompt recebe só o jogo, o momento e o tom, nunca a resposta da rodada. Assim a frase não entrega nada
/// e vale para qualquer rodada, o que permite o cache por (jogo, evento, tom).
/// IA desligada, sem iOS 26 ou sem Apple Intelligence, após 4 s ou com saída inválida, devolve `fallback`.
enum SubGameNarrator {
    enum Event: String, CaseIterable {
        case start, correct, wrong, win, lose
    }

    private static let cache = NarratorCache()

    /// Frase do narrador para o evento no tom atual, ou `fallback` se a IA estiver desligada ou não responder a tempo.
    static func line(kind: SubGameKind, event: Event, fallback: String) async -> String {
        guard SubGameAIPrefs.aiEnabled else {
            return fallback
        }
        let tone = SubGameAIPrefs.tone
        let key = cacheKey(kind: kind, event: event, tone: tone)
        if let cached = cache.value(for: key) {
            return cached
        }
        guard let generated = await generate(kind: kind, event: event, tone: tone) else {
            return fallback
        }
        cache.store(generated, for: key)
        return generated
    }

    /// Pré-gera e guarda no cache as frases dos eventos dados, no tom atual. Eventos já guardados são pulados.
    /// Com a IA desligada não faz nada. Não lança erro: uma falha só deixa o evento sem cache.
    static func prefetch(kind: SubGameKind, events: [Event]) async {
        guard SubGameAIPrefs.aiEnabled else {
            return
        }
        let tone = SubGameAIPrefs.tone
        await withTaskGroup(of: Void.self) { group in
            for event in events {
                let key = SubGameNarrator.cacheKey(kind: kind, event: event, tone: tone)
                if SubGameNarrator.cache.value(for: key) != nil {
                    continue
                }
                group.addTask {
                    guard let generated = await SubGameNarrator.generate(kind: kind, event: event, tone: tone) else {
                        return
                    }
                    SubGameNarrator.cache.store(generated, for: key)
                }
            }
        }
    }

    private static func cacheKey(kind: SubGameKind, event: Event, tone: NarratorTone) -> String {
        "\(kind.rawValue).\(event.rawValue).\(tone.rawValue)"
    }

    /// Uma frase de até 12 palavras no tom pedido, ou nil se a saída vier vazia, longa demais ou com quebra de linha.
    private static func generate(kind: SubGameKind, event: Event, tone: NarratorTone) async -> String? {
        let instructions = """
        Você escreve uma frase curta de narrador para um jogo de adivinhação offline, em português do Brasil.
        \(SubGameAIClient.toneInstruction(tone))
        Sem emojis, sem aspas e sem explicações.
        Você não conhece a resposta da rodada: não cite nomes de países, marcas, filmes, palavras nem letras.
        """
        let prompt = "Jogo: \(SubGameAIClient.gameName(kind)). Momento: \(moment(event)). Escreva uma frase de até 10 palavras. Responda só com a frase."
        let raw = await SubGameAIClient.generate(instructions: instructions, prompt: prompt, temperature: 0.8, maxTokens: 32)
        guard let text = AITextRules.clean(raw) else {
            return nil
        }
        guard text.split(separator: " ").count <= 12 else {
            return nil
        }
        return text
    }

    private static func moment(_ event: Event) -> String {
        switch event {
        case .start: return "início de uma partida"
        case .correct: return "acerto em uma rodada"
        case .wrong: return "erro em uma rodada"
        case .win: return "vitória na partida"
        case .lose: return "derrota na partida"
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
