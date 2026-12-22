import Foundation
import UserNotifications

/// Schedules the "phase is over" notifications. A protocol so tests can swap in a fake.
protocol PhaseNotifying {
    func requestAuthorization()
    func schedule(id: String, after seconds: TimeInterval, title: String, body: String)
    func cancelAll()
}

struct PhaseNotifier: PhaseNotifying {
    private var center: UNUserNotificationCenter { .current() }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound]) { _, error in
            if let error {
                print("Notification authorization failed: \(error)")
            }
        }
    }

    func schedule(id: String, after seconds: TimeInterval, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { error in
            if let error {
                print("Scheduling notification \(id) failed: \(error)")
            }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
