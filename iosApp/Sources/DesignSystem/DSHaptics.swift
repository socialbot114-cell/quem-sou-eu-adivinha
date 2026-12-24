import UIKit

/// Háptico do jogo. Cada chamada respeita `settings.haptics` (UserDefaults, padrão ligado).
enum DSHaptics {
    static let key = "settings.haptics"

    static var isEnabled: Bool {
        get { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    /// Acerto ou conclusão de etapa.
    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Erro ou ação recusada.
    static func error() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    /// Pista ou toque de confirmação leve.
    static func hint() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// Vitória da partida: um impacto forte, mais marcante que `success`.
    static func win() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
}
