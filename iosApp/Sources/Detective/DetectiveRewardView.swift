import SwiftUI

/// Recompensa do caso, sobre o papel: estrelas, pontos, título de detetive e o próximo caso liberado.
/// Ações: a principal avança ("Próximo caso"); a secundária volta à lista ("Voltar aos casos").
struct DetectiveRewardView: View {
    let stars: Int
    let points: Int
    let rank: DetectiveRank
    let solvedTotal: Int
    /// Nome do caso que acabou de ser liberado. Nil se nada novo foi liberado.
    let nextCaseTitle: String?
    /// Verdadeiro quando não há caso seguinte nesta fila.
    let queueFinished: Bool
    /// Ação principal: "Próximo caso", ou "Voltar aos casos" no último caso.
    let continueTitle: String
    let onContinue: () -> Void
    /// Ação secundária, "Voltar aos casos", quando ainda há caso seguinte. Nil quando não há.
    var secondaryTitle: String?
    var onSecondary: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Text("Caso resolvido")
                .font(.system(.caption, design: .serif).weight(.black))
                .tracking(2)
                .foregroundStyle(GeoTheme.verdictGreen)
            DetectiveStarRow(count: stars, tint: GeoTheme.amberInk)
            Text("+\(points) pontos")
                .font(.system(.title2, design: .serif).weight(.black))
                .monospacedDigit()
                .foregroundStyle(GeoTheme.amberInk)
                .multilineTextAlignment(.center)
            DetectiveRankProgress(
                rank: rank,
                solvedTotal: solvedTotal,
                tint: GeoTheme.blueInk,
                titleColor: GeoTheme.ink,
                secondaryColor: GeoTheme.inkSoft
            )
            unlockNote
            VStack(spacing: 10) {
                Button(action: onContinue) {
                    Label(continueTitle, systemImage: "arrow.right.circle.fill")
                }
                .buttonStyle(GeoStampButtonStyle())
                if let secondaryTitle, let onSecondary {
                    Button(action: onSecondary) {
                        Label(secondaryTitle, systemImage: "folder.fill")
                    }
                    .buttonStyle(GeoPaperOutlineButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .geoPaper(padding: 20)
    }

    @ViewBuilder private var unlockNote: some View {
        if let nextCaseTitle {
            Label("Próximo caso desbloqueado: \(nextCaseTitle)", systemImage: "lock.open.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GeoTheme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        } else if queueFinished {
            Text("Você chegou ao último caso desta fila.")
                .font(.subheadline)
                .foregroundStyle(GeoTheme.inkSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Estrelas que acendem uma de cada vez. Com Reduzir Movimento, já aparecem acesas.
/// Apagadas, ficam como contorno de tinta sobre o papel.
struct DetectiveStarRow: View {
    let count: Int
    var total: Int = 3
    var tint: Color = GeoTheme.brass

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Quantas estrelas já estão acesas.
    @State private var lit = 0

    var body: some View {
        HStack(spacing: 12) {
            ForEach(1...total, id: \.self) { index in
                Image(systemName: index <= lit ? "star.fill" : "star")
                    .font(.title.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(index <= lit ? tint : GeoTheme.inkSoft)
                    .scaleEffect(index <= lit ? 1 : 0.8)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) de \(total) estrelas")
        .task(id: count) {
            await lightStars()
        }
    }

    private func lightStars() async {
        guard !reduceMotion else {
            lit = count
            return
        }
        lit = 0
        for step in 0..<count {
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(GeoMotion.micro) {
                lit = step + 1
            }
        }
    }
}

/// Título atual, em medalhão, e quanto falta para o próximo.
/// Por padrão, as cores são as do mapa (claras). Sobre o papel, passe as cores escuras.
struct DetectiveRankProgress: View {
    let rank: DetectiveRank
    let solvedTotal: Int
    var tint: Color = GeoTheme.brass
    /// Cor do rótulo "Título de detetive".
    var titleColor: Color = GeoTheme.onNavy
    /// Cor do texto de apoio. Sobre o mapa, é o cinza-claro de 84% de opacidade.
    var secondaryColor: Color = GeoTheme.onNavySoft

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Em texto grande, o rótulo e o medalhão empilham em vez de cortar.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) {
                    rankLabel
                    Spacer(minLength: 8)
                    GeoRankBadge(rank: rank)
                }
                VStack(alignment: .leading, spacing: 6) {
                    rankLabel
                    GeoRankBadge(rank: rank)
                }
            }
            if let next = rank.next {
                ProgressView(value: Double(min(solvedTotal, next.requiredSolved)), total: Double(next.requiredSolved))
                    .tint(tint)
                    .accessibilityLabel("Progresso para \(next.title)")
                    .accessibilityValue("\(solvedTotal) de \(next.requiredSolved) casos")
                Text("\(solvedTotal) de \(next.requiredSolved) casos para \(next.title)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(secondaryColor)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Título máximo alcançado.")
                    .font(.caption)
                    .foregroundStyle(secondaryColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rankLabel: some View {
        Text("Título de detetive")
            .font(.caption)
            .foregroundStyle(titleColor)
            .fixedSize(horizontal: false, vertical: true)
    }
}
