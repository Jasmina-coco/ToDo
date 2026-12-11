import AppKit
import SwiftUI
import KunlarimCore

/// Today's tasks as a sticky note on the desktop. It lives in its own borderless panel,
/// exactly the size of the paper (so it never covers desktop icons around it), on every
/// Space: under windows or above them. Tick a box to finish a task, write a new one at
/// the bottom, drag the paper anywhere (the place is remembered).
@MainActor
enum DesktopSticker {
    static let size = CGSize(width: 280, height: 360)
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

    /// Pointer of the event being handled, in global screen coordinates.
    static func screenPointer() -> CGPoint? { NSApp.currentEvent?.cgEvent?.location }

    static var origin: CGPoint { panel?.frame.origin ?? .zero }

    /// Moves the sticker, keeping at least its title on screen.
    static func move(to origin: CGPoint) {
        guard let p = panel else { return }
        var o = origin
        if let screen = p.screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
            o.x = min(max(o.x, screen.minX - size.width + 60), screen.maxX - 60)
            o.y = min(max(o.y, screen.minY - size.height + 60), screen.maxY - size.height)
        }
        p.setFrameOrigin(o)
    }

    private static func make(settings: AppSettings, model: AppModel) -> NSPanel {
        let p = StickerPanel(contentRect: CGRect(origin: .zero, size: size),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        let host = StickerHostingView(rootView: StickerView()
            .environment(settings)
            .environment(model)
            .preferredColorScheme(.light))
        host.frame = CGRect(origin: .zero, size: size)
        p.contentView = host
        let restored = p.setFrameUsingName("ToDoSticker.v2")
        p.setContentSize(size)  // a saved frame from an older, larger sticker must not win
        p.setFrameAutosaveName("ToDoSticker.v2")
        if !restored {
            let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
            p.setFrameOrigin(CGPoint(x: screen.maxX - size.width - 30, y: screen.maxY - size.height - 20))
        }
        return p
    }
}

/// The sticker answers the very first click even while ToDo is in the background
/// (a tick, the text line, or the start of a drag), instead of swallowing it.
private final class StickerHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Takes the keyboard only while the "new task" line is being typed in, without
/// bringing the ToDo window forward.
private final class StickerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// The paper itself: handwritten "ToDo", square boxes, a line to write a new task,
/// today's date at the bottom.
struct StickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings
    static let hand = "Noteworthy"
    private let ink = Color(hex: 0x241B4B)
    @State private var dragStart: (mouse: CGPoint, origin: CGPoint)?

    var body: some View {
        _ = settings.lang  // re-draw labels when the language changes
        let today = Calendar.uz.startOfDay(for: .now)
        let content = StickerContent.make(model.tasks(on: today), isDone: { model.isDone($0, on: today) }, limit: 6)

        return VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image("Logo")
                        .resizable().interpolation(.high)
                        .frame(width: 30, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(.white.opacity(0.5), lineWidth: 1))
                        .shadow(color: ink.opacity(0.25), radius: 2.5, y: 1.5)
                        .rotationEffect(.degrees(-4))
                    Text("ToDo").font(.custom(Self.hand, size: 34).bold()).foregroundStyle(ink)
                }
                Capsule().fill(ink).frame(width: 136, height: 2.5).rotationEffect(.degrees(-1.5))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(count: 2) { DesktopSticker.openMain?() }
            .help(L("Ikki marta bosing — ToDo ochiladi. Surib joyini o'zgartiring."))

            if content.items.isEmpty {
                Text(L("Bugun bo'sh kun") + " ✨")
                    .font(.custom(Self.hand, size: 19)).foregroundStyle(ink.opacity(0.75))
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(content.items) { item in StickerRow(item: item, ink: ink) }
                    if content.more > 0 {
                        Text("+ \(content.more) \(L("yana"))")
                            .font(.custom(Self.hand, size: 15)).foregroundStyle(ink.opacity(0.7))
                            .padding(.leading, 36)
                    }
                }
            }
            StickerAddLine(ink: ink)
            Spacer(minLength: 0)
            Text(CalendarGrid.dayTitle(today) + ", " + CalendarGrid.weekdayName(today).lowercased())
                .font(.custom(Self.hand, size: 13)).foregroundStyle(ink.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 12)
        .frame(width: DesktopSticker.size.width, height: DesktopSticker.size.height)
        .background(
            LinearGradient(colors: settings.stickerColor.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay(LinearGradient(colors: [.white.opacity(0.18), .clear], startPoint: .top, endPoint: .center))
        )
        // A lifted bottom-right corner, like a real sticky note.
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 3,
                                          bottomTrailingRadius: 24, topTrailingRadius: 3))
        .contentShape(Rectangle())
        // Drag the paper from anywhere that is not a box or the text line. The pointer is
        // read in screen coordinates, so moving the window never feeds back into the drag.
        .gesture(
            DragGesture(minimumDistance: 3)
                .onChanged { _ in
                    guard let p = DesktopSticker.screenPointer() else { return }
                    if dragStart == nil { dragStart = (p, DesktopSticker.origin) }
                    guard let s = dragStart else { return }
                    // Screen y grows downward here, window y upward.
                    DesktopSticker.move(to: CGPoint(x: s.origin.x + p.x - s.mouse.x,
                                                    y: s.origin.y - (p.y - s.mouse.y)))
                }
                .onEnded { _ in dragStart = nil }
        )
        .onHover { inside in if inside { NSCursor.openHand.set() } }
        .animation(.easeOut(duration: 0.2), value: content.items)
    }
}

