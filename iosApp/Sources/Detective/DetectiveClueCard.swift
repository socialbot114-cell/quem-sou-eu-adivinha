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

/// Cartão de uma pista revelada. Mostra o tipo, o número e o texto.
struct DetectiveClueCard: View {
    let number: Int
    let kind: DetectiveClueKind
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("\(kind.title) \(number)", systemImage: kind.symbol)
                .font(.caption.weight(.black))
                .foregroundStyle(DesignSystem.Palette.accent)
            Text(text)
                .font(.body)
                .foregroundStyle(DesignSystem.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(DesignSystem.Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(DesignSystem.Palette.hairline, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(kind.title) \(number): \(text)")
    }
}
