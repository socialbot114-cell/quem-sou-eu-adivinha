import SwiftUI

/// Introdução de três telas, só na primeira abertura (`onboarding.done.v1`).
/// "Pular" e o CTA da última tela chamam `finish`. Um CTA lime por tela.
struct OnboardingFlowView: View {
    let finish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0

    private static let pageCount = 3
    private var isLast: Bool { page == Self.pageCount - 1 }

    var body: some View {
        ZStack {
            DS.Color.bgImmersive.ignoresSafeArea()

            VStack(spacing: DS.Space.l) {
                HStack {
                    Spacer()
                    if !isLast {
                        Button("Pular", action: finish)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(DS.Color.textSecondaryDark)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                            .accessibilityIdentifier("onboarding-skip")
                    }
                }
                .frame(minHeight: 44)

                ScrollView {
                    pageContent(for: page)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, DS.Space.s)
                        .id(page)
                        .transition(.opacity)
                }
                .scrollBounceBehavior(.basedOnSize)

                footer
            }
            .padding(DS.Space.xl)
            .frame(maxWidth: 620)
        }
        .interactiveDismissDisabled()
    }

    private var footer: some View {
        VStack(spacing: DS.Space.l) {
            HStack(spacing: DS.Space.s) {
                ForEach(0..<Self.pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? DS.Color.accentLime : DS.Color.textSecondaryDark.opacity(0.4))
                        .frame(width: index == page ? 24 : 8, height: 8)
                }
            }
            .animation(reduceMotion ? nil : DS.Motion.fast, value: page)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Etapa \(page + 1) de \(Self.pageCount)")

            Button(action: advance) {
                Label(isLast ? "Começar" : "Continuar", systemImage: isLast ? "checkmark" : "arrow.right")
            }
            .buttonStyle(DSPrimaryButtonStyle())
            .accessibilityIdentifier("onboarding-next")
        }
    }

    private func advance() {
        guard !isLast else {
            finish()
            return
        }
        withAnimation(reduceMotion ? nil : DS.Motion.screen) {
            page += 1
        }
    }

    @ViewBuilder
    private func pageContent(for index: Int) -> some View {
        switch index {
        case 0:
            VStack(alignment: .leading, spacing: DS.Space.l) {
                DSMascotView(size: 220)
                    .frame(maxWidth: .infinity)
                copy(
                    micro: "O que é",
                    title: "Pense em alguém. Eu descubro quem é.",
                    text: "Você escolhe uma pessoa ou personagem e eu faço perguntas até adivinhar. Quanto mais pistas, melhor."
                )
            }
        case 1:
            VStack(alignment: .leading, spacing: DS.Space.l) {
                copy(
                    micro: "Modos novos",
                    title: "Mais desafios para jogar",
                    text: "Além do clássico, há quatro modos novos. Escolha qualquer um na aba Jogar."
                )
                VStack(spacing: DS.Space.s) {
                    OnboardingModeRow(symbol: "eye.slash.fill", title: "Quem é o Impostor?", subtitle: "Descubra quem está mentindo.")
                    OnboardingModeRow(symbol: "globe.americas.fill", title: "Onde Estou?", subtitle: "Adivinhe o país ou a cidade.")
                    OnboardingModeRow(symbol: "flag.fill", title: "Qual bandeira?", subtitle: "Reconheça o país pela bandeira.")
                    OnboardingModeRow(symbol: "textformat.abc", title: "Forca Brasileira", subtitle: "Uma palavra por dia, letra por letra.")
                }
            }
        default:
            VStack(alignment: .leading, spacing: DS.Space.l) {
                Image(systemName: "lock.shield.fill")
                    .dsSymbolStyle(.largeTitle)
                    .foregroundStyle(DS.Color.bgImmersive)
                    .frame(width: 96, height: 96)
                    .background(DS.Color.accentLime, in: Circle())
                    .accessibilityHidden(true)
                copy(
                    micro: "Privacidade",
                    title: "Tudo fica no aparelho",
                    text: "Partidas, coleção e preferências são salvas só neste aparelho. Sem cadastro, sem anúncios e sem rastreamento."
                )
                VStack(alignment: .leading, spacing: DS.Space.s) {
                    DSChip("Sem conta", systemImage: "person.crop.circle")
                    DSChip("Sem anúncios", systemImage: "nosign")
                    DSChip("Funciona offline", systemImage: "wifi.slash")
                }
            }
        }
    }

    private func copy(micro: String, title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            DSMicroLabel(micro, color: DS.Color.accentLime)
            Text(title)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(DS.Color.textPrimaryDark)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(.title3)
                .foregroundStyle(DS.Color.textSecondaryDark)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Linha de modo na página 2: ícone em tile lime, título e uma linha de descrição.
private struct OnboardingModeRow: View {
    let symbol: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: DS.Space.m) {
            Image(systemName: symbol)
                .dsSymbolStyle(.title3)
                .foregroundStyle(DS.Color.accentLime)
                .frame(width: 44, height: 44)
                .background(DS.Color.accentLime.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(DS.Color.textSecondaryDark)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.m)
        .accessibilityElement(children: .combine)
    }
}
