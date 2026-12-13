#if DEBUG
import SwiftUI
import ToDoCore
import ToDoCloud

/// Debug-only: `ToDo --snapshot <path.png>` renders the main window with demo
/// data from an in-memory store into a PNG and quits. Used to check the UI without
/// screen-recording permission. Never touches the real data.
enum DebugSnapshot {
    static var outputPath: String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    static func demoModel() -> AppModel {
        let store = try! TaskStore.inMemory()
        let cal = Calendar.uz
        let today = cal.startOfDay(for: .now)
        func d(_ offset: Int) -> Date { cal.date(byAdding: .day, value: offset, to: today)! }
        let items: [(String, Int?, Bool, Bool)] = [
            ("Ertalabki mashq", 7 * 60 + 30, false, false),
            ("Dori ichish", 8 * 60, false, true),
            ("Hisobotni yuborish", 14 * 60, true, false),
            ("Do'konga borish", 18 * 60, false, false),
            ("Kechqurun kitob o'qish", 21 * 60, false, false),
        ]
        for (title, minutes, important, done) in items {
            let t = store.add(title: title, day: today, minutes: minutes, isImportant: important,
                              repeatRule: .none, reminder: .atTime)!
            if done { store.toggle(t, on: today) }
        }
        for off in [2, 5, 8, 12] {
            store.add(title: "Reja", day: d(off), minutes: nil, isImportant: false, repeatRule: .none, reminder: .off)
        }
        let past = store.add(title: "Tugagan", day: d(-3), minutes: nil, isImportant: false, repeatRule: .none, reminder: .off)!
        store.toggle(past, on: d(-3))
        store.setNote("Hisobotda 3-bo'limni qayta ko'rib chiqish kerak.\nDo'kondan olish: non, sut, tuxum, olma.", for: today)
        return AppModel(store: store)
    }

    @MainActor
    static func render(to path: String) {
        let model = demoModel()
        model.remindersBlocked = CommandLine.arguments.contains("--blocked")
        let sync = SyncCoordinator(account: AccountService(config: nil), model: model)
        let args = CommandLine.arguments
        // `--account <state>`: render Settings › Hisob instead (unavailable, out, code, in, error).
        let view: AnyView
        if let i = args.firstIndex(of: "--account"), i + 1 < args.count {
            let a = AccountService(config: CloudConfig(url: URL(string: "https://example.supabase.co")!,
                                                       publishableKey: "k"), storageKey: "todo.auth.snapshot")
            switch args[i + 1] {
            case "unavailable": a.debugShow(.unavailable)
            case "code": a.debugShow(.codeSent(email: "ali@example.com"))
            case "error": a.debugShow(.codeSent(email: "ali@example.com"), error: "Kod noto'g'ri yoki eskirgan")
            case "in": a.debugShow(.signedIn(email: "ali@example.com"))
            default: a.debugShow(.signedOut)
            }
            let s = SyncCoordinator(account: a, model: model)
            view = AnyView(SettingsView(startPage: .account).environment(AppSettings()).environment(s)
                .frame(width: 460, height: 640))
        } else if args.contains("--sticker-snapshot") {
            // The desktop sticker on its own, with demo tasks, on a soft studio background.
            view = AnyView(StickerView().environment(AppSettings()).environment(model)
                .frame(width: DesktopSticker.size.width, height: DesktopSticker.size.height)
                .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
                .padding(40))
            let r = ImageRenderer(content: view); r.scale = 2
            if let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) { try? png.write(to: URL(fileURLWithPath: path)) }
            exit(0)
        } else {
            view = AnyView(RootView().environment(model).environment(AppSettings()).environment(sync)
                .frame(width: 1280, height: 820))
        }
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        if let img = renderer.nsImage, let tiff = img.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
        exit(0)
    }
}

/// Debug-only: `ToDo --demo --window-shot <path.png> [--open-settings]` saves the live main window
/// (real AppKit drawing, text fields included) a moment after launch, then quits. README screenshots.
enum WindowShot {
    @MainActor
    static func scheduleIfAsked() {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: "--window-shot"), i + 1 < a.count else { return }
        let path = a[i + 1]
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            let wins = a.contains("--open-appearance") ? NSApp.windows.filter { Int($0.frame.width) == 460 } : NSApp.windows.filter { $0.frame.width >= 1000 }
            if let w = wins.first, !w.isVisible { w.orderFrontRegardless(); try? await Task.sleep(for: .seconds(1)) }
            guard let w = wins.first, let frameView = w.contentView?.superview else {
                try? "no window: \(NSApp.windows.map { "\($0.title) \($0.frame)" })".write(toFile: path + ".err", atomically: true, encoding: .utf8)
                exit(1)
            }
            let rect = frameView.bounds
            guard let rep = frameView.bitmapImageRepForCachingDisplay(in: rect) else { exit(1) }
            frameView.cacheDisplay(in: rect, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            exit(0)
        }
    }
}
#endif
