import AppKit
import UserNotifications
import KunlarimCore

/// Schedules macOS notifications for tasks. The request id is the task id, so syncing
/// after an edit replaces the old request. macOS delivers them even when the app is closed.
/// Each reminder carries two buttons: "Bajarildi" and "10 daqiqadan keyin eslat".
@MainActor
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()
    private let center = UNUserNotificationCenter.current()

    static let categoryID = "TASK_REMINDER"
    static let doneAction = "DONE"
    static let snoozeAction = "SNOOZE"
    static let snoozeMinutes = 10

    /// Sound for new and re-synced reminders (from Settings).
    var sound: ReminderSound = .bell
    /// "Bajarildi" pressed on a reminder: task id and the day it fired.
    var onDone: ((UUID, Date) -> Void)?

    private override init() {
        super.init()
        center.delegate = self
        registerCategory()
    }

    /// Button titles follow the app language, so this is re-run when it changes.
    func registerCategory() {
        let done = UNNotificationAction(identifier: Self.doneAction, title: "✓ " + L("Bajarildi"), options: [])
        let snooze = UNNotificationAction(identifier: Self.snoozeAction, title: L("10 daqiqadan keyin eslat"), options: [])
        center.setNotificationCategories([UNNotificationCategory(identifier: Self.categoryID,
                                                                 actions: [done, snooze], intentIdentifiers: [])])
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

    /// Whether macOS keeps our reminders on screen until closed ("Persistent" / Alerts style).
    func alertStyle() async -> UNAlertStyle {
        await center.notificationSettings().alertStyle
    }

    /// System Settings › Notifications, where the user can turn reminders on.
    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!

    func sync(_ task: TaskItem, now: Date = .now) {
        let id = task.id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let plan = ReminderPlan.make(for: task, now: now) else { return }
        let trigger = UNCalendarNotificationTrigger(dateMatching: plan.components, repeats: plan.repeats)
        center.add(UNNotificationRequest(identifier: plan.id,
                                         content: content(title: plan.title, body: plan.body, taskID: task.id),
                                         trigger: trigger))
    }

    func remove(id: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString, "snooze-" + id.uuidString])
    }

    /// Re-creates every request from the stored tasks (on launch), dropping stale ones.
    func resyncAll(_ tasks: [TaskItem]) {
        center.removeAllPendingNotificationRequests()
        for t in tasks { sync(t) }
    }

    private func content(title: String, body: String, taskID: UUID) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = sound.notificationSound
        c.categoryIdentifier = Self.categoryID
        c.userInfo = ["taskID": taskID.uuidString]
        return c
    }

    /// While ToDo is in front a banner would vanish in seconds, so show our own alarm
    /// card instead (it stays until clicked). Otherwise the system banner as usual.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        let content = notification.request.content
        let firedAt = notification.date
        let raw = content.userInfo["taskID"] as? String
        let title = content.title, body = content.body
        return await MainActor.run {
            guard NSApp.isActive, let raw, let id = UUID(uuidString: raw) else { return [.banner, .sound, .list] }
            let time = body.split(separator: "·").last.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
            AlarmPanel.show(title: title, time: time, taskID: id, firedAt: firedAt, sound: sound,
                            onDone: { self.onDone?(id, firedAt) },
                            onSnooze: { self.snooze(id: id, title: title, body: body) })
            return [.list]
        }
    }

    /// Settings › "Sinov eslatmasi": a real reminder in 5 seconds, for a made-up task.
    func sendTest() {
        let c = Calendar.uz.dateComponents([.hour, .minute], from: Date().addingTimeInterval(5))
        let time = ReminderPlan.timeText(c.hour! * 60 + c.minute!)
        center.add(UNNotificationRequest(identifier: "test-" + UUID().uuidString,
                                         content: content(title: "⏰ " + L("Eslatma sinovi"),
                                                          body: "\(L("Vaqti keldi")) · \(time)", taskID: UUID()),
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }

    /// Asks again in 10 minutes with the same text.
    func snooze(id: UUID, title: String, body: String) {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(Self.snoozeMinutes * 60), repeats: false)
        center.add(UNNotificationRequest(identifier: "snooze-" + id.uuidString,
                                         content: content(title: title, body: body, taskID: id), trigger: trigger))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let n = response.notification
        let action = response.actionIdentifier
        let title = n.request.content.title, body = n.request.content.body
        let firedAt = n.date
        guard let raw = n.request.content.userInfo["taskID"] as? String, let id = UUID(uuidString: raw) else { return }
        await MainActor.run {
            switch action {
            case Self.doneAction:
                onDone?(id, firedAt)
            case Self.snoozeAction:
                snooze(id: id, title: title, body: body)
            default:
                break
            }
        }
    }
}
