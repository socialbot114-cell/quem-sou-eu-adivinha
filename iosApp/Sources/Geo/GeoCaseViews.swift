import SwiftUI

/// Estado de um caso na lista. O nome do lugar só aparece depois de resolvido.
enum GeoCaseState: Equatable {
    case locked
    case open
    case solved(stars: Int)
}

/// Tela inicial de Onde Estou?: a pergunta do modo, o título do jogador, o tipo de lugar e a fila de casos.
struct GeoCaseListView: View {
    @Binding var kind: GeoKind
    let cases: [GeoPlace]
    /// Maior número de caso liberado neste tipo.
    let unlocked: Int
    /// Estrelas de cada caso na ordem da fila (0 = não resolvido).
    let starsByCase: [Int]
    let solvedHere: Int
    let rank: DetectiveRank
    let solvedTotal: Int
    let onOpen: (Int) -> Void

    private var openNumber: Int {
        min(max(unlocked, 1), max(cases.count, 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            GeoIntroCard()
            GeoRankCard(solvedHere: solvedHere, total: cases.count, rank: rank, solvedTotal: solvedTotal)
            GeoKindCard(kind: $kind)
            Button {
                onOpen(openNumber)
            } label: {
                Label("Abrir caso \(openNumber)", systemImage: "folder.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(cases.isEmpty)
            GeoCaseQueue(cases: cases, starsByCase: starsByCase, unlocked: unlocked, onOpen: onOpen)
        }
    }
}

private struct GeoIntroCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(GameModeKind.geo.title, systemImage: "globe.americas.fill")
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text("Você consegue descobrir a verdade com informações incompletas?")
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Cada lugar secreto é um caso. Examine as pistas, faça perguntas, confira o caderno e acuse com confiança.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

private struct GeoRankCard: View {
    let solvedHere: Int
    let total: Int
    let rank: DetectiveRank
    let solvedTotal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Casos resolvidos aqui: \(solvedHere) de \(total)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DesignSystem.Palette.ink)
            DetectiveRankProgress(rank: rank, solvedTotal: solvedTotal)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

private struct GeoKindCard: View {
    @Binding var kind: GeoKind

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tipo de lugar")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.ink)
            Picker("Tipo de lugar", selection: $kind) {
                ForEach(GeoKind.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

private struct GeoCaseQueue: View {
    let cases: [GeoPlace]
    let starsByCase: [Int]
    let unlocked: Int
    let onOpen: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Casos")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(cases.enumerated()), id: \.offset) { item in
                let number = item.offset + 1
                GeoCaseRow(
                    number: number,
                    place: item.element,
                    state: state(for: number),
                    onOpen: { onOpen(number) }
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }

    private func state(for number: Int) -> GeoCaseState {
        let stars = starsByCase.indices.contains(number - 1) ? starsByCase[number - 1] : 0
        if stars > 0 {
            return .solved(stars: stars)
        }
        return number <= unlocked ? .open : .locked
    }
}

private struct GeoCaseRow: View {
    let number: Int
    let place: GeoPlace
    let state: GeoCaseState
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Caso \(number) · \(GeoRules.tierTitle(level: place.level))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(DesignSystem.Palette.ink)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(AnswerButtonStyle())
        .disabled(state == .locked)
        .accessibilityLabel(accessibilityText)
    }

    private var symbol: String {
        switch state {
        case .locked: return "lock.fill"
        case .open: return "play.circle.fill"
        case .solved: return "checkmark.seal.fill"
        }
    }

    private var tint: Color {
        switch state {
        case .locked: return Color.secondary
        case .open: return DesignSystem.Palette.accent
        case .solved: return DesignSystem.Palette.amber
        }
    }

    private var detail: String {
        switch state {
        case .locked: return "Bloqueado"
        case .open: return "Disponível"
        case .solved(let stars): return "\(place.name) · \(stars) de 3 estrelas"
        }
    }

    private var accessibilityText: String {
        switch state {
        case .locked: return "Caso \(number), bloqueado"
        case .open: return "Caso \(number), \(GeoRules.tierTitle(level: place.level)), disponível"
        case .solved(let stars): return "Caso \(number), \(place.name), \(stars) de 3 estrelas"
        }
    }
}
