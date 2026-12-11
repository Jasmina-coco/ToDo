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
    @State private var settings: SettingsTarget?

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            DayHeader()
            AddTaskField { title in settings = .new(title) }
                .popover(item: $settings, arrowEdge: .bottom) { target in
                    TaskSettingsPopover(target: target, baseDay: model.selectedDay) { settings = nil }
                        .environment(model)
                        .environment(appSettings)
                }
            TaskListView(onEdit: { settings = .edit($0) })
            NotebookView(day: model.selectedDay)
        }
        #if DEBUG
        // `--popover <title>`: open the task settings at launch (UI checks).
        .onAppear {
            let a = CommandLine.arguments
            if let i = a.firstIndex(of: "--popover"), i + 1 < a.count { settings = .new(a[i + 1]) }
        }
        #endif
        .padding(.horizontal, 40)
        .padding(.top, 44)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
