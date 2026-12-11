import SwiftUI
import KunlarimCore

struct RootView: View {
    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
            DayView()
        }
        .background(Theme.windowBg)
        .ignoresSafeArea()
        .frame(minWidth: 1100, minHeight: 720)
    }
}

/// Right-hand side: the selected day. Filled in by the Day/ and Notebook/ views.
struct DayView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var appSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            DayHeader()
            AddTaskField { title in open(.new(title)) }
            TaskListView(onEdit: { open(.edit($0)) })
            NotebookView(day: model.selectedDay)
        }
        #if DEBUG
        // `--popover <title>`: open the task settings at launch (UI checks).
        .onAppear {
            let a = CommandLine.arguments
            if a.contains("--alarm") {  // show the in-app alarm card (UI check)
                AlarmPanel.show(title: "⏰ Hisobotni yuborish", time: "14:00", taskID: UUID(), firedAt: .now,
                                sound: .silent, onDone: {}, onSnooze: {})
            }
            if let i = a.firstIndex(of: "--popover"), i + 1 < a.count {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(600))
                    open(.new(a[i + 1]))
                }
            }
        }
        #endif
        .padding(.horizontal, 40)
        .padding(.top, 44)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The task card opens in its own floating panel, half outside the window.
    private func open(_ target: SettingsTarget) {
        TaskPanel.show(target, baseDay: model.selectedDay, model: model, settings: appSettings)
    }
}
