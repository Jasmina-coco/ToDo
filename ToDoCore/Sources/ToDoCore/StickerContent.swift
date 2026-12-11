import Foundation

/// What the desktop sticker shows for a day: open tasks first (in time order), then done
/// ones, cut to `limit` lines; `more` counts the rest.
public struct StickerContent {
    public struct Item: Identifiable, Equatable {
        public let id: UUID
        public let title: String
        public let icon: String
        public let done: Bool
    }
    public let items: [Item]
    public let more: Int

    @MainActor
    public static func make(_ tasks: [TaskItem], isDone: (TaskItem) -> Bool, limit: Int) -> StickerContent {
        let marked = tasks.map { ($0, isDone($0)) }
        let ordered = marked.filter { !$0.1 } + marked.filter { $0.1 }
        let shown = ordered.prefix(max(0, limit)).map { Item(id: $0.0.id, title: $0.0.title, icon: $0.0.icon, done: $0.1) }
        return StickerContent(items: shown, more: ordered.count - shown.count)
    }
}
