import Foundation

/// Tom das falas do narrador dos sub-jogos. O rótulo é o que aparece nos ajustes.
enum NarratorTone: String, CaseIterable {
    case calm, playful, serious

    var label: String {
        switch self {
        case .calm: return "Calmo"
        case .playful: return "Zoeiro"
        case .serious: return "Sério"
        }
    }
}

/// Preferências de IA dos sub-jogos, guardadas em UserDefaults.
enum SubGameAIPrefs {
    /// Onde as preferências são guardadas. O app usa o padrão; os testes trocam por uma suite isolada.
    static var defaults: UserDefaults = .standard

    static let toneKey = "subgame.ai.tone"
    static let enabledKey = "subgame.ai.enabled"

    /// Tom do narrador. Padrão `.calm`; um valor salvo inválido também volta ao padrão.
    static var tone: NarratorTone {
        get {
            guard let raw = defaults.string(forKey: toneKey), let value = NarratorTone(rawValue: raw) else {
                return .calm
            }
            return value
        }
        set {
            defaults.set(newValue.rawValue, forKey: toneKey)
        }
    }

    /// IA ligada por padrão. Com `false`, os sub-jogos usam só os textos de reserva, sem chamar o modelo.
    static var aiEnabled: Bool {
        get {
            guard defaults.object(forKey: enabledKey) != nil else {
                return true
            }
            return defaults.bool(forKey: enabledKey)
        }
        set {
            defaults.set(newValue, forKey: enabledKey)
        }
    }
}
