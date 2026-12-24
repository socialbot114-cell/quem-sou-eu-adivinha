import SwiftUI
import UIKit

/// Alto contraste do app. A preferência fica em `settings.highContrast`. Enquanto ela nunca foi definida,
/// vale a opção "Escurecer cores" do sistema (Ajustes > Acessibilidade > Tela).
enum DSContrastPrefs {
    static let key = "settings.highContrast"

    /// O que o sistema pede agora. Serve de padrão quando a preferência ainda não foi escolhida.
    static var systemPrefersHighContrast: Bool {
        UIAccessibility.isDarkerSystemColorsEnabled
    }

    /// Preferência explícita, se houver. Sem ela, segue o sistema.
    static func isEnabled(
        _ defaults: UserDefaults = .standard,
        systemPrefers: Bool = DSContrastPrefs.systemPrefersHighContrast
    ) -> Bool {
        (defaults.object(forKey: key) as? Bool) ?? systemPrefers
    }
}

private struct DSHighContrastKey: EnvironmentKey {
    /// Lido de novo a cada consulta, para que telas criadas depois peguem a preferência atual.
    static var defaultValue: Bool { DSContrastPrefs.isEnabled() }
}

extension EnvironmentValues {
    /// Alto contraste ligado. Lido por dsCard, DSChip, DSMicroLabel, botões e DSAccessibleMark.
    var dsHighContrast: Bool {
        get { self[DSHighContrastKey.self] }
        set { self[DSHighContrastKey.self] = newValue }
    }
}

private struct DSContrastRootModifier: ViewModifier {
    @AppStorage(DSContrastPrefs.key) private var stored = DSContrastPrefs.systemPrefersHighContrast

    func body(content: Content) -> some View {
        content.environment(\.dsHighContrast, stored)
    }
}

extension View {
    /// Aplica a preferência de alto contraste a toda a árvore e acompanha mudanças em tempo real.
    /// Use uma vez, na raiz do app.
    func dsHighContrastRoot() -> some View {
        modifier(DSContrastRootModifier())
    }
}
