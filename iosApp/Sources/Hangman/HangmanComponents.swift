import SwiftUI

/// Uma peça da forca. Parte 0 é a estrutura (base, poste, viga e corda); as partes 1 a 6 são cabeça, tronco, dois braços e duas pernas.
struct HangmanPart: Shape {
    let part: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }

        func segment(_ from: CGPoint, _ to: CGPoint) {
            path.move(to: from)
            path.addLine(to: to)
        }

        switch part {
        case 0:
            segment(point(0.02, 0.98), point(0.98, 0.98))
            segment(point(0.22, 0.98), point(0.22, 0.04))
            segment(point(0.22, 0.04), point(0.68, 0.04))
            segment(point(0.68, 0.04), point(0.68, 0.16))
        case 1:
            path.addEllipse(in: CGRect(
                x: rect.minX + 0.56 * rect.width,
                y: rect.minY + 0.16 * rect.height,
                width: 0.24 * rect.width,
                height: 0.18 * rect.height
            ))
        case 2:
            segment(point(0.68, 0.34), point(0.68, 0.64))
        case 3:
            segment(point(0.68, 0.42), point(0.54, 0.54))
        case 4:
            segment(point(0.68, 0.42), point(0.82, 0.54))
        case 5:
            segment(point(0.68, 0.64), point(0.56, 0.82))
        default:
            segment(point(0.68, 0.64), point(0.80, 0.82))
        }
        return path
    }
}

/// Desenho da forca por estágios: cada erro acende uma peça. Oculto do VoiceOver; o texto "N erros de 6" é que é lido.
/// Com Reduzir movimento, a peça aparece sem transição.
struct HangmanFigure: View {
    let wrongCount: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
    }

    var body: some View {
        ZStack {
            HangmanPart(part: 0)
                .stroke(DS.Color.textSecondaryDark, style: strokeStyle)
            ForEach(1...6, id: \.self) { part in
                HangmanPart(part: part)
                    .stroke(DS.Color.textPrimaryDark, style: strokeStyle)
                    .opacity(wrongCount >= part ? 1 : 0)
            }
        }
        .frame(width: 150, height: 170)
        .animation(reduceMotion ? nil : DS.Motion.fast, value: wrongCount)
        .accessibilityHidden(true)
    }
}

/// Teclado em quatro fileiras de sete colunas (A-G, H-N, O-U, V-Z; as duas últimas posições da quarta são vazias).
/// Cada tecla tem altura de 48 pt e largura de pelo menos 44 pt; em 393 pt de tela a largura fica perto de 46 pt.
/// Letra usada fica desabilitada: acerto em lime, erro em coral e riscada.
struct HangmanKeyboard: View {
    let round: HangmanRound
    let isEnabled: Bool
    let onTap: (String) -> Void

    private static let keyHeight: CGFloat = 48
    private static let minKeyWidth: CGFloat = 44
    private static let columns = 7
    private static let gap: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            let spacing = CGFloat(HangmanKeyboard.columns - 1) * HangmanKeyboard.gap
            let keyWidth = max(HangmanKeyboard.minKeyWidth, (proxy.size.width - spacing) / CGFloat(HangmanKeyboard.columns))
            VStack(spacing: HangmanKeyboard.gap) {
                ForEach(HangmanEngine.keyRows, id: \.self) { row in
                    let letters = row.map { String($0) }
                    HStack(spacing: HangmanKeyboard.gap) {
                        ForEach(0..<HangmanKeyboard.columns, id: \.self) { column in
                            if column < letters.count {
                                key(letters[column])
                                    .frame(width: keyWidth, height: HangmanKeyboard.keyHeight)
                            } else {
                                Color.clear
                                    .frame(width: keyWidth, height: HangmanKeyboard.keyHeight)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 4 * HangmanKeyboard.keyHeight + 3 * HangmanKeyboard.gap)
    }

    private func key(_ letter: String) -> some View {
        let state = round.keyState(letter)
        return Button {
            onTap(letter)
        } label: {
            Text(letter)
                .font(.headline)
                .foregroundStyle(HangmanKeyboard.textColor(state))
                .strikethrough(state == .wrong, color: DS.Color.accentCoral)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(HangmanKeyboard.fill(state), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                // Marca de certo ou errado no canto: a forma diz o resultado, a cor só reforça.
                .overlay(alignment: .topTrailing) {
                    if state != .unused {
                        DSAccessibleMark(correct: state == .correct)
                            .scaleEffect(0.5, anchor: .topTrailing)
                            .padding(3)
                            .accessibilityHidden(true)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || state != .unused)
        .accessibilityLabel(HangmanKeyboard.spokenState(letter, state))
        .accessibilityIdentifier("hangman-key-\(letter)")
    }

    static func spokenState(_ letter: String, _ state: HangmanKeyState) -> String {
        switch state {
        case .unused:
            return "Letra \(letter), ainda não usada"
        case .correct:
            return "Letra \(letter), usada, existe"
        case .wrong:
            return "Letra \(letter), usada, não existe"
        }
    }

    static func fill(_ state: HangmanKeyState) -> Color {
        switch state {
        case .unused:
            return DS.Color.surfaceDark
        case .correct:
            return DS.Color.accentLime
        case .wrong:
            return DS.Color.accentCoral.opacity(0.16)
        }
    }

    static func textColor(_ state: HangmanKeyState) -> Color {
        switch state {
        case .unused:
            return DS.Color.textPrimaryDark
        case .correct:
            return DS.Color.textOnLime
        case .wrong:
            return DS.Color.accentCoral
        }
    }
}
