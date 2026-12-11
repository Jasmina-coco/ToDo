import Foundation
import Supabase
import ToDoCore

/// A row as the server returns it: the synced fields plus the server's own `updated_at`.
struct Stamped<Row: Decodable>: Decodable {
    let row: Row
    let updatedAt: Date
    enum Keys: String, CodingKey { case updatedAt = "updated_at" }
    init(from decoder: Decoder) throws {
        row = try Row(from: decoder)
        updatedAt = try decoder.container(keyedBy: Keys.self).decode(Date.self, forKey: .updatedAt)
    }
}

/// Talks to the three tables of supabase/schema.sql. Row-level security limits every query to the
/// signed-in user, so no user id is sent.
public final class SupabaseBackend: SyncBackend {
    let client: SupabaseClient
    static let page = 1000
    /// Re-read a few seconds before the cursor so rows committed late are not missed; re-reading is harmless.
    static let overlap: TimeInterval = 5

    public init(client: SupabaseClient) { self.client = client }

    public func pull(since: Date?) async throws -> PullResult {
        let from = since.map { $0.addingTimeInterval(-Self.overlap) }
        let t: [Stamped<TaskRow>] = try await all("tasks", after: from)
        let c: [Stamped<CompletionRow>] = try await all("completions", after: from)
        let n: [Stamped<NoteRow>] = try await all("notes", after: from)
        let cursor = (t.map(\.updatedAt) + c.map(\.updatedAt) + n.map(\.updatedAt)).max() ?? since
        return PullResult(tasks: t.map(\.row), completions: c.map(\.row), notes: n.map(\.row), cursor: cursor)
    }

    /// Every row of a table changed after `after`, oldest first, a page at a time.
    private func all<Row: Decodable>(_ table: String, after: Date?) async throws -> [Stamped<Row>] {
        var out: [Stamped<Row>] = []
        var last = after
        while true {
            var q = client.from(table).select()
            if let last { q = q.gt("updated_at", value: last.ISO8601Format(.iso8601.time(includingFractionalSeconds: true))) }
            let rows: [Stamped<Row>] = try await q.order("updated_at").limit(Self.page).execute().value
            out += rows
            guard rows.count == Self.page, let newest = rows.last?.updatedAt else { return out }
            last = newest
        }
    }

    public func push(tasks: [TaskRow], completions: [CompletionRow], notes: [NoteRow]) async throws {
        if !tasks.isEmpty { try await client.from("tasks").upsert(tasks, onConflict: "id").execute() }
        if !completions.isEmpty {
            try await client.from("completions").upsert(completions, onConflict: "user_id,task_id,day").execute()
        }
        if !notes.isEmpty { try await client.from("notes").upsert(notes, onConflict: "user_id,day").execute() }
    }
}
