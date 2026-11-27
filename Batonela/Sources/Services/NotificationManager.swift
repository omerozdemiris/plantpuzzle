import Foundation
import UserNotifications

/// Manages the 24-hour inactivity local notification reminder.
@MainActor
final class NotificationManager: ObservableObject {
    @Published var isNotificationsEnabled: Bool = false {
        didSet {
            UserDefaults.standard.set(isNotificationsEnabled, forKey: storageKey)
            Task {
                await handleToggleChanged()
            }
        }
    }

    private let storageKey = "batonela.notificationsEnabled"
    private let reminderIdentifier = "com.omerozdemir.batonela.inactivity24h"
    var currentLanguage: AppLanguage = AppLanguage.systemDefault

    init() {
        if UserDefaults.standard.object(forKey: storageKey) != nil {
            self.isNotificationsEnabled = UserDefaults.standard.bool(forKey: storageKey)
        }
    }

    private func handleToggleChanged() async {
        let center = UNUserNotificationCenter.current()
        if isNotificationsEnabled {
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound])
                if granted {
                    schedule24HourReminder(language: currentLanguage)
                } else {
                    isNotificationsEnabled = false
                }
            } catch {
                isNotificationsEnabled = false
            }
        } else {
            center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
        }
    }

    /// Resets the 24-hour timer whenever the user enters or leaves the app,
    /// ensuring the notification fires only after a full 24 hours away from the garden.
    func refreshInactivityTimer(language: AppLanguage) {
        currentLanguage = language
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
        guard isNotificationsEnabled else { return }
        schedule24HourReminder(language: language)
    }

    private func schedule24HourReminder(language: AppLanguage) {
        let content = UNMutableNotificationContent()
        if language == .tr {
            content.title = "Batonela"
            content.body = "Bahçendeki çiçekler seni özledi. Sakin bir suluboya molasına ne dersin?"
        } else {
            content.title = "Batonela"
            content.body = "Your quiet garden misses you. Take a peaceful moment with a new watercolor bloom."
        }
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 24 * 60 * 60, repeats: false)
        let request = UNNotificationRequest(
            identifier: reminderIdentifier,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }
}
