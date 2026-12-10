import SwiftUI
import KunlarimCore

struct SidebarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let summary = model.monthSummary(model.shownMonth)

        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(Theme.primary)
                    .frame(width: 30, height: 30)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white))
                Text("Mening kunlarim")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.ink)
            }

            CalendarCard()

            Button { model.goToday() } label: {
                Text("Bugunga qaytish")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.primary)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.softViolet))
            }
            .buttonStyle(.plain)
            .keyboardShortcut("t", modifiers: .command)

            HStack(spacing: 16) {
                legend(Theme.primary, "Vazifa bor")
                legend(Theme.allDone, "Hammasi bajarilgan")
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Shu oy").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
                Text("\(summary.days) kun belgilangan").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("\(summary.tasks) ta vazifa · \(summary.done) tasi bajarildi")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()

            Spacer(minLength: 0)

            Label("Ma'lumotlar faqat shu Mac'da saqlanadi", systemImage: "lock")
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 16)
        .padding(.top, 44)
        .padding(.bottom, 20)
        .frame(width: 340)
        .frame(maxHeight: .infinity)
        .background(Theme.sidebar)
        .overlay(alignment: .trailing) { Rectangle().fill(Theme.line).frame(width: 1) }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 12)).foregroundStyle(Theme.muted)
        }
    }
}
