import Foundation

/// Títulos de detetive. O título sobe conforme o total de casos resolvidos em todos os modos.
enum DetectiveRank: Int, CaseIterable {
    case novato
    case investigador
    case inspetor
    case lenda

    var title: String {
        switch self {
        case .novato: return "Novato"
        case .investigador: return "Investigador"
        case .inspetor: return "Inspetor"
        case .lenda: return "Lenda"
        }
    }

    /// Casos resolvidos necessários para chegar ao título.
    var requiredSolved: Int {
        switch self {
        case .novato: return 0
        case .investigador: return 3
        case .inspetor: return 8
        case .lenda: return 15
        }
    }

    /// Próximo título, ou nil no último.
    var next: DetectiveRank? {
        DetectiveRank(rawValue: rawValue + 1)
    }

    static func forSolved(_ count: Int) -> DetectiveRank {
        allCases.last(where: { count >= $0.requiredSolved }) ?? .novato
    }
}

/// Progresso guardado no aparelho. Cada modo tem sua fila de casos, liberados em ordem.
struct CaseProgress: Codable, Equatable {
    /// Melhor resultado (1 a 3 estrelas) de cada caso resolvido. Chave: "modo/número".
    var stars: [String: Int] = [:]
    /// Maior número de caso liberado em cada modo.
    var unlocked: [String: Int] = [:]
}

/// Lê e grava o progresso. A tela guarda o JSON em @AppStorage com a chave `storageKey`.
enum CaseProgressStore {
    static let storageKey = "detective.progress.v1"

    static func load(_ json: String) -> CaseProgress {
        guard let data = json.data(using: .utf8),
              let progress = try? JSONDecoder().decode(CaseProgress.self, from: data) else {
            return CaseProgress()
        }
        return progress
    }

    static func save(_ progress: CaseProgress) -> String {
        guard let data = try? JSONEncoder().encode(progress) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    static func caseKey(mode: String, caseNumber: Int) -> String {
        "\(mode)/\(caseNumber)"
    }

    /// Registra um caso resolvido: guarda o melhor de estrelas e libera o caso seguinte (até o último).
    static func recordWin(in json: String, mode: String, caseNumber: Int, stars: Int, totalCases: Int) -> String {
        var progress = load(json)
        let key = caseKey(mode: mode, caseNumber: caseNumber)
        progress.stars[key] = max(progress.stars[key] ?? 0, stars)
        let current = progress.unlocked[mode] ?? 1
        let next = min(max(current, caseNumber + 1), max(totalCases, 1))
        progress.unlocked[mode] = next
        return save(progress)
    }

    /// Número do maior caso liberado no modo. Sempre pelo menos 1.
    static func unlockedCount(in json: String, mode: String) -> Int {
        max(1, load(json).unlocked[mode] ?? 1)
    }

    static func stars(in json: String, mode: String, caseNumber: Int) -> Int {
        load(json).stars[caseKey(mode: mode, caseNumber: caseNumber)] ?? 0
    }

    static func solvedCount(in json: String, mode: String) -> Int {
        load(json).stars.keys.filter { $0.hasPrefix(mode + "/") }.count
    }

    /// Casos resolvidos em todos os modos.
    static func solvedCount(in json: String) -> Int {
        load(json).stars.count
    }

    static func rank(in json: String) -> DetectiveRank {
        DetectiveRank.forSolved(solvedCount(in: json))
    }
}
