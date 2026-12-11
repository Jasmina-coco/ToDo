import SwiftUI
import SwiftData
import KunlarimCore
import UserNotifications

@main
struct MeningKunlarimApp: App {
    let container: ModelContainer
    @State private var model: AppModel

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
        #if DEBUG
        // `--demo`: in-memory demo data, never touches the real store or notifications.
        if CommandLine.arguments.contains("--demo") { model = DebugSnapshot.demoModel(); demo = true }
        #endif
        Self.wireSystem(model, notifications: !demo)
        _model = State(initialValue: model)
    }

    /// Connects data changes to reminders and the Dock badge.
    private static func wireSystem(_ model: AppModel, notifications: Bool) {
        let refreshBadge = { DockBadge.update(count: model.store.remainingToday()) }
        model.onChange = refreshBadge
        if notifications {
            let service = NotificationService.shared
            model.onTaskSaved = { t in
                if model.store.needsReminder(t) { service.sync(t) } else { service.remove(id: t.id) }
            }
            model.onTaskDeleted = { service.remove(id: $0) }
        }
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.dayChanged() }
        }
    }

    var body: some Scene {
        // A single main window: it always opens at launch and reopens from the Dock.
        Window("Mening kunlarim", id: "main") {
            RootView()
                .environment(model)
                .preferredColorScheme(.light)
                .modelContainer(container)
                .task { await launchSetup() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    // Re-check after the user may have changed it in System Settings.
                    guard model.onTaskSaved != nil else { return }
                    Task { model.remindersBlocked = !(await NotificationService.shared.isAllowed()) }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 820)
    }

    private func launchSetup() async {
        DockBadge.update(count: model.store.remainingToday())
        guard model.onTaskSaved != nil else { return }  // demo mode
        model.remindersBlocked = !(await NotificationService.shared.requestAuthorization())
        NotificationService.shared.resyncAll(model.store.allTasks().filter(model.store.needsReminder))
        #if DEBUG
        // `--test-reminder`: schedule one real notification 1 minute ahead for an
        // in-memory task. Checks the notification path without touching real data.
        if CommandLine.arguments.contains("--test-reminder"), let store = try? TaskStore.inMemory() {
            let cal = Calendar.uz
            let at = cal.date(byAdding: .minute, value: 1, to: .now)!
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
