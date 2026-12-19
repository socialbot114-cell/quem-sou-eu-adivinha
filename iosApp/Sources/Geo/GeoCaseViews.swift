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
                .geoEntrance(0)
            GeoRankCard(solvedHere: solvedHere, total: cases.count, rank: rank, solvedTotal: solvedTotal)
                .geoEntrance(1)
            GeoKindCard(kind: $kind)
                .geoEntrance(2)
            Button {
                onOpen(openNumber)
            } label: {
                Label("Abrir caso \(openNumber)", systemImage: "folder.fill")
            }
            .buttonStyle(GeoStampButtonStyle())
            .disabled(cases.isEmpty)
            .geoEntrance(3)
            GeoCaseQueue(cases: cases, starsByCase: starsByCase, unlocked: unlocked, onOpen: onOpen)
                .geoEntrance(4)
        }
    }
}

private struct GeoIntroCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(GameModeKind.geo.title, systemImage: "globe.americas.fill")
                .font(.system(.caption, design: .serif).weight(.black))
                .foregroundStyle(GeoTheme.brass)
            Text("Você consegue descobrir a verdade com informações incompletas?")
                .font(GeoTheme.headingFont)
                .foregroundStyle(GeoTheme.onNavy)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Cada lugar secreto é um caso. Examine as pistas, faça perguntas, confira o caderno e acuse com confiança.")
                .font(.subheadline)
                .foregroundStyle(GeoTheme.onNavySoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .geoMapPanel()
    }
}

private struct GeoRankCard: View {
    let solvedHere: Int
    let total: Int
    let rank: DetectiveRank
    let solvedTotal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Casos resolvidos aqui: \(solvedHere) de \(total)")
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(GeoTheme.onNavy)
            DetectiveRankProgress(rank: rank, solvedTotal: solvedTotal)
        }
        .geoMapPanel()
    }
}

private struct GeoKindCard: View {
    @Binding var kind: GeoKind

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tipo de lugar")
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.onNavy)
            GeoAdaptivePicker(
                title: "Tipo de lugar",
                selection: $kind,
                options: GeoKind.allCases,
                label: { $0.title }
            )
        }
        .geoMapPanel()
    }
}

/// Dossiê com a fila de casos: cada caso é uma pasta, na ordem de liberação.
private struct GeoCaseQueue: View {
    let cases: [GeoPlace]
    let starsByCase: [Int]
    let unlocked: Int
    let onOpen: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Casos")
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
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
        .geoPaper()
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
        Button(action: activate) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Caso \(number) · \(GeoRules.tierTitle(level: place.level))")
                        .font(.system(.subheadline, design: .serif).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(GeoTheme.ink)
                    Text(detail)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(GeoTheme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if let stars {
                    GeoStarsMini(count: stars)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(GeoPaperRowStyle(locked: state == .locked))
        .accessibilityLabel(accessibilityText)
    }

    /// Caso anterior, que precisa estar resolvido para este liberar. Nunca abaixo do caso 1.
    private var previousNumber: Int {
        max(number - 1, 1)
    }

    /// Caso bloqueado não abre; os outros abrem normalmente.
    private func activate() {
        guard state != .locked else { return }
        onOpen()
    }

    private var stars: Int? {
        if case .solved(let count) = state {
            return count
        }
        return nil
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
        case .locked: return GeoTheme.inkSoft
        case .open: return GeoTheme.blueInk
        case .solved: return GeoTheme.verdictGreen
        }
    }

    private var detail: String {
        switch state {
        case .locked: return "Resolva o caso \(previousNumber) para liberar"
        case .open: return "Disponível"
        case .solved(let stars): return "\(place.name) · \(stars) de 3 estrelas"
        }
    }

    private var accessibilityText: String {
        switch state {
        case .locked: return "Caso \(number), bloqueado. Resolva o caso \(previousNumber) para liberar."
        case .open: return "Caso \(number), \(GeoRules.tierTitle(level: place.level)), disponível"
        case .solved(let stars): return "Caso \(number), \(place.name), \(stars) de 3 estrelas"
        }
    }
}

/// Três estrelas pequenas, cheias conforme o resultado. Só decorativas: a linha já diz o número.
private struct GeoStarsMini: View {
    let count: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { index in
                Image(systemName: index <= count ? "star.fill" : "star")
                    .font(.caption.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(index <= count ? GeoTheme.amberInk : GeoTheme.inkSoft)
            }
        }
        .accessibilityHidden(true)
    }
}
