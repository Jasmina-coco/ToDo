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

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(CalendarGrid.dayTitle(model.selectedDay))
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.ink)
            Spacer()
        }
        .padding(.horizontal, 40)
        .padding(.top, 44)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
