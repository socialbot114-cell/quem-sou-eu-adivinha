import StoreKit
import SwiftUI

/// Apoio opcional ao jogo: um café em compra única (consumível) pela App Store.
/// Não libera nada no jogo. O cartão só aparece depois que a App Store devolve o produto,
/// então uma versão sem o produto configurado na App Store Connect não mostra o botão.
@MainActor
final class SupportStore: ObservableObject {
    static let productID = "br.com.quemsoueu.adivinha.apoio.cafe2"

    enum State: Equatable {
        case idle, purchasing, thanked, failed
    }

    @Published private(set) var product: Product?
    @Published private(set) var state: State = .idle

    func load() async {
        guard product == nil else { return }
        product = try? await Product.products(for: [Self.productID]).first
    }

    func buy() async {
        guard let product, state != .purchasing else { return }
        state = .purchasing
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    state = .thanked
                } else {
                    state = .failed
                }
            case .userCancelled, .pending:
                state = .idle
            @unknown default:
                state = .idle
            }
        } catch {
            state = .failed
        }
    }
}

struct SupportCard: View {
    @StateObject private var store = SupportStore()

    var body: some View {
        Group {
            if let product = store.product {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Apoiar o jogo", systemImage: "cup.and.saucer.fill").font(.headline)
                    Text("Um café para ajudar a manter o jogo no ar. É opcional e não libera nada no jogo.")
                        .foregroundStyle(.secondary)
                    switch store.state {
                    case .thanked:
                        Text("Obrigado pelo apoio!").font(.subheadline.weight(.bold))
                    case .failed:
                        Text("Não foi possível concluir a compra. Tente de novo mais tarde.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    case .idle, .purchasing:
                        Button {
                            Task { await store.buy() }
                        } label: {
                            Text("Pagar um café · \(product.displayPrice)")
                                .font(.subheadline.weight(.bold))
                        }
                        .disabled(store.state == .purchasing)
                    }
                }
                .dsCard(dark: false)
                .environment(\.colorScheme, .light)
            }
        }
        .task { await store.load() }
    }
}
