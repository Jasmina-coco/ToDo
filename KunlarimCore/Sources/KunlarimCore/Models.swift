import Foundation
import SwiftData

public enum RepeatRule: String, Codable, CaseIterable, Sendable { case none, daily, weekly }
public enum ReminderOption: String, Codable, CaseIterable, Sendable { case atTime, tenMinutesBefore, off }
public enum DayMark: Sendable, Equatable { case pending, allDone }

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

    public var repeatRule: RepeatRule {
        get { RepeatRule(rawValue: repeatRuleRaw) ?? .none }
        set { repeatRuleRaw = newValue.rawValue }
    }
    public var reminder: ReminderOption {
        get { ReminderOption(rawValue: reminderRaw) ?? .off }
        set { reminderRaw = newValue.rawValue }
    }

    public init(title: String, day: Date, minutes: Int?, isImportant: Bool,
                repeatRule: RepeatRule, reminder: ReminderOption, calendar: Calendar = .uz) {
        self.id = UUID()
        self.title = title
        self.day = calendar.startOfDay(for: day)
        self.minutes = minutes
        self.isImportant = isImportant
        self.repeatRuleRaw = repeatRule.rawValue
        self.reminderRaw = reminder.rawValue
        self.createdAt = Date()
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
    public init(taskID: UUID, day: Date) { self.taskID = taskID; self.day = day }
}

@Model
public final class DayNote {
    @Attribute(.unique) public var day: Date
    public var text: String
    public init(day: Date, text: String) { self.day = day; self.text = text }
}
