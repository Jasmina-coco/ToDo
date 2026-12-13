import SwiftUI
import SwiftData
import ToDoCore
import ToDoCloud
import UserNotifications

/// Keeps ToDo running after its window is closed while the desktop sticker is on.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !(UserDefaults.standard.object(forKey: "stickerOn") as? Bool ?? true)
    }
}

@main
struct ToDoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    let container: ModelContainer
    @State private var model: AppModel
    @State private var settings: AppSettings
    @State private var sync: SyncCoordinator

    init() {
        #if DEBUG
        if let path = DebugSnapshot.outputPath { DebugSnapshot.render(to: path) }
        #endif
        let container: ModelContainer
        do {
            container = try ModelContainer(for: Schema(TaskStore.modelTypes))
        } catch {
            fatalError("Ma'lumotlar bazasini ochib bo'lmadi: \(error)")
        }
        self.container = container
        var model = AppModel(store: TaskStore(context: container.mainContext))
        var demo = false
        let config = CloudConfig.load(from: Bundle.main.url(forResource: "Supabase", withExtension: "plist"))
        var account: AccountService?
        var cursorPrefix = "todo.sync.cursor"
        #if DEBUG
        // `--demo`: in-memory demo data, never touches the real store or notifications.
        if CommandLine.arguments.contains("--demo") {
            model = DebugSnapshot.demoModel(); demo = true; account = AccountService(config: nil)
        }
        // `--sync-sandbox`: an empty in-memory store with its own sign-in — acts as a second Mac.
        if CommandLine.arguments.contains("--sync-sandbox"), let store = try? TaskStore.inMemory() {
            model = AppModel(store: store); demo = true
            account = AccountService(config: config, storageKey: "todo.auth.sandbox")
            cursorPrefix = "todo.sync.cursor.sandbox"
        }
        #endif
        let settings = AppSettings()
        let sync = SyncCoordinator(account: account ?? AccountService(config: config), model: model,
                                   cursorPrefix: cursorPrefix)
        Self.wireSystem(model, settings: settings, notifications: !demo, demo: demo)
        Self.wireSync(sync, model: model, notifications: !demo)
        _model = State(initialValue: model)
        _settings = State(initialValue: settings)
        _sync = State(initialValue: sync)
    }

    /// Connects data changes to reminders and the Dock badge.
    private static func wireSystem(_ model: AppModel, settings: AppSettings, notifications: Bool, demo: Bool) {
        let refreshBadge = { DockBadge.update(count: model.store.remainingToday()) }
        model.onChange = refreshBadge
        if notifications {
            let service = NotificationService.shared
            model.onTaskSaved = { t in
                if model.store.needsReminder(t) { service.sync(t) } else { service.remove(id: t.id) }
            }
            model.onTaskDeleted = { service.remove(id: $0) }
            service.sound = settings.sound
            service.onDone = { id, firedAt in
                if let t = model.store.task(id: id) { model.markDone(t, on: firedAt) }
            }
            // Language or sound changed: re-create the reminders so text and sound follow.
            settings.onRemindersChanged = {
                service.sound = settings.sound
                service.registerCategory()
                service.resyncAll(model.store.allTasks().filter(model.store.needsReminder))
            }
        }
        // Day / night look: the saved choice, as soon as the app object exists.
        DispatchQueue.main.async { settings.applyAppearance() }
        // Desktop sticker: show now, and again whenever its settings change.
        if !demo || CommandLine.arguments.contains("--sticker") {
            settings.onStickerChanged = { DesktopSticker.apply(settings: settings, model: model) }
            DispatchQueue.main.async { DesktopSticker.apply(settings: settings, model: model) }
        }
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.dayChanged() }
        }
    }

    /// Local edits start a sync; data from another Mac refreshes reminders.
    private static func wireSync(_ sync: SyncCoordinator, model: AppModel, notifications: Bool) {
        model.onEdited = { sync.changed() }
        sync.onRemoteChange = {
            guard notifications else { return }
            NotificationService.shared.resyncAll(model.store.allTasks().filter(model.store.needsReminder))
        }
        DispatchQueue.main.async { sync.start() }
    }

    var body: some Scene {
        // A single main window: it always opens at launch and reopens from the Dock.
        Window("ToDo", id: "main") {
            RootView()
                .id(settings.lang)  // rebuild every label when the language changes
                .environment(model)
                .environment(settings)
                .environment(sync)
                .modelContainer(container)
                .task { await launchSetup() }
                .onOpenURL { url in
                    // The sign-in link from the email, opened on this Mac.
                    Task {
                        await sync.account.signIn(from: url)
                        if case .signedIn = sync.account.state { sync.start(); sync.syncNow() }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    // Re-check after the user may have changed it in System Settings.
                    guard model.onTaskSaved != nil else { return }
                    Task { await refreshReminderState() }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 820)
        .commands {
            // ⌘, opens the settings card (same floating panel as the task card).
            CommandGroup(replacing: .appSettings) {
                Button(L("Sozlamalar") + "…") { SettingsPanel.toggle(settings: settings, sync: sync) }
                    .keyboardShortcut(",", modifiers: .command)
            }
        }
    }

    private func refreshReminderState() async {
        let service = NotificationService.shared
        model.remindersBlocked = !(await service.isAllowed())
        let style = await service.alertStyle()
        model.remindersTemporary = !model.remindersBlocked && style != .alert
    }

    private func launchSetup() async {
        #if DEBUG
        WindowShot.scheduleIfAsked()
        // `--dark` (with --demo): night look for this run only; the saved choice is untouched.
        if CommandLine.arguments.contains("--dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
        if CommandLine.arguments.contains("--open-appearance") {
            SettingsPanel.toggle(settings: settings, sync: sync, startPage: .appearance)
        }
        #endif
        DockBadge.update(count: model.store.remainingToday())
        guard model.onTaskSaved != nil else { return }  // demo mode
        await NotificationService.shared.requestAuthorization()
        await refreshReminderState()
        NotificationService.shared.resyncAll(model.store.allTasks().filter(model.store.needsReminder))
        #if DEBUG
        // `--test-reminder`: schedule one real notification 1 minute ahead for an
        // in-memory task. Checks the notification path without touching real data.
        if CommandLine.arguments.contains("--test-reminder"), let store = try? TaskStore.inMemory() {
            let cal = Calendar.uz
            let a = CommandLine.arguments
            let lead = a.firstIndex(of: "--test-reminder").flatMap { i in i + 1 < a.count ? Int(a[i + 1]) : nil } ?? 1
            let at = cal.date(byAdding: .minute, value: lead, to: .now)!
            let c = cal.dateComponents([.hour, .minute], from: at)
            if let t = store.add(title: "Eslatma sinovi", day: at, minutes: c.hour! * 60 + c.minute!,
                                 isImportant: false, repeatRule: .none, reminder: .atTime) {
                NotificationService.shared.sync(t)
                let s = await UNUserNotificationCenter.current().notificationSettings()
                let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
                NSLog("TestReminder: auth=%d alert=%d style=%d pending=%d at=%02d:%02d",
                      s.authorizationStatus.rawValue, s.alertSetting.rawValue, s.alertStyle.rawValue,
                      pending.count, c.hour!, c.minute!)
            }
        }
        #endif
    }
}
