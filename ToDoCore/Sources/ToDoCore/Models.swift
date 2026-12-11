import Foundation
import SwiftData

public enum RepeatRule: String, Codable, CaseIterable, Sendable { case none, daily, weekly }
public enum ReminderOption: String, Codable, CaseIterable, Sendable { case atTime, tenMinutesBefore, off }
public enum DayMark: Sendable, Equatable { case pending, allDone }
/// Soft colour behind a task's icon on the timeline.
public enum TaskColor: String, Codable, CaseIterable, Sendable { case violet, pink, green, amber, blue, rose }

@Model
public final class TaskItem {
    public var id: UUID
    public var title: String
    /// Start of the (first) day the task belongs to.
    public var day: Date
    /// Minutes after midnight, nil = no time.
    public var minutes: Int?
    public var isImportant: Bool
    var repeatRuleRaw: String
    var reminderRaw: String
    public var createdAt: Date
    /// Emoji shown in the task's circle. Defaults let older saved tasks open unchanged.
    public var icon: String = "✨"
    var colorRaw: String = TaskColor.violet.rawValue
    /// Length in minutes, nil = just a moment in time.
    public var duration: Int? = nil
    /// Sync bookkeeping: when this copy last changed, whether the server still needs it,
    /// and a tombstone so other Macs learn about deletions.
    public var updatedAt: Date = Date.distantPast
    public var dirty: Bool = true
    public var deleted: Bool = false

    public var color: TaskColor {
        get { TaskColor(rawValue: colorRaw) ?? .violet }
        set { colorRaw = newValue.rawValue }
    }

    public var repeatRule: RepeatRule {
        get { RepeatRule(rawValue: repeatRuleRaw) ?? .none }
        set { repeatRuleRaw = newValue.rawValue }
    }
    public var reminder: ReminderOption {
        get { ReminderOption(rawValue: reminderRaw) ?? .off }
        set { reminderRaw = newValue.rawValue }
    }

    public init(title: String, day: Date, minutes: Int?, isImportant: Bool,
                repeatRule: RepeatRule, reminder: ReminderOption, icon: String = "✨",
                color: TaskColor = .violet, duration: Int? = nil, calendar: Calendar = .uz) {
        self.id = UUID()
        self.title = title
        self.day = calendar.startOfDay(for: day)
        self.minutes = minutes
        self.isImportant = isImportant
        self.repeatRuleRaw = repeatRule.rawValue
        self.reminderRaw = reminder.rawValue
        self.createdAt = Date()
        self.icon = icon
        self.colorRaw = color.rawValue
        self.duration = duration
    }

    public func occurs(on date: Date, calendar: Calendar = .uz) -> Bool {
        let d = calendar.startOfDay(for: date)
        switch repeatRule {
        case .none: return d == day
        case .daily: return d >= day
        case .weekly:
            return d >= day && calendar.component(.weekday, from: d) == calendar.component(.weekday, from: day)
        }
    }
}

@Model
public final class Completion {
    public var taskID: UUID
    public var day: Date
    /// Unticking keeps the row (done = false) so the change can sync.
    public var done: Bool = true
    public var updatedAt: Date = Date.distantPast
    public var dirty: Bool = true
    public init(taskID: UUID, day: Date) { self.taskID = taskID; self.day = day }
}

@Model
public final class DayNote {
    @Attribute(.unique) public var day: Date
    public var text: String
    public var updatedAt: Date = Date.distantPast
    public var dirty: Bool = true
    public init(day: Date, text: String) { self.day = day; self.text = text }
}
