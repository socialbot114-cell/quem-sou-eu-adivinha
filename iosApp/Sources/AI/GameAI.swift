import Combine
import Foundation

/// Resposta de um jogador a uma pergunta de sim ou não, já normalizada.
enum AIAnswer: String {
    case yes, probablyYes, unknown, probablyNo, no
}

/// Camada de IA no aparelho (Apple Foundation Models, iOS 26+, Apple Intelligence).
///
/// A IA fica em volta do motor: o motor decide fatos e dedução; a IA só escolhe entre
/// opções já validadas, interpreta respostas livres, dá voz aos bots e reescreve pistas
/// sem inventar fatos. Sem IA disponível, todos os métodos devolvem nil (ou false) e o
/// jogo segue com o comportamento de sempre.
@MainActor
final class GameAI: ObservableObject {
    static let shared = GameAI()

    /// Verdadeiro só com iOS 26+, framework presente e modelo pronto (`availability == .available`).
    var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return GameAIEngine.isModelReady
        }
        #endif
        return false
    }

    /// Spy mode: escolhe qual pista candidata o bot fala.
    /// Devolve o índice em `candidates`, ou nil para o motor decidir sozinho.
    func pickClue(persona: String, isSpy: Bool, location: String?, heard: [String], candidates: [String]) async -> Int? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.pickClue(persona: persona, isSpy: isSpy, location: location, heard: heard, candidates: candidates)
        }
        #endif
        return nil
    }

    /// Spy mode: reação falada curta (até ~12 palavras, pt-BR), ou nil.
    /// Não recebe o local: o prompt proíbe citar ou adivinhar onde os jogadores estão.
    func reaction(persona: String, speaker: String, target: String, clue: String, verdict: String) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.reaction(persona: persona, speaker: speaker, target: target, clue: clue, verdict: verdict)
        }
        #endif
        return nil
    }

    /// Spy mode: o bot responde à pergunta do humano (até ~20 palavras, pt-BR), ou nil.
    /// Agente (`!isSpy` com `location`): responde com verdade e sutileza, sem nunca dizer o nome do local.
    /// Espião (`isSpy` ou `location == nil`): blefa de forma vaga com as pistas que ouviu.
    func answerQuestion(persona: String, isSpy: Bool, location: String?, question: String, heard: [String]) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.answerQuestion(persona: persona, isSpy: isSpy, location: location, question: question, heard: heard)
        }
        #endif
        return nil
    }

    /// Modo clássico: converte a resposta livre do jogador em uma das cinco opções de AIAnswer.
    /// Devolve nil se a resposta for incerta ou se a chamada falhar.
    func interpretAnswer(question: String, reply: String) async -> AIAnswer? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.interpretAnswer(question: question, reply: reply)
        }
        #endif
        return nil
    }

    /// Reescreve uma dica mantendo os mesmos fatos, mais viva, em pt-BR.
    /// Rejeita (nil) se o resultado contiver alguma palavra de `forbidden`.
    func rephrase(_ text: String, style: String, forbidden: [String]) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.rephrase(text, style: style, forbidden: forbidden)
        }
        #endif
        return nil
    }

    /// Spy mode: reação curta ao que o humano digitou de verdade (pista ou defesa), em pt-BR, até ~12 palavras.
    /// `memory` são as falas anteriores dele (para retomar assuntos). Nunca recebe o local; `forbidden` é filtrado na saída.
    func userReaction(persona: String, speaker: String, userText: String, verdict: String, memory: [String], forbidden: [String]) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.userReaction(persona: persona, speaker: speaker, userText: userText, verdict: verdict, memory: memory, forbidden: forbidden)
        }
        #endif
        return nil
    }

    /// Spy mode: defesa de uma frase para um bot acusado. `tone` diz se é blefe vago ou defesa honesta.
    func defense(persona: String, speaker: String, accused: String, tone: String, forbidden: [String]) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.defense(persona: persona, speaker: speaker, accused: accused, tone: tone, forbidden: forbidden)
        }
        #endif
        return nil
    }

    /// Spy mode: pergunta curta de um bot ao humano sobre o que ele acabou de dizer; termina com "?".
    func botQuestion(persona: String, speaker: String, userText: String, memory: [String], forbidden: [String]) async -> String? {
        guard isAvailable else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return await GameAIEngine.botQuestion(persona: persona, speaker: speaker, userText: userText, memory: memory, forbidden: forbidden)
        }
        #endif
        return nil
    }
}

/// Regras de texto usadas para validar tudo o que volta do modelo.
enum AITextRules {
    /// Limite exclusivo: texto com 160 caracteres ou mais é descartado.
    static let maxLength = 160

    /// Forma de comparação: sem maiúsculas, sem acentos e com espaços simples.
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    /// Texto final ou nil: sem quebras de linha, sem aspas nas pontas, não vazio e curto.
    static func clean(_ raw: String?) -> String? {
        guard let value = raw else { return nil }
        let oneLine = value
            .split(whereSeparator: { $0.isNewline })
            .joined(separator: " ")
        let edges = CharacterSet(charactersIn: "\"'“”‘’«»").union(.whitespacesAndNewlines)
        let text = oneLine.trimmingCharacters(in: edges)
        guard !text.isEmpty, text.count < maxLength else { return nil }
        return text
    }

    /// Verdadeiro se `text` contém algum dos termos (comparação sem caixa e sem acento).
    /// Termos vazios são ignorados, porque toda string contém a string vazia.
    static func mentions(_ text: String, any terms: [String]) -> Bool {
        let haystack = fold(text)
        return terms.contains { term in
            let needle = fold(term)
            return !needle.isEmpty && haystack.contains(needle)
        }
    }
}
