import SwiftUI
import ToDoCore

struct SidebarView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var appSettings
    @Environment(SyncCoordinator.self) private var sync

    private var signedIn: Bool {
        if case .signedIn = sync.account.state { return true }
        return false
    }

    var body: some View {
        let summary = model.monthSummary(model.shownMonth)

        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                Image("Logo")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .shadow(color: Theme.primary.opacity(0.25), radius: 3, y: 1.5)
                Text("ToDo")  // the app name is the same in every language
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button { SettingsPanel.toggle(settings: appSettings, sync: sync) } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Theme.surface))
                        .overlay(Circle().strokeBorder(Theme.line))
                }
                .buttonStyle(.press)
                .help(L("Sozlamalar"))
                .keyboardShortcut(",", modifiers: .command)
            }

            CalendarCard()

            Button { model.goToday() } label: {
                Text(L("Bugunga qaytish"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.primary)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.softViolet))
            }
            .buttonStyle(.press)
            .keyboardShortcut("t", modifiers: .command)

            HStack(spacing: 16) {
                legend(Theme.primary, L("Vazifa bor"))
                legend(Theme.allDone, L("Hammasi bajarilgan"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(L("Shu oy")).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
                Text("\(summary.days) \(L("kun belgilangan"))").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("\(summary.tasks) \(L("ta vazifa")) · \(summary.done) \(L("tasi bajarildi"))")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            .hoverCard()

            Spacer(minLength: 0)

            if model.remindersBlocked {
                notice(icon: "bell.slash", title: L("Eslatmalar o'chiq"),
                       text: L("Vazifa vaqti kelganda xabar chiqishi uchun Mac sozlamalarida ruxsat bering."))
            } else if model.remindersTemporary {
                notice(icon: "bell.badge", title: L("Eslatma yo'qolib qolmasin"),
                       text: L("Mac sozlamalarida \"Doimiy\" (Persistent) uslubini tanlang — eslatma siz yopmaguningizcha turadi."))
            }

            Label(L(signedIn ? "Ma'lumotlar shu Mac'da va hisobingizda saqlanadi" : "Ma'lumotlar faqat shu Mac'da saqlanadi"),
                  systemImage: signedIn ? "checkmark.icloud" : "lock")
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

    private func notice(icon: String, title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.importantText)
            Text(text)
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button(L("Sozlamalarni ochish")) { NSWorkspace.shared.open(NotificationService.settingsURL) }
                .buttonStyle(.press)
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.primary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.importantBg.opacity(0.6)))
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 12)).foregroundStyle(Theme.muted)
        }
    }
}
