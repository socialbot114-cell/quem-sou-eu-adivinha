import Foundation

/// Um relato "resposta errada" feito pelo jogador. Fica só neste aparelho; nada é enviado sem ação do usuário.
struct AnswerReport: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    /// `SubGameKind.rawValue`, guardado como texto para o JSON não depender do enum.
    let kind: String
    let itemID: String
    let note: String
}

/// Guarda os relatos "resposta errada" em UserDefaults.
///
/// - Sem duplicata: o par (jogo, itemID) aparece uma vez. Um segundo relato do mesmo item não muda nada.
/// - Limite de 500 relatos. Ao passar disso, sai o relato mais antigo (FIFO), para que o "salvo" da tela seja sempre verdade.
/// - Nota: quebras de linha viram espaço e a nota é cortada em 280 caracteres, para o export ficar uma linha por relato.
@MainActor
final class AnswerReportStore: ObservableObject {
    static let shared = AnswerReportStore()

    static let limit = 500
    static let noteLimit = 280
    static let storageKey = "product.answerReports.v1"

    @Published private(set) var reports: [AnswerReport]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.reports = Self.load(from: defaults)
    }

    var count: Int {
        reports.count
    }

    func add(kind: SubGameKind, itemID: String, note: String) {
        let trimmedID = itemID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else { return }

        let kindRaw = kind.rawValue
        let alreadyReported = reports.contains { $0.kind == kindRaw && $0.itemID == trimmedID }
        guard !alreadyReported else { return }

        reports.append(
            AnswerReport(
                id: UUID(),
                date: Date(),
                kind: kindRaw,
                itemID: trimmedID,
                note: Self.clean(note)
            )
        )

        if reports.count > Self.limit {
            reports.removeFirst(reports.count - Self.limit)
        }
        save()
    }

    /// Texto legível em PT-BR, uma linha por relato, na ordem em que foram feitos. Vazio se não há relatos.
    /// Formato: `dd/MM/yyyy HH:mm | jogo | id | nota`.
    func exportText() -> String {
        guard !reports.isEmpty else { return "" }
        return reports.map { Self.exportLine(for: $0) }.joined(separator: "\n")
    }

    func clear() {
        reports.removeAll()
        save()
    }

    // MARK: - Persistência e formato

    private func save() {
        guard let data = try? JSONEncoder().encode(reports) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> [AnswerReport] {
        guard
            let data = defaults.data(forKey: storageKey),
            let decoded = try? JSONDecoder().decode([AnswerReport].self, from: data)
        else {
            return []
        }
        return Array(decoded.suffix(limit))
    }

    private static func clean(_ note: String) -> String {
        let separators = CharacterSet.newlines.union(.controlCharacters)
        let flat = note
            .components(separatedBy: separators)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(flat.prefix(noteLimit))
    }

    private static func exportLine(for report: AnswerReport) -> String {
        let date = exportFormatter.string(from: report.date)
        let game = gameName(for: report.kind)
        let note = report.note.isEmpty ? "sem nota" : report.note
        return "\(date) | \(game) | \(report.itemID) | \(note)"
    }

    private static func gameName(for kindRaw: String) -> String {
        guard let kind = SubGameKind(rawValue: kindRaw) else { return kindRaw }
        switch kind {
        case .flags: return "Qual bandeira?"
        case .hangman: return "Forca Brasileira"
        case .movies: return "Qual o filme?"
        case .brands: return "Qual é a marca?"
        }
    }

    private static let exportFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current
        formatter.dateFormat = "dd/MM/yyyy HH:mm"
        return formatter
    }()
}
