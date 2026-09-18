import Foundation
import UserNotifications

extension Notification.Name {
    /// Disparada quando o usuário toca no lembrete diário.
    static let didTapDailyReminder = Notification.Name("didTapDailyReminder")
}

/// Cuida da permissão e do lembrete diário no horário escolhido pelo usuário.
///
/// O lembrete usa `UNCalendarNotificationTrigger` com `repeats: true`: é o
/// próprio sistema que acorda o app todo dia, sem servidor e sem internet.
/// Agendamos sete pedidos (um por dia da semana) só para variar o texto.
@Observable
@MainActor
final class NotificationManager {

    static let shared = NotificationManager()

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private(set) var nextReminderDate: Date?

    private let center = UNUserNotificationCenter.current()
    private static let reminderPrefix = "diario-lembrete-"

    /// `nonisolated` para que o singleton possa ser criado sem depender do MainActor.
    private nonisolated init() {}

    var isAuthorized: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional
    }

    var isDenied: Bool { authorizationStatus == .denied }

    func refresh() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
        await refreshNextReminderDate()
    }

    /// Pede permissão. Retorna `true` se o usuário autorizou.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refresh()
            return granted
        } catch {
            await refresh()
            return false
        }
    }

    /// Reagenda o lembrete diário. Sem permissão, não faz nada e devolve `false`.
    @discardableResult
    func scheduleDailyReminder(hour: Int, minute: Int) async -> Bool {
        guard isAuthorized else { return false }
        cancelDailyReminder()

        for weekday in 1...7 {
            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            components.weekday = weekday

            let content = UNMutableNotificationContent()
            content.title = Self.title(forWeekday: weekday)
            content.body = Self.body(forWeekday: weekday)
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: "\(Self.reminderPrefix)\(weekday)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            )
            do {
                try await center.add(request)
            } catch {
                // Um dia da semana que falhou não deve derrubar os outros seis.
                continue
            }
        }
        await refreshNextReminderDate()
        return true
    }

    func cancelDailyReminder() {
        let identifiers = (1...7).map { "\(Self.reminderPrefix)\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        nextReminderDate = nil
    }

    /// Notificação de teste, 5 segundos depois, para conferir som e permissão.
    @discardableResult
    func sendTestNotification() async -> Bool {
        guard isAuthorized else { return false }
        let content = UNMutableNotificationContent()
        content.title = "Teste do lembrete"
        content.body = "É assim que o Diário do Bem-Estar vai te chamar todo dia."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "diario-teste-\(UUID().uuidString)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        )
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    private func refreshNextReminderDate() async {
        let pending = await center.pendingNotificationRequests()
        let dates = pending
            .filter { $0.identifier.hasPrefix(Self.reminderPrefix) }
            .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
        nextReminderDate = dates.min()
    }

    // MARK: - Textos

    private static func title(forWeekday weekday: Int) -> String {
        switch weekday {
        case 1: return "Como foi o seu domingo?"
        case 7: return "Como foi o seu sábado?"
        default: return "Como você está hoje?"
        }
    }

    private static func body(forWeekday weekday: Int) -> String {
        let messages = [
            "Dois minutos: sua nota do dia e três gratidões.",
            "Antes de dormir: pelo que você é grato hoje?",
            "Registre o dia e some mais um na sua sequência.",
            "Que sentimento predominou hoje? Anote enquanto está fresco.",
            "Três gratidões. Mesmo em dia difícil, elas existem.",
            "Seu diário está esperando por três linhas.",
            "Feche o dia com um registro rápido e honesto."
        ]
        return messages[(weekday - 1) % messages.count]
    }
}

/// Mantém o banner visível quando o app está aberto e leva o usuário para a
/// aba "Hoje" quando ele toca no lembrete.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run {
            NotificationCenter.default.post(name: .didTapDailyReminder, object: nil)
        }
    }
}
