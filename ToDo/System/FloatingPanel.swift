import AppKit
import SwiftUI

/// A borderless panel that floats over the app window and may hang past its edge,
/// like a card pulled out of the app. It takes the keyboard so its text field works,
/// slides in, and moves together with the main window.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init<Content: View>(size: CGSize, @ViewBuilder content: () -> Content) {
        super.init(contentRect: CGRect(origin: .zero, size: size),
                   styleMask: [.borderless, .fullSizeContentView],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        isMovableByWindowBackground = true
        hidesOnDeactivate = false
        animationBehavior = .none
        let host = NSHostingView(rootView: content())
        host.sizingOptions = []
        host.frame = CGRect(origin: .zero, size: size)
        contentView = host
    }

    /// Shows the panel at `frame`, sliding up a little and fading in.
    func present(at frame: CGRect, over parent: NSWindow?) {
        let start = frame.offsetBy(dx: 0, dy: -24)
        setFrame(start, display: false)
        alphaValue = 0
        parent?.addChildWindow(self, ordered: .above)
        makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.26
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1.0)
            animator().setFrame(frame, display: true)
            animator().alphaValue = 1
        }
    }

    /// Fades out and closes.
    func dismiss() {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            animator().alphaValue = 0
            animator().setFrame(frame.offsetBy(dx: 0, dy: -14), display: true)
        }, completionHandler: { [weak self] in
            guard let self else { return }
            MainActor.assumeIsolated {
                self.parent?.removeChildWindow(self)
                self.orderOut(nil)
            }
        })
    }

    override func cancelOperation(_ sender: Any?) { dismiss() }
}

/// Opens the add / edit task card in a floating panel beside the main window.
@MainActor
enum TaskPanel {
    private static var panel: FloatingPanel?

    static func show(_ target: SettingsTarget, baseDay: Date, model: AppModel, settings: AppSettings) {
        panel?.dismiss()
        SettingsPanel.close()
        let size = CGSize(width: 460, height: 700)
        let p = FloatingPanel(size: size) {
            TaskSheet(target: target, baseDay: baseDay) { close() }
            .environment(model)
            .environment(settings)
            .preferredColorScheme(.light)
            .frame(width: size.width, height: size.height)
        }
        panel = p
        let parent = NSApp.windows.first { $0.identifier?.rawValue == "main" || $0.title == "ToDo" } ?? NSApp.keyWindow
        p.present(at: frame(for: size, beside: parent), over: parent)
    }

    static func close() { panel?.dismiss(); panel = nil }

    /// Right part of the window, a little past its right edge, kept on screen.
    private static func frame(for size: CGSize, beside window: NSWindow?) -> CGRect {
        let screen = (window?.screen ?? NSScreen.main)?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        guard let w = window?.frame else {
            return CGRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2,
                          width: size.width, height: size.height)
        }
        var x = w.maxX - size.width + 70
        var y = w.maxY - 150 - size.height
        x = min(max(x, screen.minX + 8), screen.maxX - size.width - 8)
        y = min(max(y, screen.minY + 8), screen.maxY - size.height - 8)
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }
}

/// Settings in the same floating card, hanging past the window's left edge by the gear.
@MainActor
enum SettingsPanel {
    private static var panel: FloatingPanel?

    static func toggle(settings: AppSettings, sync: SyncCoordinator) {
        if panel != nil { close(); return }
        TaskPanel.close()
        let size = CGSize(width: 460, height: 640)
        let p = FloatingPanel(size: size) {
            SettingsView(onClose: { close() })
                .environment(settings)
                .environment(sync)
                .preferredColorScheme(.light)
                .frame(width: size.width, height: size.height)
        }
        panel = p
        let parent = NSApp.windows.first { $0.title == "ToDo" } ?? NSApp.keyWindow
        let screen = (parent?.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        var frame = CGRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2,
                           width: size.width, height: size.height)
        if let w = parent?.frame {
            frame.origin.x = min(max(w.minX + 220, screen.minX + 8), screen.maxX - size.width - 8)
            frame.origin.y = min(max(w.maxY - 70 - size.height, screen.minY + 8), screen.maxY - size.height - 8)
        }
        p.present(at: frame, over: parent)
    }

    static func close() { panel?.dismiss(); panel = nil }
}
