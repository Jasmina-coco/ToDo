import Foundation
import Testing
@testable import ToDoCore

@MainActor
struct TaskStoreTests {
    let store: TaskStore
    init() throws { store = try TaskStore.inMemory() }

    @discardableResult
    func add(_ title: String, _ d: Date, minutes: Int? = nil, rule: RepeatRule = .none) -> TaskItem? {
        store.add(title: title, day: d, minutes: minutes, isImportant: false, repeatRule: rule, reminder: .atTime)
    }

    @Test func addTrimsAndRejectsBlank() {
        #expect(add("   ", day(2026, 12, 10)) == nil)
        #expect(add("", day(2026, 12, 10)) == nil)
        #expect(add("  Non olish ", day(2026, 12, 10))?.title == "Non olish")
        #expect(store.tasks(on: day(2026, 12, 10)).count == 1)
    }

    @Test func doneOneOffNeedsNoReminderButRepeatingDoes() {
        let once = add("Dori", day(2026, 12, 10), minutes: 480)!
        let daily = add("Mashq", day(2026, 12, 10), minutes: 450, rule: .daily)!
        #expect(store.needsReminder(once))
        store.toggle(once, on: day(2026, 12, 10))
        #expect(!store.needsReminder(once))
        store.toggle(once, on: day(2026, 12, 10))
        #expect(store.needsReminder(once))
        store.toggle(daily, on: day(2026, 12, 10))
        #expect(store.needsReminder(daily))
    }

    // "Bajarildi" on a notification must never un-tick a task that was already done.
    @Test func markDoneIsIdempotentAndPerDay() throws {
        let t = add("Mashq", day(2026, 12, 10), minutes: 450, rule: .daily)!
        store.markDone(t, on: day(2026, 12, 11, 7, 30))
        store.markDone(t, on: day(2026, 12, 11, 7, 31))
        #expect(store.isDone(t, on: day(2026, 12, 11)))
        #expect(!store.isDone(t, on: day(2026, 12, 10)))
        #expect(store.allCompletions().count == 1)
    }

    @Test func taskByID() {
        let t = add("Mashq", day(2026, 12, 10))!
        #expect(store.task(id: t.id)?.title == "Mashq")
        #expect(store.task(id: UUID()) == nil)
    }

    @Test func dayIsNormalisedToStartOfDay() {
        let t = add("Mashq", day(2026, 12, 10, 15, 40))!
        #expect(t.day == day(2026, 12, 10))
        #expect(store.tasks(on: day(2026, 12, 10, 9)).count == 1)
    }

    @Test func repeatingCompletionIsPerDay() {
        let t = add("Dori ichish", day(2026, 12, 10), rule: .daily)!
        store.toggle(t, on: day(2026, 12, 10))
        #expect(store.isDone(t, on: day(2026, 12, 10)))
        #expect(!store.isDone(t, on: day(2026, 12, 11)))
        #expect(store.tasks(on: day(2026, 12, 11)).count == 1)
        #expect(store.tasks(on: day(2026, 12, 9)).isEmpty)
        store.toggle(t, on: day(2026, 12, 10))
        #expect(!store.isDone(t, on: day(2026, 12, 10)))
    }

    @Test func weeklyOccurs() {
        let t = add("Bozor", day(2026, 12, 10), rule: .weekly)!
        #expect(t.occurs(on: day(2026, 12, 17)))
        #expect(!t.occurs(on: day(2026, 12, 11)))
        #expect(!t.occurs(on: day(2026, 12, 3)))
    }

    @Test func sorting() {
        add("Hisobot", day(2026, 12, 10), minutes: 14 * 60)
        add("Kitob", day(2026, 12, 10))
        add("Mashq", day(2026, 12, 10), minutes: 7 * 60 + 30)
        #expect(store.tasks(on: day(2026, 12, 10)).map(\.title) == ["Mashq", "Hisobot", "Kitob"])
    }

    @Test func deletedTaskLeavesNoTrace() {
        let t = add("X", day(2026, 12, 10))!
        store.toggle(t, on: day(2026, 12, 10))
        store.delete(t)
        #expect(store.tasks(on: day(2026, 12, 10)).isEmpty)
        #expect(store.daysWithTasks(in: day(2026, 12, 1)).isEmpty)
        #expect(store.remainingToday() == 0)
    }

    @Test func noteRoundTrip() {
        store.setNote("salom", for: day(2026, 12, 10, 12))
        #expect(store.note(for: day(2026, 12, 10)) == "salom")
        #expect(store.note(for: day(2026, 12, 11)) == "")
        store.setNote("yangi", for: day(2026, 12, 10))
        #expect(store.note(for: day(2026, 12, 10)) == "yangi")
    }

    @Test func monthMarks() {
        add("Kutilmoqda", day(2026, 12, 12))
        let done = add("Bajarilgan", day(2026, 12, 3))!
        store.toggle(done, on: day(2026, 12, 3))
        let marks = store.daysWithTasks(in: day(2026, 12, 1))
        #expect(marks[day(2026, 12, 12)] == .pending)
        #expect(marks[day(2026, 12, 3)] == .allDone)
        #expect(marks.count == 2)
    }
}
