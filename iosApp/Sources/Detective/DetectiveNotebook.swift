import Foundation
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
/// Pista marcada com a estrela (toque longo, ou ação de VoiceOver) fica destacada. As hipóteses automáticas
/// saem das pistas reveladas, por modelos fixos.
struct DetectiveNotebookView: View {
    let entries: [DetectiveNotebookEntry]
    /// Pistas marcadas como importantes, por id da anotação. Fica no estado da view: some se a etapa do caso mudar.
    @State private var important: Set<UUID> = []

    init(entries: [DetectiveNotebookEntry]) {
        self.entries = entries
    }

    private var hypotheses: [String] {
        DetectiveHypotheses.lines(fromNotebookTexts: entries.filter { $0.kind == .clue }.map { $0.text })
    }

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
                        DetectiveNotebookRow(
                            number: item.offset + 1,
                            entry: item.element,
                            isImportant: important.contains(item.element.id),
                            onToggle: { toggleImportant(item.element.id) }
                        )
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
            if !hypotheses.isEmpty {
                GeoDashedRule()
                DetectiveHypothesesList(lines: hypotheses)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .geoPaper()
        .sensoryFeedback(.selection, trigger: important)
    }

    private func toggleImportant(_ id: UUID) {
        if important.contains(id) {
            important.remove(id)
        } else {
            important.insert(id)
        }
    }
}

private struct DetectiveNotebookRow: View {
    let number: Int
    let entry: DetectiveNotebookEntry
    /// Pista marcada com a estrela.
    let isImportant: Bool
    /// Alterna a estrela. Só pistas podem ser marcadas; as outras anotações não têm menu.
    let onToggle: () -> Void

    private var canMark: Bool {
        entry.kind == .clue
    }

    private var markTitle: String {
        isImportant ? "Desmarcar importante" : "Marcar como importante"
    }

    private var accessibilityText: String {
        let base = "\(entry.kindLabel), passo \(entry.step): \(entry.text)"
        return isImportant ? "\(base), importante" : base
    }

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
            if isImportant {
                Image(systemName: "star.fill")
                    .font(.subheadline)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(GeoTheme.amberInk)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(GeoTheme.paperRule)
                .frame(height: 1)
                .accessibilityHidden(true)
        }
        .contextMenu {
            if canMark {
                Button(action: onToggle) {
                    Label(markTitle, systemImage: isImportant ? "star.slash" : "star")
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityActions {
            if canMark {
                Button(markTitle, action: onToggle)
            }
        }
    }

    private var tint: Color {
        switch entry.kind {
        case .clue: return GeoTheme.blueInk
        case .contradiction: return GeoTheme.amberInk
        case .eliminated: return GeoTheme.inkSoft
        }
    }
}

/// Hipóteses em lista, abaixo do caderno. Cada linha é uma condição, não uma conclusão.
private struct DetectiveHypothesesList: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Hipóteses automáticas", systemImage: "lightbulb")
                .symbolRenderingMode(.hierarchical)
                .font(.system(.subheadline, design: .serif).weight(.bold))
                .foregroundStyle(GeoTheme.blueInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Geradas automaticamente das pistas reveladas. Confirme antes de descartar.")
                .font(.caption)
                .foregroundStyle(GeoTheme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(lines, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(GeoTheme.blueInk)
                        .accessibilityHidden(true)
                    Text(line)
                        .font(.system(.subheadline, design: .serif))
                        .foregroundStyle(GeoTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Modelos fixos de hipótese, a partir das pistas reveladas. Sem IA: cada pista reconhecida vira uma condição
/// ("se o lugar fica na Europa, descarte quem não fica na Europa"), então a linha vale se a pista for verdadeira.
/// Pista que nenhum modelo reconhece não gera linha.
enum DetectiveHypotheses {
    /// Linhas a partir dos textos do caderno ("Pista N: texto"). Sem repetição, na ordem das pistas.
    static func lines(fromNotebookTexts texts: [String]) -> [String] {
        var result: [String] = []
        for text in texts {
            guard let hypothesis = line(for: clueBody(of: text)), !result.contains(hypothesis) else { continue }
            result.append(hypothesis)
        }
        return result
    }

    /// Texto da pista sem o prefixo "Pista N: ".
    static func clueBody(of notebookText: String) -> String {
        guard let separator = notebookText.range(of: ": ") else { return notebookText }
        return String(notebookText[separator.upperBound...])
    }

    /// Uma linha para uma pista, ou nil se nenhum modelo a reconhece.
    static func line(for clue: String) -> String? {
        let sentence = clue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let start: String.CompareOptions = [.anchored, .caseInsensitive, .diacriticInsensitive]

        // "Fica na América do Sul": região ou país.
        if let prefix = sentence.range(of: "Fica ", options: start) {
            let place = String(sentence[prefix.upperBound...])
            guard !place.isEmpty, !place.contains(",") else { return nil }
            return "Se fica \(place), descarte quem não fica \(place)."
        }
        // "Começa com a letra B": a inicial do nome.
        if let prefix = sentence.range(of: "Começa com a letra ", options: start) {
            let letter = String(sentence[prefix.upperBound...]).trimmingCharacters(in: .whitespaces)
            guard letter.count == 1 else { return nil }
            return "Se o nome começa com a letra \(letter.uppercased()), descarte quem começa com outra letra."
        }
        // "A moeda usada é o real".
        if let prefix = sentence.range(of: "A moeda usada é ", options: start) {
            let currency = String(sentence[prefix.upperBound...])
            guard !currency.isEmpty else { return nil }
            return "Se a moeda usada é \(currency), descarte quem usa outra moeda."
        }
        // "O idioma principal é o português" (um idioma só; listas com " e " não entram).
        if sentence.range(of: "O idioma ", options: start) != nil, let verb = sentence.range(of: " é ") {
            let language = String(sentence[verb.upperBound...])
            guard !language.isEmpty, !language.contains(" e ") else { return nil }
            return "Se o idioma é \(language), descarte os lugares sem esse idioma."
        }
        return nil
    }
}
