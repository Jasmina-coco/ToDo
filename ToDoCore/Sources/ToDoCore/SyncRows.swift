import Foundation

/// What travels to and from the server. Field names match the Supabase columns (snake_case).
public struct TaskRow: Codable, Sendable, Equatable {
    public var id: UUID
    public var title: String
    public var day: String
    public var minutes: Int?
    public var important: Bool
    public var repeatRule: String
    public var reminder: String
    public var icon: String
    public var color: String
    public var duration: Int?
    public var createdAt: Date
    public var deleted: Bool
    public var clientUpdatedAt: Date

    public init(id: UUID, title: String, day: String, minutes: Int?, important: Bool, repeatRule: String,
                reminder: String, icon: String, color: String, duration: Int?, createdAt: Date,
                deleted: Bool, clientUpdatedAt: Date) {
        self.id = id; self.title = title; self.day = day; self.minutes = minutes; self.important = important
        self.repeatRule = repeatRule; self.reminder = reminder; self.icon = icon; self.color = color
        self.duration = duration; self.createdAt = createdAt; self.deleted = deleted
        self.clientUpdatedAt = clientUpdatedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, title, day, minutes, important, reminder, icon, color, duration, deleted
        case repeatRule = "repeat_rule", createdAt = "created_at", clientUpdatedAt = "client_updated_at"
    }
}

public struct CompletionRow: Codable, Sendable, Equatable {
    public var taskId: UUID
    public var day: String
    public var done: Bool
    public var clientUpdatedAt: Date

    public init(taskId: UUID, day: String, done: Bool, clientUpdatedAt: Date) {
        self.taskId = taskId; self.day = day; self.done = done; self.clientUpdatedAt = clientUpdatedAt
    }

    enum CodingKeys: String, CodingKey {
        case day, done
        case taskId = "task_id", clientUpdatedAt = "client_updated_at"
    }
}

public struct NoteRow: Codable, Sendable, Equatable {
    public var day: String
    public var text: String
    public var clientUpdatedAt: Date

    public init(day: String, text: String, clientUpdatedAt: Date) {
        self.day = day; self.text = text; self.clientUpdatedAt = clientUpdatedAt
    }

    enum CodingKeys: String, CodingKey {
        case day, text
        case clientUpdatedAt = "client_updated_at"
    }
}

public struct PullResult: Sendable {
    public var tasks: [TaskRow]
    public var completions: [CompletionRow]
    public var notes: [NoteRow]
    /// Latest server `updated_at` seen; the next pull asks only for newer rows.
    public var cursor: Date?

    public init(tasks: [TaskRow], completions: [CompletionRow], notes: [NoteRow], cursor: Date?) {
        self.tasks = tasks; self.completions = completions; self.notes = notes; self.cursor = cursor
    }
}

public protocol SyncBackend: Sendable {
    func pull(since: Date?) async throws -> PullResult
    func push(tasks: [TaskRow], completions: [CompletionRow], notes: [NoteRow]) async throws
}

extension TaskRow {
    init(_ t: TaskItem, calendar: Calendar) {
        self.init(id: t.id, title: t.title, day: DayKey.string(t.day, calendar: calendar),
                  minutes: t.minutes, important: t.isImportant, repeatRule: t.repeatRule.rawValue,
                  reminder: t.reminder.rawValue, icon: t.icon, color: t.color.rawValue,
                  duration: t.duration, createdAt: t.createdAt, deleted: t.deleted,
                  clientUpdatedAt: t.updatedAt)
    }

    func apply(to t: TaskItem, calendar: Calendar) {
        t.title = title
        if let d = DayKey.date(day, calendar: calendar) { t.day = d }
        t.minutes = minutes
        t.isImportant = important
        t.repeatRule = RepeatRule(rawValue: repeatRule) ?? .none
        t.reminder = ReminderOption(rawValue: reminder) ?? .off
        t.icon = icon
        t.color = TaskColor(rawValue: color) ?? .violet
        t.duration = duration
        t.createdAt = createdAt
        t.deleted = deleted
        t.updatedAt = clientUpdatedAt
        t.dirty = false
    }
}
