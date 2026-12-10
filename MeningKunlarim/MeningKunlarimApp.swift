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
        _model = State(initialValue: AppModel(store: TaskStore(context: container.mainContext)))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .modelContainer(container)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 820)
    }
}
