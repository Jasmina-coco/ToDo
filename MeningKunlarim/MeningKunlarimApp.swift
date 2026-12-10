import SwiftUI
import SwiftData
import KunlarimCore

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
        #if DEBUG
        // `--demo`: in-memory demo data, never touches the real store.
        if CommandLine.arguments.contains("--demo") { model = DebugSnapshot.demoModel() }
        #endif
        _model = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.light)
                .modelContainer(container)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 820)
    }
}