private struct StickerRow: View {
    @Environment(AppModel.self) private var model
    let item: StickerContent.Item
    let ink: Color
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 12) {
            Button(action: toggle) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(ink, lineWidth: 2).frame(width: 20, height: 20)
                        .background(RoundedRectangle(cornerRadius: 3).fill(.white.opacity(hovering ? 0.35 : 0)))
                    if item.done {
                        Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(ink)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .onHover { hovering = $0 }
            .help(item.done ? L("Bajarilmagan deb belgilash") : L("Bajarildi deb belgilash"))

            Text(item.title)
                .font(.custom(StickerView.hand, size: 19))
                .foregroundStyle(ink.opacity(item.done ? 0.5 : 1))
                .strikethrough(item.done, color: ink.opacity(0.6))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 1)
    }

    private func toggle() {
        let today = Calendar.uz.startOfDay(for: .now)
        guard let t = model.store.task(id: item.id) else { return }
        withAnimation(.spring(duration: 0.3, bounce: 0.4)) { model.toggle(t, on: today) }
    }
}

/// "+ Yangi vazifa": click, type, Enter — the task is added to today. Esc stops.
private struct StickerAddLine: View {
    @Environment(AppModel.self) private var model
    let ink: Color
    @State private var editing = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "plus").font(.system(size: 13, weight: .heavy)).foregroundStyle(ink.opacity(0.7))
                .frame(width: 26, height: 26)
            if editing {
                VStack(spacing: 0) {
                    TextField("", text: $text, prompt: Text(L("Vazifa nomi")).foregroundStyle(ink.opacity(0.45)))
                        .textFieldStyle(.plain)
                        .font(.custom(StickerView.hand, size: 19))
                        .foregroundStyle(ink)
                        .focused($focused)
                        .onSubmit(add)
                        .onExitCommand(perform: stop)
                    Rectangle().fill(ink.opacity(0.5)).frame(height: 1.5)
                }
            } else {
                Button { start() } label: {
                    Text(L("Yangi vazifa")).font(.custom(StickerView.hand, size: 18)).foregroundStyle(ink.opacity(0.6))
                }
                .buttonStyle(.press)
                Spacer(minLength: 0)
            }
        }
        .padding(.top, 2)
        .onChange(of: focused) { _, f in if !f && text.isEmpty { editing = false } }
    }

    private func start() {
        editing = true
        // The panel must hold the keyboard for typing; the ToDo window stays where it is.
        NSApp.windows.first { $0.frame.size == DesktopSticker.size }?.makeKey()
        DispatchQueue.main.async { focused = true }
    }

    private func add() {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { stop(); return }
        withAnimation(.spring(duration: 0.3, bounce: 0.3)) {
            _ = model.add(title: t, day: .now, minutes: nil, isImportant: false, repeatRule: .none, reminder: .off)
        }
        text = ""   // stay in the line for the next one
    }

    private func stop() {
        text = ""
        editing = false
        focused = false
    }
}
