import SwiftUI

/// Aba "Recordes" do Progresso: top 10 por jogo, guardado só neste aparelho.
/// Opt-in: o ranking só grava depois que o usuário liga a opção. Nada é enviado.
@MainActor
struct LocalRankingView: View {
    @ObservedObject private var store = RankingStore.shared
    @State private var kind = SubGameKind.flags

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.l) {
            Picker("Jogo", selection: $kind) {
                ForEach(SubGameKind.allCases, id: \.self) { option in
                    Text(RankingStore.shortName(option)).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("ranking-game")

            VStack(alignment: .leading, spacing: DS.Space.s) {
                Toggle("Guardar recordes neste aparelho", isOn: Binding(
                    get: { store.isEnabled },
                    set: { store.setEnabled($0) }
                ))
                .tint(DS.Color.accentLime)
                .foregroundStyle(DS.Color.textPrimaryDark)
                .accessibilityIdentifier("ranking-enabled")

                Text("Os recordes ficam só neste aparelho. Com a opção desligada, nada novo é gravado.")
                    .font(.footnote)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            .dsCard(dark: true)

            boardContent
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var boardContent: some View {
        let board = store.board(kind)
        if board.entries.isEmpty {
            DSEmptyState(
                symbol: "trophy",
                title: store.isEnabled ? "Nenhum recorde ainda" : "Recordes desligados",
                message: store.isEnabled
                    ? "Termine uma partida com pontos e ela entra aqui."
                    : "Ligue a opção acima para guardar seus melhores resultados neste aparelho."
            )
        } else {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                Text("Melhor sequência: \(board.bestStreak) acerto(s) seguido(s)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Color.accentLime)

                ForEach(Array(board.entries.enumerated()), id: \.element.id) { index, entry in
                    rankRow(index + 1, entry)
                }

                Button("Apagar todos os recordes", role: .destructive) {
                    store.clear()
                }
                .padding(.top, DS.Space.s)
                .accessibilityIdentifier("ranking-clear")
            }
        }
    }

    private func rankRow(_ position: Int, _ entry: RankingEntry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DS.Space.m) {
            Text("\(position)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(DS.Color.accentLime)
                .frame(width: 28, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(entry.score) de \(entry.maxScore) pontos")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DS.Color.textPrimaryDark)
                Text(Self.dateText(entry.date))
                    .font(.caption)
                    .foregroundStyle(DS.Color.textSecondaryDark)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard(dark: true, padding: DS.Space.m)
        .accessibilityElement(children: .combine)
    }

    private static func dateText(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()
}
