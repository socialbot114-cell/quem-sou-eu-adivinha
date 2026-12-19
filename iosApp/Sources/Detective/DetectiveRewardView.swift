import SwiftUI

/// Recompensa do caso: estrelas, pontos, progresso de título e o próximo caso liberado.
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
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            DetectiveStarRow(count: stars)
            Text("+\(points) pontos")
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(DesignSystem.Palette.amber)
            DetectiveRankProgress(rank: rank, solvedTotal: solvedTotal)
            unlockNote
            Button(action: onContinue) {
                Label(continueTitle, systemImage: "arrow.right.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .dsCard(padding: 20)
    }

    @ViewBuilder private var unlockNote: some View {
        if let nextCaseTitle {
            Label("Próximo caso desbloqueado: \(nextCaseTitle)", systemImage: "lock.open.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DesignSystem.Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        } else if queueFinished {
            Text("Você chegou ao último caso desta fila.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

/// Três estrelas, cheias conforme o resultado.
struct DetectiveStarRow: View {
    let count: Int
    var total: Int = 3

    var body: some View {
        HStack(spacing: 10) {
            ForEach(1...total, id: \.self) { index in
                Image(systemName: index <= count ? "star.fill" : "star")
                    .font(.title)
                    .foregroundStyle(index <= count ? DesignSystem.Palette.amber : Color.secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) de \(total) estrelas")
    }
}

/// Título atual e quanto falta para o próximo.
struct DetectiveRankProgress: View {
    let rank: DetectiveRank
    let solvedTotal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Título de detetive")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Text(rank.title)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.Palette.accent)
            }
            if let next = rank.next {
                ProgressView(value: Double(min(solvedTotal, next.requiredSolved)), total: Double(next.requiredSolved))
                    .tint(DesignSystem.Palette.accent)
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
