import Foundation
import Testing
@testable import ToDoCore

@MainActor
struct SyncFieldsTests {
    let store: TaskStore
    init() throws { store = try TaskStore.inMemory() }

    func add(_ title: String) -> TaskItem {
        store.add(title: title, day: day(2026, 12, 11), minutes: nil, isImportant: false,
                  repeatRule: .none, reminder: .off)!
    }

    @Test func deleteIsATombstone() {
        let t = add("Non")
        store.delete(t)
        #expect(store.allTasks().isEmpty)
        #expect(store.task(id: t.id) == nil)
        #expect(store.allTasksIncludingDeleted().first?.deleted == true)
    }

    @Test func toggleKeepsOneCompletionRow() {
        let t = add("Non")
        for _ in 0..<3 { store.toggle(t, on: day(2026, 12, 11)) }
        #expect(store.allCompletions().count == 1)
        #expect(store.isDone(t, on: day(2026, 12, 11)))
        store.toggle(t, on: day(2026, 12, 11))
        #expect(!store.isDone(t, on: day(2026, 12, 11)))
    }

    @Test func mutationsMarkDirty() {
        let t = add("Non")
        t.dirty = false
        store.toggle(t, on: day(2026, 12, 11))
        store.setNote("salom", for: day(2026, 12, 11))
        let recent = Date(timeIntervalSinceNow: -5)
        #expect(t.dirty == false)
        store.update(t)
        #expect(t.dirty && t.updatedAt > recent)
        #expect(store.allCompletions().allSatisfy { $0.dirty && $0.updatedAt > recent })
        #expect(store.allNotes().allSatisfy { $0.dirty && $0.updatedAt > recent })
    }

    @Test func legacyDefaultsKeepRecordsVisible() throws {
        let t = TaskItem(title: "Eski", day: day(2026, 12, 11), minutes: nil, isImportant: false,
                         repeatRule: .none, reminder: .off)
        store.context.insert(t)
        store.context.insert(Completion(taskID: t.id, day: day(2026, 12, 11)))
        try store.context.save()
        #expect(store.allTasks().count == 1)
        #expect(store.isDone(t, on: day(2026, 12, 11)))
    }
}

struct DayKeyTests {
    @Test func roundTrip() {
        #expect(DayKey.string(day(2026, 12, 11)) == "2026-12-11")
        #expect(DayKey.string(day(2026, 12, 11, 23, 59)) == "2026-12-11")
        #expect(DayKey.date("2026-12-11") == day(2026, 12, 11))
        #expect(DayKey.date("bad") == nil)
    }
}
