import SwiftUI
import UserNotifications
import ServiceManagement
import ToDoCore
import ToDoCloud

/// Settings card (gear or ⌘,): grouped rows with coloured icons, each opening its own page
/// inside the card — language, reminders and sound, keyboard keys, privacy.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(SyncCoordinator.self) private var sync
    @State private var style: UNAlertStyle?
    @State private var allowed = true
    @State private var page: Page?
    @State private var testSent = false
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    var onClose: () -> Void = {}

    init(startPage: Page? = nil, onClose: @escaping () -> Void = {}) {
        _page = State(initialValue: startPage)
        self.onClose = onClose
    }

    enum Page: Hashable { case account, language, appearance, reminders, sticker, keys, privacy }

    var body: some View {
        VStack(spacing: 0) {
            header
            ZStack {
                if let page {
                    ScrollView { detail(page).padding(20) }
                        .scrollIndicators(.never)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    ScrollView { home.padding(20) }
                        .scrollIndicators(.never)
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.surfaceSoft)
        }
        .frame(width: 460)
        .background(RoundedRectangle(cornerRadius: 22).fill(Theme.surface))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.black.opacity(0.06)))
        .foregroundStyle(Theme.ink)
        .animation(.spring(duration: 0.32, bounce: 0.12), value: page)
        .onExitCommand { if page != nil { page = nil } else { onClose() } }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await refresh() }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            if page != nil {
                circleButton("chevron.left", help: L("Orqaga")) { page = nil }
            } else {
                Image(systemName: "gearshape.fill").font(.system(size: 17)).foregroundStyle(Theme.primary)
                    .frame(width: 34, height: 34).background(Circle().fill(Theme.surface))
            }
            Text(page.map(title) ?? L("Sozlamalar"))
                .font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
                .id(page)
            Spacer()
            circleButton("xmark", help: L("Yopish"), action: onClose)
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 18).frame(height: 70)
        .background(LinearGradient(colors: [Theme.primary, Theme.primary.mix(with: Theme.pink, by: 0.45)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private func circleButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                .frame(width: 34, height: 34).background(Circle().fill(.white.opacity(0.25)))
        }
        .buttonStyle(.press)
        .help(help)
    }

    // MARK: Home

    private var home: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !allowed || style != .alert { reminderBanner }

            group(L("Hisob")) {
                row("person.crop.circle.fill", tint: 0x7C3AED, L("Hisob"), value: accountValue) { page = .account }
            }
            group(L("Umumiy")) {
                row("globe", tint: 0x3B82F6, L("Til"), value: settings.lang.nativeName) { page = .language }
                divider
                row(appearanceSymbol(settings.appearance), tint: 0x6366F1, L("Ko'rinish"),
                    value: settings.appearance.title()) { page = .appearance }
                divider
                row("bell.badge.fill", tint: 0x22C55E, L("Eslatmalar va ovoz"), value: settings.sound.title) { page = .reminders }
                divider
                row("note.text", tint: 0xEC4899, L("Ish stoli stikeri"),
                    value: settings.stickerOn ? L("Yoqilgan") : L("O'chiq")) { page = .sticker }
            }
            group(L("Yordam")) {
                row("keyboard", tint: 0xF59E0B, L("Klaviatura tugmalari"), value: nil) { page = .keys }
            }
            group(L("Ilova haqida")) {
                row("lock.shield.fill", tint: 0xA21CAF, L("Maxfiylik va ruxsatlar"), value: nil) { page = .privacy }
            }

            VStack(spacing: 8) {
                UchqunView(mood: .happy, size: 46)
                Text("ToDo · \(L("Versiya")) \(version)")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
                Text(L(isSignedIn ? "Ma'lumotlar shu Mac'da va hisobingizda saqlanadi" : "Ma'lumotlar faqat shu Mac'da saqlanadi"))
                    .font(.system(size: 11)).foregroundStyle(Theme.muted.opacity(0.8))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
        }
    }

    /// Shown on top when reminders would not stay on screen (or are off).
    private var reminderBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("⏰").font(.system(size: 26))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L(allowed ? "Eslatma yo'qolib qolmasin" : "Eslatmalar o'chiq"))
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    Text(L("Mac sozlamalarida \"Doimiy\" (Persistent) uslubini tanlang — eslatma siz yopmaguningizcha turadi."))
                        .font(.system(size: 12)).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button { NSWorkspace.shared.open(NotificationService.settingsURL) } label: {
                Text(L("Mac sozlamalarida o'zgartirish"))
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.pink)
                    .frame(maxWidth: .infinity).frame(height: 38)
                    .background(Capsule().fill(Theme.surface))
            }
            .buttonStyle(.press)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(LinearGradient(colors: [Theme.pink.opacity(0.85), Theme.primary.opacity(0.8)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
    }

    // MARK: Pages

    private func title(_ p: Page) -> String {
        switch p {
        case .account: return L("Hisob")
        case .language: return L("Til")
        case .appearance: return L("Ko'rinish")
        case .reminders: return L("Eslatmalar va ovoz")
        case .sticker: return L("Ish stoli stikeri")
        case .keys: return L("Klaviatura tugmalari")
        case .privacy: return L("Maxfiylik va ruxsatlar")
        }
    }

    @ViewBuilder
    private func detail(_ p: Page) -> some View {
        switch p {
        case .account: AccountPage()
        case .language: languagePage
        case .appearance: appearancePage
        case .reminders: remindersPage
        case .sticker: stickerPage
        case .keys: keysPage
        case .privacy: privacyPage
        }
    }

    private var languagePage: some View {
        group(L("Ilova tili")) {
            ForEach(Array(Lang.allCases.enumerated()), id: \.element) { i, lang in
                if i > 0 { divider }
                pickRow(flag(lang) + "  " + lang.nativeName, on: settings.lang == lang) { settings.lang = lang }
            }
        }
    }

    private var appearancePage: some View {
        VStack(alignment: .leading, spacing: 10) {
            group(L("Ilova ko'rinishi")) {
                ForEach(Array(AppearanceMode.allCases.enumerated()), id: \.element) { i, mode in
                    if i > 0 { divider }
                    HStack(spacing: 0) {
                        Image(systemName: appearanceSymbol(mode))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(mode == .dark ? Theme.primary : mode == .light ? Theme.allDone : Theme.muted)
                            .frame(width: 30).padding(.leading, 14)
                        pickRow(mode.title(), on: settings.appearance == mode) {
                            withAnimation(.easeInOut(duration: 0.25)) { settings.appearance = mode }
                        }
                    }
                }
            }
            Text(L("Avtomatik: Mac sozlamasiga qarab kun yoki tun bo'ladi."))
                .font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.horizontal, 6)
        }
    }

    private func appearanceSymbol(_ mode: AppearanceMode) -> String {
        switch mode {
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }

    private var remindersPage: some View {
        VStack(alignment: .leading, spacing: 20) {
            group(L("Eslatma ovozi")) {
                ForEach(Array(ReminderSound.allCases.enumerated()), id: \.element) { i, s in
                    if i > 0 { divider }
                    HStack {
                        pickRow(s.title, on: settings.sound == s) { settings.sound = s; s.preview() }
                        if s != .silent {
                            Button { s.preview() } label: {
                                Image(systemName: "play.fill").font(.system(size: 11)).foregroundStyle(Theme.primary)
                                    .frame(width: 30, height: 30).background(Circle().fill(Theme.softViolet))
                            }
                            .buttonStyle(.press)
                            .help(L("Eshitib ko'rish"))
                            .padding(.trailing, 12)
                        }
                    }
                }
            }
            group(L("Yangi vazifa uchun eslatma")) {
                pickRow("🔔 " + L("Vaqtida"), on: settings.defaultReminder == .atTime) { settings.defaultReminder = .atTime }
                divider
                pickRow("⏱ " + L("10 daqiqa oldin"), on: settings.defaultReminder == .tenMinutesBefore) {
                    settings.defaultReminder = .tenMinutesBefore
                }
            }
            group(L("Eslatma ko'rinishi")) {
                HStack {
                    Text(L("Doimiy — yopmaguningizcha ekranda turadi")).font(.system(size: 14))
                    Spacer()
                    Text(styleText).font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(style == .alert ? Theme.okText : Theme.importantText)
                }
                .padding(.horizontal, 16).frame(minHeight: 50)
                divider
                row("gearshape", tint: 0x64748B, L("Mac sozlamalarida o'zgartirish"), value: nil, external: true) {
                    NSWorkspace.shared.open(NotificationService.settingsURL)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Button {
                    NotificationService.shared.sendTest()
                    testSent = true
                } label: {
                    Label(L(testSent ? "5 soniyada keladi…" : "Sinov eslatmasini yuborish"), systemImage: "paperplane.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.primary))
                }
                .buttonStyle(.press)
                Text(L("ToDo oldinda bo'lsa — budilnik oynasi, orqada bo'lsa — Mac eslatmasi chiqadi."))
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
            }
        }
    }

    private var stickerPage: some View {
        @Bindable var settings = settings
        return VStack(alignment: .leading, spacing: 20) {
            StickerPreview(colors: settings.stickerColor.colors)
                .frame(maxWidth: .infinity)
            group(L("Bugungi vazifalar ish stolida, stiker ko'rinishida")) {
                Toggle(isOn: $settings.stickerOn.animation()) {
                    Text(L("Stikerni ko'rsatish")).font(.system(size: 14))
                }
                .toggleStyle(.switch).tint(Theme.primary)
                .padding(.horizontal, 16).frame(minHeight: 50)
            }
            if settings.stickerOn {
                group(L("Joylashuvi")) {
                    pickRow("🖥  " + L("Ish stolida, oynalar ostida"), on: !settings.stickerOnTop) { settings.stickerOnTop = false }
                    divider
                    pickRow("📌  " + L("Hamma oynalar ustida"), on: settings.stickerOnTop) { settings.stickerOnTop = true }
                }
                group(L("Qog'oz rangi")) {
                    HStack(spacing: 14) {
                        ForEach(StickerColor.allCases) { c in
                            Button { settings.stickerColor = c } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(LinearGradient(colors: c.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 44, height: 44)
                                        .overlay(RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(Theme.primaryDark, lineWidth: settings.stickerColor == c ? 2.5 : 0))
                                        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
                                    Text(c.title).font(.system(size: 11, weight: settings.stickerColor == c ? .semibold : .regular))
                                }
                            }
                            .buttonStyle(.press)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(14)
                }
                group(L("Stiker doim ko'rinib turishi uchun")) {
                    Toggle(isOn: $atLogin) {
                        Text(L("Mac yoqilganda ToDo ochilsin")).font(.system(size: 14))
                    }
                    .toggleStyle(.switch).tint(Theme.primary)
                    .padding(.horizontal, 16).frame(minHeight: 50)
                    .onChange(of: atLogin) { _, on in
                        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
                        catch { atLogin = SMAppService.mainApp.status == .enabled }
                    }
                }
                Text(L("Stikerni sichqoncha bilan surib, xohlagan joyga qo'ying. Katakchani bossangiz — vazifa bajarildi."))
                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 6)
            }
        }
    }

    private var keysPage: some View {
        group(L("Tez ishlash uchun")) {
            let keys: [(String, String)] = [
                ("↵ Enter", L("Yozilgan vazifani qo'shish oynasini ochish")),
                ("⌘ ,", L("Sozlamalar")),
                ("Esc", L("Oynani yopish")),
                (L("2× bosish"), L("Vazifa nomini o'zgartirish")),
                (L("O'ng tugma"), L("Vazifa menyusi: tahrirlash, muhim, o'chirish")),
                ("⌘ Q", L("Ilovadan chiqish")),
            ]
            ForEach(Array(keys.enumerated()), id: \.offset) { i, k in
                if i > 0 { divider }
                HStack(spacing: 12) {
                    Text(k.0).font(.system(size: 12, weight: .bold).monospaced()).foregroundStyle(Theme.primaryDark)
                        .padding(.horizontal, 8).frame(minWidth: 70, minHeight: 26)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Theme.softViolet))
                    Text(k.1).font(.system(size: 13))
                    Spacer()
                }
                .padding(.horizontal, 16).frame(minHeight: 48)
            }
        }
    }

    private var privacyPage: some View {
        VStack(alignment: .leading, spacing: 20) {
            group(L("Ma'lumotlaringiz")) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("🔒 " + L("Hammasi faqat shu Mac'da")).font(.system(size: 14, weight: .semibold))
                    Text(L("Vazifalar, daftar va sozlamalar internetga yuborilmaydi. Hisob, login va kuzatuv yo'q."))
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                divider
                row("folder.fill", tint: 0x3B82F6, L("Ma'lumotlar faylini ko'rsatish"), value: nil, external: true) {
                    let url = URL.applicationSupportDirectory.appending(path: "default.store")
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
            group(L("Ruxsatlar")) {
                HStack {
                    Label(L("Bildirishnomalar"), systemImage: "bell.fill").font(.system(size: 14))
                    Spacer()
                    Text(allowed ? L("Ruxsat berilgan ✓") : L("O'chiq"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(allowed ? Theme.okText : Theme.importantText)
                }
                .padding(.horizontal, 16).frame(minHeight: 50)
                divider
                row("gearshape", tint: 0x64748B, L("Mac sozlamalarida o'zgartirish"), value: nil, external: true) {
                    NSWorkspace.shared.open(NotificationService.settingsURL)
                }
            }
        }
    }

    // MARK: Building blocks

    private var isSignedIn: Bool {
        if case .signedIn = sync.account.state { return true }
        return false
    }

    private var accountValue: String {
        switch sync.account.state {
        case .signedIn(let email): return email
        case .unavailable: return L("Bulut sozlanmagan")
        default: return L("Kirilmagan")
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private func flag(_ l: Lang) -> String {
        switch l { case .uz: return "🇺🇿"; case .ru: return "🇷🇺"; case .en: return "🇬🇧" }
    }

    private var styleText: String {
        switch style {
        case .alert: return L("Hozir: doimiy ✓")
        case .banner: return L("Hozir: vaqtinchalik banner")
        default: return L("Hozir: o'chiq")
        }
    }

    private func refresh() async {
        style = await NotificationService.shared.alertStyle()
        allowed = await NotificationService.shared.isAllowed()
    }

    private var divider: some View { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 16) }

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink.opacity(0.8))
                .padding(.leading, 6)
            VStack(spacing: 0) { content() }
                .background(RoundedRectangle(cornerRadius: 16).fill(Theme.surface))
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    /// A settings row: coloured icon, title, current value, chevron (or ↗ for outside links).
    private func row(_ symbol: String, tint: UInt32, _ title: String, value: String?, external: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8).fill(
                        LinearGradient(colors: [Color(hex: tint).mix(with: .white, by: 0.15), Color(hex: tint)],
                                       startPoint: .top, endPoint: .bottom)))
                Text(title).font(.system(size: 14))
                Spacer()
                if let value { Text(value).font(.system(size: 13)).foregroundStyle(Theme.muted) }
                Image(systemName: external ? "arrow.up.right" : "chevron.right")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted.opacity(0.7))
            }
            .padding(.horizontal, 16).frame(minHeight: 50)
        }
        .buttonStyle(RowStyle())
    }

    private func pickRow(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.system(size: 14, weight: on ? .semibold : .regular))
                    .foregroundStyle(on ? Theme.primaryDark : Theme.ink)
                Spacer()
                Image(systemName: "checkmark").font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.primary).opacity(on ? 1 : 0)
                    .scaleEffect(on ? 1 : 0.4)
            }
            .padding(.horizontal, 16).frame(minHeight: 46)
        }
        .buttonStyle(RowStyle())
        .animation(.spring(duration: 0.25, bounce: 0.4), value: on)
    }
}

