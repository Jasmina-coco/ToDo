import Foundation
import Testing
@testable import KunlarimCore

@MainActor
struct DayStatsTests {
    @Test func messages() {
        #expect(uchqunMessage(DayStats(done: 0, total: 0)) == "Bugun bo'sh kun")
        #expect(uchqunMessage(DayStats(done: 0, total: 5)) == "Nimadan boshlaymiz?")
        #expect(uchqunMessage(DayStats(done: 1, total: 5)) == "Yaxshi boshlanish")
        #expect(uchqunMessage(DayStats(done: 3, total: 5)) == "Ozgina qoldi")
        #expect(uchqunMessage(DayStats(done: 5, total: 5)) == "Kun yopildi. Zo'r!")
    }

    @Test func moodBoundaries() {
        #expect(Mood.from(DayStats(done: 0, total: 0)) == .calm)
        #expect(Mood.from(DayStats(done: 2, total: 5)) == .calm)
        #expect(Mood.from(DayStats(done: 3, total: 5)) == .happy)
        #expect(Mood.from(DayStats(done: 5, total: 5)) == .celebrating)
        #expect(Mood.from(DayStats(done: 2, total: 2)) == .celebrating)
    }

    @Test func fraction() {
        #expect(DayStats(done: 0, total: 0).fraction == 0)
        #expect(DayStats(done: 1, total: 4).fraction == 0.25)
    }

    @Test func statsAndRemaining() throws {
        let store = try TaskStore.inMemory()
        let a = store.add(title: "A", day: day(2026, 12, 10), minutes: nil, isImportant: false, repeatRule: .none, reminder: .off)!
        store.add(title: "B", day: day(2026, 12, 10), minutes: nil, isImportant: false, repeatRule: .none, reminder: .off)
        store.toggle(a, on: day(2026, 12, 10))
        #expect(store.stats(on: day(2026, 12, 10)) == DayStats(done: 1, total: 2))
        #expect(store.remainingToday(now: day(2026, 12, 10, 18)) == 1)
        #expect(store.remainingToday(now: day(2026, 12, 11, 8)) == 0)
    }
}
