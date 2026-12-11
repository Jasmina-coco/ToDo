import Foundation
import SwiftData

@MainActor
public final class TaskStore {
    public let context: ModelContext
    let calendar: Calendar

    public static let modelTypes: [any PersistentModel.Type] = [TaskItem.self, Completion.self, DayNote.self]

    public init(context: ModelContext, calendar: Calendar = .uz) {
        self.context = context
        self.calendar = calendar
    }

    public static func inMemory() throws -> TaskStore {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Schema(modelTypes), configurations: config)
        return TaskStore(context: ModelContext(container))
    }

    // MARK: Tasks

    @discardableResult
    public func add(title: String, day: Date, minutes: Int?, isImportant: Bool,
                    repeatRule: RepeatRule, reminder: ReminderOption, icon: String? = nil,
                    color: TaskColor = .violet, duration: Int? = nil) -> TaskItem? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let task = TaskItem(title: trimmed, day: day, minutes: minutes, isImportant: isImportant,
                            repeatRule: repeatRule, reminder: reminder,
                            icon: icon ?? IconGuess.icon(for: trimmed), color: color,
                            duration: duration, calendar: calendar)
        context.insert(task)
        save()
        return task
    }

    public func update(_ task: TaskItem) {
        task.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.day = calendar.startOfDay(for: task.day)
        save()
    }

    public func delete(_ task: TaskItem) {
        let id = task.id
        for c in (try? context.fetch(FetchDescriptor<Completion>(predicate: #Predicate { $0.taskID == id }))) ?? [] {
            context.delete(c)
        }
        context.delete(task)
        save()
    }

    public func allTasks() -> [TaskItem] {
        (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
    }

    public func tasks(on date: Date) -> [TaskItem] {
        sorted(allTasks().filter { $0.occurs(on: date, calendar: calendar) })
    }

    func sorted(_ tasks: [TaskItem]) -> [TaskItem] {
        tasks.sorted { a, b in
            switch (a.minutes, b.minutes) {
            case let (x?, y?) where x != y: return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            default: return a.createdAt < b.createdAt
            }
        }
    }

    // MARK: Completion

    func completion(_ task: TaskItem, on date: Date) -> Completion? {
        let id = task.id
        let d = calendar.startOfDay(for: date)
        return try? context.fetch(FetchDescriptor<Completion>(
            predicate: #Predicate { $0.taskID == id && $0.day == d })).first
    }

    public func isDone(_ task: TaskItem, on date: Date) -> Bool {
        completion(task, on: date) != nil
    }

    /// A one-off task already ticked off needs no reminder; repeating ones keep theirs.
    public func needsReminder(_ task: TaskItem) -> Bool {
        task.repeatRule != .none || !isDone(task, on: task.day)
    }

    public func toggle(_ task: TaskItem, on date: Date) {
        if let c = completion(task, on: date) {
            context.delete(c)
        } else {
            context.insert(Completion(taskID: task.id, day: calendar.startOfDay(for: date)))
        }
        save()
    }

    /// Ticks the task off for that day; does nothing if it is already done.
    public func markDone(_ task: TaskItem, on date: Date) {
        guard completion(task, on: date) == nil else { return }
        toggle(task, on: date)
    }

    public func task(id: UUID) -> TaskItem? {
        try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { $0.id == id })).first
    }

    func completionCount() throws -> Int {
        try context.fetchCount(FetchDescriptor<Completion>())
    }

    // MARK: Notes

    func dayNote(_ date: Date) -> DayNote? {
        let d = calendar.startOfDay(for: date)
        return try? context.fetch(FetchDescriptor<DayNote>(predicate: #Predicate { $0.day == d })).first
    }

    public func note(for date: Date) -> String { dayNote(date)?.text ?? "" }

    public func setNote(_ text: String, for date: Date) {
        if let n = dayNote(date) {
            n.text = text
        } else {
            context.insert(DayNote(day: calendar.startOfDay(for: date), text: text))
        }
        save()
    }

    // MARK: Calendar marks

    public func daysWithTasks(in month: Date) -> [Date: DayMark] {
        let all = allTasks()
        var marks: [Date: DayMark] = [:]
        for cell in CalendarGrid.monthGrid(for: month, calendar: calendar).joined() where cell.inMonth {
            let dayTasks = all.filter { $0.occurs(on: cell.date, calendar: calendar) }
            guard !dayTasks.isEmpty else { continue }
            marks[cell.date] = dayTasks.allSatisfy { isDone($0, on: cell.date) } ? .allDone : .pending
        }
        return marks
    }

    func save() { try? context.save() }
}
