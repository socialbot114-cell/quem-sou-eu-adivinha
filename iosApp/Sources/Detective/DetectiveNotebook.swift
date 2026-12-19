import SwiftUI

/// Uma anotação do Caderno do Detetive, com o passo do caso em que foi feita.
struct DetectiveNotebookEntry: Identifiable, Equatable {
    enum Kind: Equatable {
        /// Pista encontrada.
        case clue
        /// Resposta que não combina com um ou mais suspeitos.
        case contradiction
        /// Suspeito descartado.
        case eliminated
    }

    let id: UUID
    let kind: Kind
    let text: String
    /// Número do passo do caso. Cada pista, pergunta ou acusação conta um passo.
    let step: Int
    let timestamp: Date

    init(kind: Kind, text: String, step: Int, timestamp: Date = Date()) {
        self.id = UUID()
        self.kind = kind
        self.text = text
        self.step = step
        self.timestamp = timestamp
    }

    var symbol: String {
        switch kind {
        case .clue: return "magnifyingglass"
        case .contradiction: return "exclamationmark.triangle.fill"
        case .eliminated: return "xmark.circle.fill"
        }
    }

    var kindLabel: String {
        switch kind {
        case .clue: return "Pista"
        case .contradiction: return "Contradição"
        case .eliminated: return "Descartado"
        }
    }
}

/// Caderno do Detetive de um caso. Quem preenche é a lógica do caso; a tela só mostra.
struct DetectiveNotebook: Equatable {
    private(set) var entries: [DetectiveNotebookEntry] = []

    /// Acrescenta uma anotação. O mesmo texto do mesmo tipo não entra duas vezes.
    mutating func add(_ kind: DetectiveNotebookEntry.Kind, _ text: String, step: Int) {
        let repeated = entries.contains { $0.kind == kind && $0.text == text }
        guard !repeated else { return }
        entries.append(DetectiveNotebookEntry(kind: kind, text: text, step: step))
    }
}

/// Caderno do Detetive em papel pautado: cada anotação é numerada, com ícone por tipo, uma linha embaixo
/// e uma margem vermelha à esquerda. Começa vazio.
struct DetectiveNotebookView: View {
    let entries: [DetectiveNotebookEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Caderno do Detetive", systemImage: "book.closed.fill")
                .symbolRenderingMode(.hierarchical)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.ink)
                .accessibilityAddTraits(.isHeader)
            if entries.isEmpty {
                Text("Ainda não há anotações. Examine as pistas e faça perguntas para preencher o caderno.")
                    .font(.subheadline)
                    .foregroundStyle(GeoTheme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { item in
                        DetectiveNotebookRow(number: item.offset + 1, entry: item.element)
                    }
                }
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(GeoTheme.paperMargin)
                        .frame(width: 1)
                        .padding(.leading, 34)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
    }
}

private struct DetectiveNotebookRow: View {
    let number: Int
    let entry: DetectiveNotebookEntry

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(number)")
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(GeoTheme.inkSoft)
                .frame(width: 22, alignment: .trailing)
                .accessibilityHidden(true)
            Image(systemName: entry.symbol)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .frame(width: 20)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.text)
                    .font(.system(.subheadline, design: .serif))
                    .foregroundStyle(GeoTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(entry.kindLabel) · Passo \(entry.step) · \(entry.timestamp.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(GeoTheme.inkSoft)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(GeoTheme.paperRule)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.kindLabel), passo \(entry.step): \(entry.text)")
    }

    private var tint: Color {
        switch entry.kind {
        case .clue: return GeoTheme.blueInk
        case .contradiction: return GeoTheme.amberInk
        case .eliminated: return GeoTheme.inkSoft
        }
    }
}
