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

/// Lista do caderno. Começa vazia; cada linha mostra ícone, texto, passo e hora.
struct DetectiveNotebookView: View {
    let entries: [DetectiveNotebookEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Caderno do Detetive", systemImage: "book.closed.fill")
                .font(.headline)
                .foregroundStyle(DesignSystem.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if entries.isEmpty {
                Text("Ainda não há anotações. Examine as pistas e faça perguntas para preencher o caderno.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(entries) { entry in
                    DetectiveNotebookRow(entry: entry)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }
}

private struct DetectiveNotebookRow: View {
    let entry: DetectiveNotebookEntry

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: entry.symbol)
                .foregroundStyle(tint)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.text)
                    .font(.subheadline)
                    .foregroundStyle(DesignSystem.Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(entry.kindLabel) · Passo \(entry.step) · \(entry.timestamp.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.kindLabel), passo \(entry.step): \(entry.text)")
    }

    private var tint: Color {
        switch entry.kind {
        case .clue: return DesignSystem.Palette.azure
        case .contradiction: return DesignSystem.Palette.amber
        case .eliminated: return DesignSystem.Palette.coral
        }
    }
}
