import SwiftUI

/// Nomes das regiões do filtro de chips. Quem monta `DetectiveSuspect.region` deve usar exatamente estas constantes.
enum DetectiveRegion {
    static let africa = "África"
    static let americas = "Américas"
    static let asia = "Ásia"
    static let europe = "Europa"
    static let oceania = "Oceania"
    /// Ordem dos chips.
    static let order: [String] = [africa, americas, asia, europe, oceania]
}

/// Suspeito mostrado na grade do caderno ou da acusação.
struct DetectiveSuspect: Identifiable, Equatable {
    let id: String
    let name: String
    /// Marca curta acima do nome (hoje, a bandeira do país). Nil quando não há. A tela mostra um ícone, nunca o emoji.
    let badge: String?
    let isEliminated: Bool
    /// Região para o filtro de chips (uma de `DetectiveRegion`). Nil quando as pistas não informam: o suspeito
    /// aparece só em "Todos".
    var region: String? = nil
}

/// Grade de suspeitos, como fichas de procurados. Descartados aparecem riscados, com carimbo, e não podem ser escolhidos.
/// Com `onSelect`, a grade filtra por região (quando há dado) e tocar numa ficha só a seleciona: a acusação
/// é confirmada depois, no painel. Sem `onSelect`, a grade é só leitura (como no caderno).
struct DetectiveSuspectGrid: View {
    let suspects: [DetectiveSuspect]
    var selectedID: String?
    var onSelect: ((DetectiveSuspect) -> Void)?

    /// Região escolhida no filtro. Fica em @AppStorage porque a grade é recriada ao trocar de aba; vazio mostra todos.
    @AppStorage("detective.regionFilter") private var storedRegion = ""

    init(suspects: [DetectiveSuspect], selectedID: String? = nil, onSelect: ((DetectiveSuspect) -> Void)? = nil) {
        self.suspects = suspects
        self.selectedID = selectedID
        self.onSelect = onSelect
    }

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
    }

    /// Regiões presentes nos suspeitos, na ordem dos chips. Vazio quando nenhum suspeito tem região.
    private var regionChoices: [String] {
        let present = Set(suspects.compactMap { $0.region })
        guard !present.isEmpty else { return [] }
        let known = DetectiveRegion.order.filter { present.contains($0) }
        let extra = present.subtracting(DetectiveRegion.order).sorted()
        return known + extra
    }

    /// Região em uso. Só vale se algum suspeito atual estiver nela: um filtro guardado de outro caso não esconde tudo.
    private var regionFilter: String? {
        regionChoices.contains(storedRegion) ? storedRegion : nil
    }

    private var visibleSuspects: [DetectiveSuspect] {
        guard let regionFilter else { return suspects }
        return suspects.filter { $0.region == regionFilter }
    }

    private var discardedCount: Int {
        suspects.filter { $0.isEliminated }.count
    }

    private var discardedText: String {
        if discardedCount == 1 {
            return "1 descartado. Descartados não podem ser escolhidos."
        }
        return "\(discardedCount) descartados. Descartados não podem ser escolhidos."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if onSelect != nil, !regionChoices.isEmpty {
                regionChips
            }
            if visibleSuspects.isEmpty {
                Text("Nenhum suspeito nesta região.")
                    .font(.subheadline)
                    .foregroundStyle(GeoTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(visibleSuspects) { suspect in
                        tile(for: suspect)
                    }
                }
            }
            if onSelect != nil, discardedCount > 0 {
                Text(discardedText)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(GeoTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sensoryFeedback(.selection, trigger: selectedID)
    }

    /// Filtro por região: "Todos" e uma cápsula por região que tem suspeito.
    private var regionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                DetectiveRegionChip(title: "Todos", count: suspects.count, isSelected: regionFilter == nil) {
                    storedRegion = ""
                }
                ForEach(regionChoices, id: \.self) { region in
                    DetectiveRegionChip(
                        title: region,
                        count: suspects.filter { $0.region == region }.count,
                        isSelected: regionFilter == region
                    ) {
                        storedRegion = region
                    }
                }
            }
            .padding(.vertical, 2)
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
            .accessibilityValue(isSelected ? "Selecionado" : "")
            .accessibilityHint(isSelected ? "" : "Toque para escolher este lugar.")
        } else {
            DetectiveSuspectTile(suspect: suspect, isSelected: isSelected)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(suspect.name)
                .accessibilityValue(suspect.isEliminated ? "Descartado" : "")
        }
    }
}

/// Cápsula de região: tinta quando escolhida, papel claro quando não. Altura mínima de 44 pt.
private struct DetectiveRegionChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    private var spokenCount: String {
        count == 1 ? "1 suspeito" : "\(count) suspeitos"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                Text("\(count)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
            }
            .font(.system(.subheadline, design: .serif).weight(.bold))
            .foregroundStyle(isSelected ? GeoTheme.paper : GeoTheme.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(isSelected ? GeoTheme.ink : GeoTheme.paperDeep, in: Capsule())
            .overlay {
                Capsule()
                    .stroke(GeoTheme.paperEdge.opacity(0.9), lineWidth: 1)
                    .opacity(isSelected ? 0 : 1)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(spokenCount)")
        .accessibilityValue(isSelected ? "Selecionado" : "")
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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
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
            if isSelected {
                Label("Selecionado", systemImage: "checkmark.circle.fill")
                    .symbolRenderingMode(.hierarchical)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(GeoTheme.blueInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        // Descartado fica num papel mais claro, sem apagar o texto: o nome continua legível (contraste AA).
        .background(suspect.isEliminated ? GeoTheme.paper : GeoTheme.paperDeep, in: shape)
        // Elevação da escolhida: sombra de tinta que sobe com o toque.
        .shadow(
            color: GeoTheme.ink.opacity(isSelected ? 0.30 : 0),
            radius: isSelected ? 8 : 0,
            x: 0,
            y: isSelected ? 4 : 0
        )
        .overlay {
            shape.stroke(
                isSelected ? GeoTheme.blueInk : GeoTheme.paperEdge.opacity(suspect.isEliminated ? 0.9 : 0.35),
                style: StrokeStyle(
                    lineWidth: isSelected ? 2.5 : 1,
                    dash: suspect.isEliminated && !isSelected ? [4, 3] : []
                )
            )
        }
        .animation(reduceMotion ? nil : GeoMotion.micro, value: isSelected)
    }
}
