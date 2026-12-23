import SwiftUI

/// Cartão "Desafio do dia" da Home: abre a Forca do dia (uma palavra por dia, igual em todos os aparelhos).
/// Mostra a sequência de dias seguidos e "Feito hoje" quando a palavra de hoje já foi jogada.
/// É cartão, não CTA primário: a Home tem um só botão primário ("Jogar agora").
struct DailyChallengeCard: View {
    let action: () -> Void

    /// Data da última partida da Forca do dia. Gravada como `Date`; aceita também texto "yyyy-MM-dd" (dia de Brasília).
    static let lastPlayedKey = "hangman.daily.lastPlayed"

    /// Calendário de Brasília. A palavra do dia usa o dia de Brasília, não o do aparelho.
    private static var brasilia: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .current
        return calendar
    }

    /// True quando o valor gravado cai no dia de hoje, em Brasília.
    static func isPlayedToday(_ stored: Any?, now: Date = Date()) -> Bool {
        let calendar = brasilia
        if let date = stored as? Date {
            return calendar.isDate(date, inSameDayAs: now)
        }
        if let text = stored as? String {
            let day = calendar.dateComponents([.year, .month, .day], from: now)
            let today = String(format: "%04ld-%02ld-%02ld", day.year ?? 0, day.month ?? 0, day.day ?? 0)
            return text == today
        }
        return false
    }

    var body: some View {
        // Lidos a cada avaliação do corpo: ao fechar a Forca, a RootView reavalia a Home e o cartão atualiza.
        let played = DailyChallengeCard.isPlayedToday(UserDefaults.standard.object(forKey: DailyChallengeCard.lastPlayedKey))
        let streak = SubGameStats.shared.streak(.hangman)
        let status = played ? "Feito hoje" : "Uma palavra por dia, igual para todos."

        Button(action: action) {
            HStack(spacing: DS.Space.m) {
                Image(systemName: "calendar")
                    .dsSymbolStyle(.title3)
                    .foregroundStyle(DS.Color.brandPurple)
                    .frame(width: 46, height: 46)
                    .background(DS.Color.brandPurple.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    DSMicroLabel("Desafio do dia", color: DS.Color.brandPurple)
                    Text("Forca Brasileira")
                        .font(.headline)
                        .foregroundStyle(DesignSystem.Palette.lightInk)
                    Text(status)
                        .font(.subheadline)
                        .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Dias seguidos: \(streak)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(DesignSystem.Palette.lightInkMuted)
                }
                Spacer(minLength: DS.Space.s)
                Image(systemName: played ? "checkmark.circle.fill" : "arrow.right.circle.fill")
                    .dsSymbolStyle(.title3)
                    .foregroundStyle(DS.Color.brandPurple)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard(dark: false, padding: 16)
        }
        .buttonStyle(AnswerButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Desafio do dia, Forca Brasileira")
        .accessibilityValue("\(status) Dias seguidos: \(streak)")
        .accessibilityHint("Abre a palavra do dia.")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("home-daily-challenge")
    }
}
