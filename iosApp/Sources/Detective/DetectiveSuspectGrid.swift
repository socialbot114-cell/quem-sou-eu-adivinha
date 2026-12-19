import SwiftUI

/// Suspeito mostrado na grade do caderno ou da acusação.
struct DetectiveSuspect: Identifiable, Equatable {
    let id: String
    let name: String
    /// Símbolo curto acima do nome, como uma bandeira. Nil quando não há.
    let badge: String?
    let isEliminated: Bool
}

/// Grade de suspeitos. Descartados aparecem riscados e não podem ser escolhidos.
/// Sem `onSelect`, a grade é só leitura (como no caderno).
struct DetectiveSuspectGrid: View {
    let suspects: [DetectiveSuspect]
    var selectedID: String?
    var onSelect: ((DetectiveSuspect) -> Void)?

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(suspects) { suspect in
                tile(for: suspect)
            }
        }
    }

    @ViewBuilder private func tile(for suspect: DetectiveSuspect) -> some View {
        let isSelected = selectedID == suspect.id
        if let onSelect, !suspect.isEliminated {
            Button {
                onSelect(suspect)
            } label: {
                DetectiveSuspectTile(suspect: suspect, isSelected: isSelected)
            }
            .buttonStyle(AnswerButtonStyle())
            .accessibilityLabel(suspect.name)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            DetectiveSuspectTile(suspect: suspect, isSelected: isSelected)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(suspect.isEliminated ? "\(suspect.name), descartado" : suspect.name)
        }
    }
}

private struct DetectiveSuspectTile: View {
    let suspect: DetectiveSuspect
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            if let badge = suspect.badge {
                Text(badge)
                    .font(.title2)
                    .accessibilityHidden(true)
            }
            Text(suspect.name)
                .font(.footnote.weight(.bold))
                .multilineTextAlignment(.center)
                .strikethrough(suspect.isEliminated, color: DesignSystem.Palette.coral)
                .foregroundStyle(suspect.isEliminated ? Color.secondary : DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if suspect.isEliminated {
                Label("Descartado", systemImage: "xmark.circle.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .padding(.horizontal, 6)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? DesignSystem.Palette.accent : Color.clear, lineWidth: 2)
        }
        .opacity(suspect.isEliminated ? 0.5 : 1)
    }
}
