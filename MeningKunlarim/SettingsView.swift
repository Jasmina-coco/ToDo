import SwiftUI
import UserNotifications
import KunlarimCore

/// App settings (⌘, or the gear in the sidebar): language, reminder sound, default reminder,
/// and whether macOS keeps reminders on screen.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @State private var style: UNAlertStyle?

    var body: some View {
        @Bindable var settings = settings
        VStack(alignment: .leading, spacing: 22) {
            Text(L("Sozlamalar")).font(.system(size: 20, weight: .bold))

            section(L("Til"), icon: "globe") {
                HStack(spacing: 8) {
                    ForEach(Lang.allCases) { lang in
                        chip(lang.nativeName, on: settings.lang == lang) { settings.lang = lang }
                    }
                }
            }

            section(L("Eslatma ovozi"), icon: "speaker.wave.2") {
                VStack(spacing: 6) {
                    ForEach(ReminderSound.allCases) { s in
                        HStack {
                            Image(systemName: settings.sound == s ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(settings.sound == s ? Theme.primary : Theme.muted)
                            Text(s.title).font(.system(size: 13, weight: settings.sound == s ? .semibold : .regular))
                            Spacer()
                            if s != .silent {
                                Button { s.preview() } label: {
                                    Label(L("Eshitib ko'rish"), systemImage: "play.fill")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Theme.primary)
                                }
                                .buttonStyle(.press)
                            }
                        }
                        .padding(.horizontal, 12).frame(height: 34)
                        .background(RoundedRectangle(cornerRadius: 9)
                            .fill(settings.sound == s ? Theme.softViolet : Theme.chipBg))
                        .contentShape(Rectangle())
                        .onTapGesture { settings.sound = s; s.preview() }
                    }
                }
            }

            section(L("Yangi vazifa uchun eslatma"), icon: "bell") {
                HStack(spacing: 8) {
                    chip("🔔 " + L("Vaqtida"), on: settings.defaultReminder == .atTime) { settings.defaultReminder = .atTime }
                    chip(L("10 daqiqa oldin"), on: settings.defaultReminder == .tenMinutesBefore) {
                        settings.defaultReminder = .tenMinutesBefore
                    }
                }
            }

            section(L("Eslatma ko'rinishi"), icon: "rectangle.stack.badge.person.crop") {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("Doimiy — yopmaguningizcha ekranda turadi"))
                        .font(.system(size: 13)).foregroundStyle(Theme.ink)
                    Text(styleText).font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(style == .alert ? Color(hex: 0x15803D) : Theme.importantText)
                    if style != .alert {
                        Button(L("Mac sozlamalarida o'zgartirish")) { NSWorkspace.shared.open(NotificationService.settingsURL) }
                            .buttonStyle(.press)
                            .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.primary)
                    }
                }
            }
        }
        .padding(28)
        .frame(width: 460)
        .foregroundStyle(Theme.ink)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .task { await refreshStyle() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await refreshStyle() }
        }
    }

    private var styleText: String {
        switch style {
        case .alert: return L("Hozir: doimiy ✓")
        case .banner: return L("Hozir: vaqtinchalik banner")
        default: return L("Hozir: o'chiq")
        }
    }

    private func refreshStyle() async {
        style = await NotificationService.shared.alertStyle()
    }

    private func section<C: View>(_ title: String, icon: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
            content()
        }
    }

    private func chip(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13, weight: on ? .semibold : .medium))
                .foregroundStyle(on ? Theme.primary : Theme.ink)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 9).fill(on ? Theme.softViolet : Theme.chipBg))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(on ? Theme.primary.opacity(0.35) : .clear))
        }
        .buttonStyle(.press)
    }
}
