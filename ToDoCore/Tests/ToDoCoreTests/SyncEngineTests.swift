import Foundation
import Testing
@testable import ToDoCore

/// An in-memory "server" shared by two stores: keeps the latest row per key and a server clock.
final class FakeBackend: SyncBackend, @unchecked Sendable {
    struct Stamped<T> { var row: T; var serverAt: Date }
    var tasks: [UUID: Stamped<TaskRow>] = [:]
    var completions: [String: Stamped<CompletionRow>] = [:]
    var notes: [String: Stamped<NoteRow>] = [:]
    var clock = Date(timeIntervalSince1970: 1_000_000)
    var failing = false
    var onPush: (@MainActor () -> Void)?

    func tick() -> Date { clock = clock.addingTimeInterval(1); return clock }

    func pull(since: Date?) async throws -> PullResult {
        if failing { throw URLError(.notConnectedToInternet) }
        let after = since ?? .distantPast
        let t = tasks.values.filter { $0.serverAt > after }
        let c = completions.values.filter { $0.serverAt > after }
        let n = notes.values.filter { $0.serverAt > after }
        let cursor = (t.map(\.serverAt) + c.map(\.serverAt) + n.map(\.serverAt)).max()
        return PullResult(tasks: t.map(\.row), completions: c.map(\.row), notes: n.map(\.row), cursor: cursor)
    }

    func push(tasks: [TaskRow], completions: [CompletionRow], notes: [NoteRow]) async throws {
        if failing { throw URLError(.notConnectedToInternet) }
        if let onPush { await onPush() }
        for r in tasks { self.tasks[r.id] = .init(row: r, serverAt: tick()) }
        for r in completions { self.completions["\(r.taskId)|\(r.day)"] = .init(row: r, serverAt: tick()) }
        for r in notes { self.notes[r.day] = .init(row: r, serverAt: tick()) }
    }
}

@MainActor
struct SyncEngineTests {
    let a: TaskStore, b: TaskStore
    let server = FakeBackend()
    let engineA: SyncEngine, engineB: SyncEngine
    let today = day(2026, 12, 11)

    init() throws {
        a = try TaskStore.inMemory(); b = try TaskStore.inMemory()
        let defaults = UserDefaults(suiteName: "SyncEngineTests-\(UUID())")!
        engineA = SyncEngine(store: a, backend: server, cursorKey: "a", defaults: defaults)
        engineB = SyncEngine(store: b, backend: server, cursorKey: "b", defaults: defaults)
    }

    func add(_ s: TaskStore, _ title: String) -> TaskItem {
        s.add(title: title, day: today, minutes: 540, isImportant: true, repeatRule: .daily,
              reminder: .atTime, icon: "📚", color: .pink, duration: 30)!
    }

    @Test func taskReachesSecondMac() async throws {
        let t = add(a, "Kitob")
        try await engineA.syncOnce()
        #expect(try await engineB.syncOnce())
        let got = try #require(b.task(id: t.id))
        #expect(got.title == "Kitob" && got.day == today && got.icon == "📚" && got.color == .pink)
        #expect(got.minutes == 540 && got.repeatRule == .daily && got.duration == 30 && got.isImportant)
        #expect(got.dirty == false && t.dirty == false)
    }

    @Test func completionToggleConverges() async throws {
        let t = add(a, "Dori")
        a.toggle(t, on: today)
        try await engineA.syncOnce(); try await engineB.syncOnce()
        let tb = try #require(b.task(id: t.id))
        #expect(b.isDone(tb, on: today))
        b.toggle(tb, on: today)
        try await engineB.syncOnce(); try await engineA.syncOnce()
        #expect(!a.isDone(t, on: today) && !b.isDone(tb, on: today))
        #expect(a.allCompletions().count == 1 && b.allCompletions().count == 1)
    }

    @Test func deleteVersusEditNewestWins() async throws {
        let t = add(a, "Eski")
        try await engineA.syncOnce(); try await engineB.syncOnce()
        let tb = try #require(b.task(id: t.id))
        a.delete(t); t.updatedAt = Date(timeIntervalSinceNow: -60)   // A deleted earlier, offline
        tb.title = "Yangi"; b.update(tb)                            // B edited later
        try await engineA.syncOnce(); try await engineB.syncOnce(); try await engineA.syncOnce()
        #expect(a.task(id: t.id)?.title == "Yangi" && b.task(id: t.id)?.title == "Yangi")

        tb.title = "Yana"; b.update(tb); tb.updatedAt = Date(timeIntervalSinceNow: -60)
        let ta = try #require(a.task(id: t.id)); a.delete(ta)       // now the delete is newer
        try await engineB.syncOnce(); try await engineA.syncOnce(); try await engineB.syncOnce()
        #expect(a.task(id: t.id) == nil && b.task(id: t.id) == nil)
    }

    @Test func noteSyncs() async throws {
        a.setNote("salom", for: today)
        try await engineA.syncOnce(); try await engineB.syncOnce()
        #expect(b.note(for: today) == "salom")
        b.setNote("salom dunyo", for: today)
        try await engineB.syncOnce(); try await engineA.syncOnce()
        #expect(a.note(for: today) == "salom dunyo")
    }

    @Test func editDuringPushStaysDirty() async throws {
        let t = add(a, "Hisobot")
        server.onPush = { t.title = "Hisobot 2"; t.updatedAt = Date(timeIntervalSinceNow: 1) }
        try await engineA.syncOnce()
        #expect(t.dirty)
    }

    @Test func offlineThrowsAndKeepsDirty() async throws {
        let t = add(a, "Non")
        server.failing = true
        await #expect(throws: (any Error).self) { try await engineA.syncOnce() }
        #expect(t.dirty)
        server.failing = false
        try await engineA.syncOnce()
        #expect(!t.dirty)
    }

    @Test func legacyRecordGetsARealTimestamp() async throws {
        let t = add(a, "Eski")
        t.updatedAt = .distantPast
        try await engineA.syncOnce()
        let sent = try #require(server.tasks[t.id]?.row)
        #expect(sent.clientUpdatedAt > Date(timeIntervalSinceNow: -60))
    }

    @Test func markAllDirtyResendsEverything() async throws {
        let t = add(a, "Kitob")
        a.setNote("salom", for: today)
        try await engineA.syncOnce()
        server.tasks = [:]; server.notes = [:]
        engineA.markAllDirty()
        try await engineA.syncOnce()
        #expect(server.tasks[t.id] != nil && server.notes.count == 1)
    }

    @Test func firstSyncMergesTheSameDaysNote() async throws {
        a.setNote("A yozuvi", for: today)
        try await engineA.syncOnce()
        b.setNote("B yozuvi", for: today)
        b.allNotes().forEach { $0.updatedAt = .distantPast }     // written before sync existed
        try await engineB.syncOnce(); try await engineA.syncOnce()
        for s in [a, b] {
            #expect(s.note(for: today).contains("A yozuvi") && s.note(for: today).contains("B yozuvi"))
        }
    }
}
