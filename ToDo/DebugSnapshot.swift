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
#endif
