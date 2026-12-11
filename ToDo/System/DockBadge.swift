import AppKit

/// Number of today's unfinished tasks on the Dock icon; nothing when zero.
enum DockBadge {
    @MainActor
    static func update(count: Int) {
        NSApp?.dockTile.badgeLabel = count > 0 ? "\(count)" : nil
    }
}
