import Foundation
import Testing
@testable import KunlarimCore

@MainActor
struct StickerTests {
    @Test func undoneFirstThenDoneAndOverflowCounted() throws {
        let store = try TaskStore.inMemory()
        let d = day(2026, 12, 11)
        func add(_ t: String, _ m: Int?) -> TaskItem {
            store.add(title: t, day: d, minutes: m, isImportant: false, repeatRule: .none, reminder: .off)!
        }
        let a = add("A", 480), b = add("B", 540), c = add("C", 600), e = add("E", nil)
        store.toggle(a, on: d)
        let s = StickerContent.make(store.tasks(on: d), isDone: { store.isDone($0, on: d) }, limit: 3)
        #expect(s.items.map(\.id) == [b.id, c.id, e.id])
        #expect(s.items.allSatisfy { !$0.done })
        #expect(s.more == 1)
        let all = StickerContent.make(store.tasks(on: d), isDone: { store.isDone($0, on: d) }, limit: 10)
        #expect(all.items.last?.id == a.id && all.items.last?.done == true)
        #expect(all.more == 0)
    }

    @Test func emptyDay() {
        let s = StickerContent.make([], isDone: { _ in false }, limit: 6)
        #expect(s.items.isEmpty && s.more == 0)
    }
}
