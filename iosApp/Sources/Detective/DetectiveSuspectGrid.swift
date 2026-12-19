import SwiftUI

/// Suspeito mostrado na grade do caderno ou da acusação.
struct DetectiveSuspect: Identifiable, Equatable {
    let id: String
    let name: String
    /// Marca curta acima do nome (hoje, a bandeira do país). Nil quando não há. A tela mostra um ícone, nunca o emoji.
    let badge: String?
    let isEliminated: Bool
}

/// Grade de suspeitos, como fichas de procurados. Descartados aparecem riscados, com carimbo, e não podem ser escolhidos.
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
            .buttonStyle(DetectiveTileButtonStyle())
            .accessibilityLabel(suspect.name)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            DetectiveSuspectTile(suspect: suspect, isSelected: isSelected)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(suspect.isEliminated ? "\(suspect.name), descartado" : suspect.name)
        }
    }
}

/// Toque na ficha de suspeito: escala de 0,98 em 150 ms, sem o estilo genérico do app.
private struct DetectiveTileButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? GeoMotion.pressScale : 1)
            .animation(reduceMotion ? nil : GeoMotion.micro, value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct DetectiveSuspectTile: View {
    let suspect: DetectiveSuspect
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            if suspect.badge != nil {
                Image(systemName: "flag.fill")
                    .font(.title3)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(GeoTheme.inkSoft)
                    .accessibilityHidden(true)
            }
            Text(suspect.name)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .multilineTextAlignment(.center)
                .strikethrough(suspect.isEliminated, color: GeoTheme.inkSoft)
                .foregroundStyle(suspect.isEliminated ? GeoTheme.inkSoft : GeoTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if suspect.isEliminated {
                GeoStamp(text: "DESCARTADO", tint: GeoTheme.inkSoft, rotation: -5)
                    .scaleEffect(0.85)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        // Descartado fica num papel mais claro, sem apagar o texto: o nome continua legível (contraste AA).
        .background(suspect.isEliminated ? GeoTheme.paper : GeoTheme.paperDeep, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isSelected ? GeoTheme.blueInk : GeoTheme.paperEdge.opacity(0.35), lineWidth: isSelected ? 2.5 : 1)
        }
    }
}