/// Full-width list rows: tint on hover, a little darker while pressed (no scaling).
private struct RowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { RowBody(configuration: configuration) }
}

private struct RowBody: View {
    let configuration: ButtonStyleConfiguration
    @State private var hovering = false
    var body: some View {
        configuration.label
            .contentShape(Rectangle())
            .background(configuration.isPressed ? Theme.softViolet : (hovering ? Theme.softViolet.opacity(0.5) : .clear))
            .animation(.easeOut(duration: 0.12), value: hovering)
            .onHover { hovering = $0 }
            .pointerStyle(.link)
    }
}

/// Small picture of the sticker in the chosen colour.
private struct StickerPreview: View {
    let colors: [Color]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image("Logo").resizable().interpolation(.high).frame(width: 18, height: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                Text("ToDo").font(.custom("Noteworthy", size: 22).bold())
            }
            .frame(maxWidth: .infinity)
            ForEach(["Kitob o'qish", "Sport", "Xarid"], id: \.self) { t in
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 2).strokeBorder(lineWidth: 1.5).frame(width: 12, height: 12)
                    Text(t).font(.custom("Noteworthy", size: 14))
                }
            }
        }
        .foregroundStyle(Color(hex: 0x241B4B))
        .padding(14)
        .frame(width: 150, height: 150, alignment: .top)
        .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(UnevenRoundedRectangle(bottomTrailingRadius: 16))
        .shadow(color: .black.opacity(0.2), radius: 6, y: 4)
        .rotationEffect(.degrees(-2))
        .animation(.easeOut(duration: 0.25), value: colors)
    }
}
