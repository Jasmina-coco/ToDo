import Foundation

/// What notification a task needs. The identifier is the task id, so re-scheduling
/// after an edit replaces the old request.
public struct ReminderPlan: Equatable, Sendable {
    public let id: String
    public let title: String
    public let body: String
    public let components: DateComponents
    public let repeats: Bool

    public static func timeText(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    public static func make(for task: TaskItem, now: Date, calendar: Calendar = .uz,
                            lang: Lang = .current) -> ReminderPlan? {
        guard task.reminder != .off, let minutes = task.minutes else { return nil }
        var fire = minutes - (task.reminder == .tenMinutesBefore ? 10 : 0)
        var dayShift = 0
        if fire < 0 { fire += 24 * 60; dayShift = -1 }
        let hour = fire / 60, minute = fire % 60

        let components: DateComponents
        switch task.repeatRule {
        case .none:
            let fireDay = calendar.date(byAdding: .day, value: dayShift, to: task.day)!
            guard let fireDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: fireDay),
                  fireDate > now else { return nil }
            components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        case .daily:
            components = DateComponents(hour: hour, minute: minute)
        case .weekly:
            var weekday = calendar.component(.weekday, from: task.day) + dayShift
            if weekday < 1 { weekday += 7 }
            components = DateComponents(hour: hour, minute: minute, weekday: weekday)
        }
        let lead = L(task.reminder == .tenMinutesBefore ? "10 daqiqadan keyin" : "Vaqti keldi", lang)
        return ReminderPlan(id: task.id.uuidString, title: "⏰ \(task.title)",
                            body: "\(lead) · \(timeText(minutes))",
                            components: components, repeats: task.repeatRule != .none)
    }
}
