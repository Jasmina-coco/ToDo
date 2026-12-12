import SwiftUI
import ToDoCore

/// Observable façade over `TaskStore`. Every mutation bumps `revision`, and every read
/// touches it, so SwiftUI re-renders whatever depends on the data.
@Observable
final class AppModel {
    let store: TaskStore
    var selectedDay: Date = Calendar.uz.startOfDay(for: .now)
    var shownMonth: Date = .now
    private(set) var revision = 0
    /// True when macOS blocks our reminders; the sidebar then shows how to turn them on.
    var remindersBlocked = false
    /// True when reminders show as banners that vanish; the sidebar suggests "Persistent".
    var remindersTemporary = false
    /// Called after any data change (Dock badge).
    var onChange: (() -> Void)?
    /// Called after the user changed data here (tasks, ticks or notes) — starts a sync.
    var onEdited: (() -> Void)?
    /// Called after a task is added or edited (reminder scheduling).
    var onTaskSaved: ((TaskItem) -> Void)?
    /// Called just before a task is deleted, with its id.
    var onTaskDeleted: ((UUID) -> Void)?

    /// Re-render date-relative labels ("Bugun") and refresh the badge, e.g. at midnight.
    func dayChanged() { reloadAfterSync() }

    init(store: TaskStore) { self.store = store }

    private func changed() {
        revision += 1
        onChange?()
        onEdited?()
    }

    /// Data arrived from another Mac: redraw and refresh the badge, without starting another sync.
    func reloadAfterSync() {
        revision += 1
        onChange?()
    }

    // MARK: Reads

    func tasks(on day: Date) -> [TaskItem] { _ = revision; return store.tasks(on: day) }
    func isDone(_ t: TaskItem, on day: Date) -> Bool { _ = revision; return store.isDone(t, on: day) }
    func stats(on day: Date) -> DayStats { _ = revision; return store.stats(on: day) }
    func marks(in month: Date) -> [Date: DayMark] { _ = revision; return store.daysWithTasks(in: month) }
    func note(for day: Date) -> String { store.note(for: day) }

    /// (marked days, task occurrences, done occurrences) for the shown month.
    func monthSummary(_ month: Date) -> (days: Int, tasks: Int, done: Int) {
        _ = revision
        var days = 0, total = 0, done = 0
        for cell in CalendarGrid.monthGrid(for: month).joined() where cell.inMonth {
            let s = store.stats(on: cell.date)
            if s.total > 0 { days += 1 }
            total += s.total
            done += s.done
        }
        return (days, total, done)
    }

    var isTodaySelected: Bool { Calendar.uz.isDateInToday(selectedDay) }

    // MARK: Navigation

    func select(_ day: Date) {
        selectedDay = Calendar.uz.startOfDay(for: day)
        if !Calendar.uz.isDate(day, equalTo: shownMonth, toGranularity: .month) { shownMonth = day }
    }

    func goToday() { select(.now) }

    func shiftMonth(_ delta: Int) {
        shownMonth = Calendar.uz.date(byAdding: .month, value: delta, to: shownMonth) ?? shownMonth
    }

    // MARK: Writes

    @discardableResult
    func add(title: String, day: Date, minutes: Int?, isImportant: Bool,
             repeatRule: RepeatRule, reminder: ReminderOption,
             icon: String? = nil, color: TaskColor = .violet) -> TaskItem? {
        let t = store.add(title: title, day: day, minutes: minutes, isImportant: isImportant,
                          repeatRule: repeatRule, reminder: reminder, icon: icon, color: color)
        if let t { onTaskSaved?(t); changed() }
        return t
    }

    func update(_ t: TaskItem) { store.update(t); onTaskSaved?(t); changed() }
    func toggle(_ t: TaskItem, on day: Date) { store.toggle(t, on: day); onTaskSaved?(t); changed() }
    func markDone(_ t: TaskItem, on day: Date) { store.markDone(t, on: day); onTaskSaved?(t); changed() }
    func delete(_ t: TaskItem) { onTaskDeleted?(t.id); store.delete(t); changed() }
    func setNote(_ text: String, for day: Date) { store.setNote(text, for: day); onEdited?() }
}
