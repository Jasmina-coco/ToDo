import Foundation
import UserNotifications
import KunlarimCore

/// Schedules macOS notifications for tasks. The request id is the task id, so syncing
/// after an edit replaces the old request. macOS delivers them even when the app is closed.
@MainActor
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()
    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    /// Asks once; returns whether banners are allowed.
    @discardableResult
    func requestAuthorization() async -> Bool {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        return await isAllowed()
    }

    func isAllowed() async -> Bool {
        let s = await center.notificationSettings()
        return s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
    }

    /// System Settings › Notifications, where the user can turn reminders on.
    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!

    func sync(_ task: TaskItem, now: Date = .now) {
        let id = task.id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let plan = ReminderPlan.make(for: task, now: now) else { return }
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: plan.components, repeats: plan.repeats)
        center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
    }

    func remove(id: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    /// Re-creates every request from the stored tasks (on launch), dropping stale ones.
    func resyncAll(_ tasks: [TaskItem]) {
        center.removeAllPendingNotificationRequests()
        for t in tasks { sync(t) }
    }

    // Show the banner even while the app is in front.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
