import Foundation
import StoreKit
import UIKit

/// Links públicos do app na App Store.
enum AppStoreLinks {
    static let page = URL(string: "https://apps.apple.com/app/id6810873964")!
    static let writeReview = URL(string: "https://apps.apple.com/app/id6810873964?action=write-review")!
}

/// Pede a avaliação nativa da App Store no momento de valor.
///
/// Regras: pelo menos 3 partidas concluídas com acerto no total, no máximo um pedido por versão
/// (chave `CFBundleShortVersionString`) e pelo menos 14 dias desde o último pedido.
/// Só o chamador decide o momento de valor. Os contadores ficam em UserDefaults, neste aparelho.
@MainActor
enum ReviewPrompter {
    enum Key {
        static let wins = "review.winsCount"
        static let lastRequest = "review.lastRequestDate"
        static let versionAsked = "review.versionAsked"
    }

    static let minimumWins = 3
    static let minimumInterval: TimeInterval = 14 * 24 * 60 * 60

    /// Soma uma partida concluída com acerto.
    static func incrementWin(defaults: UserDefaults = .standard) {
        defaults.set(defaults.integer(forKey: Key.wins) + 1, forKey: Key.wins)
    }

    /// Regra pura, sem leitura nem escrita. `versionAsked` é a versão do último pedido; `currentVersion` é a versão do app.
    static func shouldRequest(wins: Int, lastRequest: Date?, versionAsked: String?, currentVersion: String, now: Date) -> Bool {
        guard wins >= minimumWins else { return false }
        guard versionAsked != currentVersion else { return false }
        if let lastRequest = lastRequest {
            let elapsed = now.timeIntervalSince(lastRequest)
            guard elapsed >= minimumInterval else { return false }
        }
        return true
    }

    /// Pede a avaliação se a regra aprovar. Chamar só em momento de valor (ex.: partida concluída com acerto).
    /// Devolve true se o pedido foi feito.
    @discardableResult
    static func maybeRequest(now: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        let version = currentVersion()
        let wins = defaults.integer(forKey: Key.wins)
        let lastRequest = defaults.object(forKey: Key.lastRequest) as? Date
        let versionAsked = defaults.string(forKey: Key.versionAsked)

        guard shouldRequest(wins: wins, lastRequest: lastRequest, versionAsked: versionAsked, currentVersion: version, now: now) else {
            return false
        }

        defaults.set(now, forKey: Key.lastRequest)
        defaults.set(version, forKey: Key.versionAsked)
        requestSystemReview()
        return true
    }

    static func currentVersion(bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    private static func requestSystemReview() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else {
            return
        }
        SKStoreReviewController.requestReview(in: scene)
    }
}
