import Foundation
import SwiftData

/// Keeps one Mac's store in step with the server: pull newer rows first, then push local changes.
/// When the same record changed in two places, the copy with the later `updatedAt` wins.
@MainActor
public final class SyncEngine {
    let store: TaskStore
    let backend: SyncBackend
    let cursorKey: String
    let defaults: UserDefaults
    var calendar: Calendar { store.calendar }

    public init(store: TaskStore, backend: SyncBackend, cursorKey: String, defaults: UserDefaults = .standard) {
        self.store = store; self.backend = backend; self.cursorKey = cursorKey; self.defaults = defaults
    }

    var cursor: Date? {
        get { defaults.object(forKey: cursorKey) as? Date }
        set { defaults.set(newValue, forKey: cursorKey) }
    }

    /// Send everything on this Mac again, e.g. the first time a (different) account signs in.
    public func markAllDirty() {
        store.allTasksIncludingDeleted().forEach { $0.dirty = true }
        store.allCompletions().forEach { $0.dirty = true }
        store.allNotes().forEach { $0.dirty = true }
        try? store.context.save()
    }

    /// Forget the pull position, e.g. after signing in to another account.
    public func resetCursor() { defaults.removeObject(forKey: cursorKey) }

    /// One pull + push round. Returns true when local data changed, so the caller can refresh.
    @discardableResult
    public func syncOnce() async throws -> Bool {
        let changed = try await pull()
        try await push()
        return changed
    }

    private func pull() async throws -> Bool {
        let result = try await backend.pull(since: cursor)
        var changed = false

        let tasks = Dictionary(store.allTasksIncludingDeleted().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for row in result.tasks {
            if let local = tasks[row.id] {
                guard row.clientUpdatedAt > local.updatedAt else { continue }
                row.apply(to: local, calendar: calendar)
            } else {
                let t = TaskItem(title: row.title, day: .now, minutes: nil, isImportant: false,
                                 repeatRule: .none, reminder: .off, calendar: calendar)
                t.id = row.id
                row.apply(to: t, calendar: calendar)
                store.context.insert(t)
            }
            changed = true
        }

        var completions: [String: Completion] = [:]
        for c in store.allCompletions() { completions["\(c.taskID)|\(DayKey.string(c.day, calendar: calendar))"] = c }
        for row in result.completions {
            guard let d = DayKey.date(row.day, calendar: calendar) else { continue }
            let c: Completion
            if let local = completions["\(row.taskId)|\(row.day)"] {
                guard row.clientUpdatedAt > local.updatedAt else { continue }
                c = local
            } else {
                c = Completion(taskID: row.taskId, day: d)
                store.context.insert(c)
                completions["\(row.taskId)|\(row.day)"] = c
            }
            c.done = row.done; c.updatedAt = row.clientUpdatedAt; c.dirty = false
            changed = true
        }

        var notes: [String: DayNote] = [:]
        for n in store.allNotes() { notes[DayKey.string(n.day, calendar: calendar)] = n }
        for row in result.notes {
            guard let d = DayKey.date(row.day, calendar: calendar) else { continue }
            let n: DayNote
            if let local = notes[row.day] {
                // A note written here before sync existed meets the account's note for the same day:
                // keep both texts instead of letting one replace the other.
                if local.updatedAt == .distantPast, !local.text.isEmpty, local.text != row.text, !row.text.isEmpty {
                    local.text = row.text + "\n\n" + local.text
                    local.updatedAt = .now
                    local.dirty = true
                    changed = true
                    continue
                }
                guard row.clientUpdatedAt > local.updatedAt else { continue }
                n = local
            } else {
                n = DayNote(day: d, text: row.text)
                store.context.insert(n)
                notes[row.day] = n
            }
            n.text = row.text; n.updatedAt = row.clientUpdatedAt; n.dirty = false
            changed = true
        }

        try store.context.save()
        if let c = result.cursor { cursor = c }
        return changed
    }

    private func push() async throws {
        // Records saved before sync existed carry no time yet; give them one so they win over nothing.
        for t in store.allTasksIncludingDeleted() where t.dirty && t.updatedAt == .distantPast { t.updatedAt = .now }
        for c in store.allCompletions() where c.dirty && c.updatedAt == .distantPast { c.updatedAt = .now }
        for n in store.allNotes() where n.dirty && n.updatedAt == .distantPast { n.updatedAt = .now }
        let tasks = store.allTasksIncludingDeleted().filter(\.dirty).map { ($0, $0.updatedAt) }
        let completions = store.allCompletions().filter(\.dirty).map { ($0, $0.updatedAt) }
        let notes = store.allNotes().filter(\.dirty).map { ($0, $0.updatedAt) }
        guard !tasks.isEmpty || !completions.isEmpty || !notes.isEmpty else { return }

        try await backend.push(
            tasks: tasks.map { TaskRow($0.0, calendar: calendar) },
            completions: completions.map {
                CompletionRow(taskId: $0.0.taskID, day: DayKey.string($0.0.day, calendar: calendar),
                              done: $0.0.done, clientUpdatedAt: $0.1)
            },
            notes: notes.map {
                NoteRow(day: DayKey.string($0.0.day, calendar: calendar), text: $0.0.text, clientUpdatedAt: $0.1)
            })

        // Only what is unchanged since the snapshot is now on the server.
        for (t, at) in tasks where t.updatedAt == at { t.dirty = false }
        for (c, at) in completions where c.updatedAt == at { c.dirty = false }
        for (n, at) in notes where n.updatedAt == at { n.dirty = false }
        try store.context.save()
    }
}
