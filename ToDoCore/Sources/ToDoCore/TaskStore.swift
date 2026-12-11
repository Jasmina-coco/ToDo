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
        touch(task)
        save()
        return task
    }

    public func update(_ task: TaskItem) {
        task.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.day = calendar.startOfDay(for: task.day)
        touch(task)
        save()
    }

    /// Marks the task deleted (a tombstone) so other Macs learn about it through sync.
    public func delete(_ task: TaskItem) {
        task.deleted = true
        touch(task)
        save()
    }

    public func allTasks() -> [TaskItem] {
        (try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { !$0.deleted }))) ?? []
    }

    public func allTasksIncludingDeleted() -> [TaskItem] {
        (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
    }

    public func allCompletions() -> [Completion] {
        (try? context.fetch(FetchDescriptor<Completion>())) ?? []
    }

    public func allNotes() -> [DayNote] {
        (try? context.fetch(FetchDescriptor<DayNote>())) ?? []
    }

    func touch(_ task: TaskItem) { task.updatedAt = .now; task.dirty = true }
    func touch(_ c: Completion) { c.updatedAt = .now; c.dirty = true }
    func touch(_ n: DayNote) { n.updatedAt = .now; n.dirty = true }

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
        completion(task, on: date)?.done == true
    }

    /// A one-off task already ticked off needs no reminder; repeating ones keep theirs.
    public func needsReminder(_ task: TaskItem) -> Bool {
        task.repeatRule != .none || !isDone(task, on: task.day)
    }

    public func toggle(_ task: TaskItem, on date: Date) {
        if let c = completion(task, on: date) {
            c.done.toggle()
            touch(c)
        } else {
            let c = Completion(taskID: task.id, day: calendar.startOfDay(for: date))
            context.insert(c)
            touch(c)
        }
        save()
    }

    /// Ticks the task off for that day; does nothing if it is already done.
    public func markDone(_ task: TaskItem, on date: Date) {
        guard !isDone(task, on: date) else { return }
        toggle(task, on: date)
    }

    public func task(id: UUID) -> TaskItem? {
        try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { $0.id == id && !$0.deleted })).first
    }

    // MARK: Notes

    func dayNote(_ date: Date) -> DayNote? {
        let d = calendar.startOfDay(for: date)
        return try? context.fetch(FetchDescriptor<DayNote>(predicate: #Predicate { $0.day == d })).first
    }

    public func note(for date: Date) -> String { dayNote(date)?.text ?? "" }

    public func setNote(_ text: String, for date: Date) {
        if let n = dayNote(date) {
            guard n.text != text else { return }
            n.text = text
            touch(n)
        } else {
            let n = DayNote(day: calendar.startOfDay(for: date), text: text)
            context.insert(n)
            touch(n)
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
