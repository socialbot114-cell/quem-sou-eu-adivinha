import SwiftUI
import UIKit

/// Tela acesa durante a partida do Impostor (7.16).
/// A regra fica numa função pura (testável); o aparelho só recebe o resultado dela.
@MainActor
enum SpyKeepAwake {
    /// Telas da partida abertas agora. Com o "Passa o celular" por cima, são duas (a de trás e a de cima).
    private(set) static var openScreens = 0

    /// A tela fica acesa só com alguma tela da partida aberta e o app ativo.
    static func idleTimerDisabled(openScreens: Int, phase: ScenePhase) -> Bool {
        openScreens > 0 && phase == .active
    }

    static func screenOpened() {
        openScreens += 1
    }

    static func screenClosed() {
        openScreens = max(0, openScreens - 1)
    }

    static func apply(phase: ScenePhase) {
        UIApplication.shared.isIdleTimerDisabled = idleTimerDisabled(openScreens: openScreens, phase: phase)
    }
}

/// Cada tela conta uma vez: abrir de novo não soma, e sair sempre desconta.
/// Segundo plano ou saída desligam a tela acesa.
@MainActor
private struct SpyKeepAwakeModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @State private var counted = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                if !counted {
                    counted = true
                    SpyKeepAwake.screenOpened()
                }
                SpyKeepAwake.apply(phase: scenePhase)
            }
            .onChange(of: scenePhase) { _, newPhase in
                SpyKeepAwake.apply(phase: newPhase)
            }
            .onDisappear {
                if counted {
                    counted = false
                    SpyKeepAwake.screenClosed()
                }
                SpyKeepAwake.apply(phase: scenePhase)
            }
    }
}

extension View {
    /// Mantém a tela acesa enquanto esta tela da partida do Impostor estiver aberta (7.16).
    func spyKeepsScreenAwake() -> some View {
        modifier(SpyKeepAwakeModifier())
    }
}
