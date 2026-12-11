import AppKit
import SwiftUI
import KunlarimCore

/// Today's tasks as a sticky note on the desktop. It lives in its own borderless panel:
/// under all windows (like desktop icons) or above them, on every Space. Ticking a box
/// marks the task done; drag the paper to move it (the place is remembered).
@MainActor
enum DesktopSticker {
    private static var panel: NSPanel?
    /// Opens the main window (set once the window has appeared, so it works after it closed).
    static var openMain: (() -> Void)?

    static func apply(settings: AppSettings, model: AppModel) {
        guard settings.stickerOn else { panel?.orderOut(nil); panel = nil; return }
        let p = panel ?? make(settings: settings, model: model)
        panel = p
        p.level = settings.stickerOnTop
            ? .floating
            : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        p.orderFrontRegardless()
    }

    private static func make(settings: AppSettings, model: AppModel) -> NSPanel {
        let size = CGSize(width: 320, height: 360)
        let p = StickerPanel(contentRect: CGRect(origin: .zero, size: size),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.isMovableByWindowBackground = true
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: StickerView()
            .environment(settings)
            .environment(model)
            .preferredColorScheme(.light))
        host.frame = CGRect(origin: .zero, size: size)
        p.contentView = host
        if !p.setFrameUsingName("ToDoSticker") {
            let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
            p.setFrameOrigin(CGPoint(x: screen.maxX - size.width - 30, y: screen.maxY - size.height - 20))
        }
        p.setFrameAutosaveName("ToDoSticker")
        return p
    }
}

private final class StickerPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// The paper itself: handwritten "ToDo", square boxes, today's date at the bottom.
struct StickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings
    private static let hand = "Noteworthy"
    private let ink = Color(hex: 0x241B4B)

    var body: some View {
        _ = settings.lang  // re-draw labels when the language changes
        let today = Calendar.uz.startOfDay(for: .now)
        let content = StickerContent.make(model.tasks(on: today), isDone: { model.isDone($0, on: today) }, limit: 6)

        return VStack(alignment: .leading, spacing: 10) {
            Button { DesktopSticker.openMain?() } label: {
                VStack(spacing: 0) {
                    Text("ToDo").font(.custom(Self.hand, size: 34).bold()).foregroundStyle(ink)
                    Capsule().fill(ink).frame(width: 96, height: 2.5).rotationEffect(.degrees(-1.5))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.press)
            .help(L("ToDo'ni ochish"))

            if content.items.isEmpty {
                Text(L("Bugun bo'sh kun") + " ✨")
                    .font(.custom(Self.hand, size: 20)).foregroundStyle(ink.opacity(0.75))
                    .frame(maxWidth: .infinity).padding(.top, 24)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(content.items) { item in StickerRow(item: item, ink: ink, hand: Self.hand) }
                    if content.more > 0 {
                        Text("+ \(content.more) \(L("yana"))")
                            .font(.custom(Self.hand, size: 15)).foregroundStyle(ink.opacity(0.7))
                            .padding(.leading, 34)
                    }
                }
            }
            Spacer(minLength: 0)
            Text(CalendarGrid.dayTitle(today) + ", " + CalendarGrid.weekdayName(today).lowercased())
                .font(.custom(Self.hand, size: 13)).foregroundStyle(ink.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 22).padding(.top, 16).padding(.bottom, 14)
        .frame(width: 280, height: 320)
        .background(
            LinearGradient(colors: settings.stickerColor.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay(LinearGradient(colors: [.white.opacity(0.18), .clear], startPoint: .top, endPoint: .center))
        )
        // A lifted bottom-right corner, like a real sticky note.
        .clipShape(UnevenRoundedRectangle(bottomTrailingRadius: 26))
        .shadow(color: .black.opacity(0.22), radius: 10, x: 2, y: 8)
        .rotationEffect(.degrees(-1))
        .frame(width: 320, height: 360)
        .animation(.easeOut(duration: 0.2), value: content.items)
    }
}

private struct StickerRow: View {
    @Environment(AppModel.self) private var model
    let item: StickerContent.Item
    let ink: Color
    let hand: String
    @State private var hovering = false

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(ink, lineWidth: 2).frame(width: 20, height: 20)
                    if item.done {
                        Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(ink)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                Text(item.title)
                    .font(.custom(hand, size: 20))
                    .foregroundStyle(ink.opacity(item.done ? 0.5 : 1))
                    .strikethrough(item.done, color: ink.opacity(0.6))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(hovering ? 0.22 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .onHover { hovering = $0 }
        .help(item.done ? L("Bajarilmagan deb belgilash") : L("Bajarildi deb belgilash"))
    }

    private func toggle() {
        let today = Calendar.uz.startOfDay(for: .now)
        guard let t = model.store.task(id: item.id) else { return }
        withAnimation(.spring(duration: 0.3, bounce: 0.4)) { model.toggle(t, on: today) }
    }
}
