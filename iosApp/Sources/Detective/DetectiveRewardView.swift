import SwiftUI

/// Recompensa do caso: estrelas, pontos, título de detetive e o próximo caso liberado.
struct DetectiveRewardView: View {
    let stars: Int
    let points: Int
    let rank: DetectiveRank
    let solvedTotal: Int
    /// Nome do caso que acabou de ser liberado. Nil se nada novo foi liberado.
    let nextCaseTitle: String?
    /// Verdadeiro quando não há caso seguinte nesta fila.
    let queueFinished: Bool
    let continueTitle: String
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("Caso resolvido")
                .font(.system(.caption, design: .serif).weight(.black))
                .tracking(2)
                .foregroundStyle(GeoTheme.stamp)
            DetectiveStarRow(count: stars, tint: GeoTheme.amberInk)
            Text("+\(points) pontos")
                .font(.system(.title2, design: .serif).weight(.black))
                .foregroundStyle(GeoTheme.amberInk)
            DetectiveRankProgress(rank: rank, solvedTotal: solvedTotal, tint: GeoTheme.stamp)
            unlockNote
            Button(action: onContinue) {
                Label(continueTitle, systemImage: "arrow.right.circle.fill")
            }
            .buttonStyle(GeoStampButtonStyle())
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
        }
    }
}

/// Estrelas que acendem uma de cada vez. Com Reduzir Movimento, já aparecem acesas.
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
                    .font(.title)
                    .foregroundStyle(index <= lit ? tint : Color.secondary)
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
            withAnimation(.spring(response: 0.32, dampingFraction: 0.55)) {
                lit = step + 1
            }
        }
    }
}

/// Título atual, em medalhão, e quanto falta para o próximo.
struct DetectiveRankProgress: View {
    let rank: DetectiveRank
    let solvedTotal: Int
    var tint: Color = GeoTheme.brass

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text("Título de detetive")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                GeoRankBadge(rank: rank)
            }
            if let next = rank.next {
                ProgressView(value: Double(min(solvedTotal, next.requiredSolved)), total: Double(next.requiredSolved))
                    .tint(tint)
                    .accessibilityLabel("Progresso para \(next.title)")
                    .accessibilityValue("\(solvedTotal) de \(next.requiredSolved) casos")
                Text("\(solvedTotal) de \(next.requiredSolved) casos para \(next.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Título máximo alcançado.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
