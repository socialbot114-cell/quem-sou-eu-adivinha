import SwiftUI

/// Preferências de leitura: espaçamento entre letras, entrelinha e fonte arredondada (SF Rounded, do sistema).
/// Padrão: tudo no nível padrão e fonte normal.
enum ReadingPrefs {
    static let trackingKey = "settings.readingTracking"
    static let leadingKey = "settings.readingLeading"
    static let roundedKey = "settings.readingRounded"

    /// Três níveis para o espaçamento. O valor guardado é o `rawValue`.
    enum Level: Int, CaseIterable, Identifiable {
        case standard = 0
        case medium = 1
        case wide = 2

        var id: Int { rawValue }

        var label: String {
            switch self {
            case .standard: return "Padrão"
            case .medium: return "Médio"
            case .wide: return "Amplo"
            }
        }

        /// Espaço extra entre letras, em pontos (`kerning`).
        var tracking: CGFloat {
            switch self {
            case .standard: return 0
            case .medium: return 0.6
            case .wide: return 1.2
            }
        }

        /// Espaço extra entre linhas, em pontos (`lineSpacing`).
        var leading: CGFloat {
            switch self {
            case .standard: return 0
            case .medium: return 3
            case .wide: return 6
            }
        }

        /// Valor guardado desconhecido volta ao padrão.
        static func from(_ raw: Int) -> Level {
            Level(rawValue: raw) ?? .standard
        }
    }
}

/// Texto com as preferências de leitura: entrelinha, letras e fonte arredondada.
/// Use em pergunta, resposta e dica. `Text` não aceita espaçamento entre letras como modificador de View,
/// por isso o texto passa por aqui.
struct DSReadingText: View {
    private let text: String
    private let font: Font

    @AppStorage(ReadingPrefs.trackingKey) private var trackingRaw = 0
    @AppStorage(ReadingPrefs.leadingKey) private var leadingRaw = 0
    @AppStorage(ReadingPrefs.roundedKey) private var rounded = false

    init(_ text: String, font: Font = .body) {
        self.text = text
        self.font = font
    }

    var body: some View {
        let design: Font.Design? = rounded ? .rounded : nil
        return Text(text)
            .font(font)
            .kerning(ReadingPrefs.Level.from(trackingRaw).tracking)
            .lineSpacing(ReadingPrefs.Level.from(leadingRaw).leading)
            .fontDesign(design)
    }
}

/// Aplica entrelinha e fonte arredondada a todos os textos dentro da view. O espaçamento entre letras
/// vem de `DSReadingText`, porque só `Text` o aceita.
struct DSReadingModifier: ViewModifier {
    @AppStorage(ReadingPrefs.leadingKey) private var leadingRaw = 0
    @AppStorage(ReadingPrefs.roundedKey) private var rounded = false

    func body(content: Content) -> some View {
        let design: Font.Design? = rounded ? .rounded : nil
        return content
            .lineSpacing(ReadingPrefs.Level.from(leadingRaw).leading)
            .fontDesign(design)
    }
}

extension View {
    /// Entrelinha e fonte arredondada das preferências de leitura para os textos desta view.
    func dsReading() -> some View {
        modifier(DSReadingModifier())
    }
}
