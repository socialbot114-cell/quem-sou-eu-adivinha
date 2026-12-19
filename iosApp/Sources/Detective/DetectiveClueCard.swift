import SwiftUI

/// Tipo de pista. O tipo define o cartão e o ícone; o conteúdo é sempre texto ou imagem.
enum DetectiveClueKind: Equatable {
    case postal
    case object
    case note
    case text
    case photo
    /// Placeholder para pistas de áudio, ainda sem gravação.
    case audio

    var title: String {
        switch self {
        case .postal: return "Cartão-postal"
        case .object: return "Objeto"
        case .note: return "Bilhete"
        case .text: return "Pista"
        case .photo: return "Foto"
        case .audio: return "Áudio"
        }
    }

    var symbol: String {
        switch self {
        case .postal: return "photo.on.rectangle.angled"
        case .object: return "shippingbox.fill"
        case .note: return "note.text"
        case .text: return "text.quote"
        case .photo: return "camera.fill"
        case .audio: return "waveform"
        }
    }
}

/// Anotação de pista no caderno: número em destaque, ícone do tipo e o texto, numa folha de papel.
struct DetectiveClueCard: View {
    let number: Int
    let kind: DetectiveClueKind
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(.title2, design: .serif).weight(.black))
                .monospacedDigit()
                .foregroundStyle(GeoTheme.blueInk)
                .frame(width: 34, alignment: .center)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: kind.symbol)
                        .font(.caption.weight(.bold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(GeoTheme.blueInk)
                    Text(kind.title.uppercased())
                        .font(.caption.weight(.black))
                        .tracking(1.2)
                        .foregroundStyle(GeoTheme.inkSoft)
                }
                .accessibilityHidden(true)
                Text(text)
                    .font(.system(.subheadline, design: .serif))
                    .foregroundStyle(GeoTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .geoPaper(padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(kind.title) \(number): \(text)")
    }
}
