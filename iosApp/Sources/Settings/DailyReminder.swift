import UserNotifications

/// Lembrete diário local da palavra do dia. A permissão só é pedida quando o usuário liga o lembrete.
enum DailyReminder {
    static let identifier = "daily.reminder"

    /// Agenda o lembrete todo dia na hora dada (horário do aparelho). Retorna false se a permissão foi negada.
    static func schedule(hour: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }

        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Quem sou eu?"
        content.body = "Sua palavra do dia chegou"
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
