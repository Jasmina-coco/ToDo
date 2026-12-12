import SwiftUI
import ToDoCore
import ToDoCloud

/// Settings › Hisob: sign in with a code sent by email, see sync status, sign out.
struct AccountPage: View {
    @Environment(SyncCoordinator.self) private var sync
    @State private var email = ""
    @State private var code = ""
    @State private var confirmSignOut = false
    @FocusState private var focus: Field?
    enum Field { case email, code }

    private var account: AccountService { sync.account }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch account.state {
            case .unavailable: unavailable
            case .signedOut: signIn
            case .codeSent(let address): enterCode(address)
            case .signedIn(let address): signedIn(address)
            }
            if let key = account.errorKey {
                Label(L(key), systemImage: "exclamationmark.circle.fill")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.pink)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: account.state)
        .animation(.easeOut(duration: 0.2), value: account.errorKey)
    }

    private var unavailable: some View {
        card {
            Text("☁️").font(.system(size: 30))
            Text(L("Bulut sozlanmagan")).font(.system(size: 16, weight: .bold))
            Text(L("Supabase loyihasi hali ulanmagan. ToDo faqat shu Mac'da ishlayveradi."))
                .font(.system(size: 13)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var signIn: some View {
        card {
            Text(L("Boshqa Mac'larda ham ishlatish uchun emailingiz bilan kiring. Parol kerak emas — emailga 6 xonali kod keladi."))
                .font(.system(size: 13)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            field(L("Email manzilingiz"), text: $email, field: .email)
                .textContentType(.emailAddress)
                .onSubmit(send)
            primary(L("Kod yuborish"), enabled: !email.isEmpty, action: send)
        }
        .onAppear { focus = .email }
    }

    private func enterCode(_ address: String) -> some View {
        card {
            Text("✉️").font(.system(size: 30))
            Text(L("Kod {email} manziliga yuborildi").replacingOccurrences(of: "{email}", with: address))
                .font(.system(size: 14, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
            field(L("6 xonali kod"), text: $code, field: .code)
                .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                .textContentType(.oneTimeCode)
                .onChange(of: code) { _, new in
                    let digits = String(new.filter(\.isNumber).prefix(6))
                    if digits != new { code = digits }
                    if digits.count == 6 { verify() }
                }
                .onSubmit(verify)
            primary(L("Kirish"), enabled: code.count == 6, action: verify)
            HStack {
                link(L("Boshqa email")) { code = ""; account.startOver() }
                Spacer()
                link(L("Kodni qayta yuborish")) { Task { await account.sendCode(to: address) } }
            }
        }
        .onAppear { focus = .code }
    }

    private func signedIn(_ address: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            card {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill").font(.system(size: 34))
                        .foregroundStyle(Theme.primary)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(address).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                        statusLine
                    }
                }
                Text(L("Vazifalar, belgilar va kun daftari hisobingizdagi barcha Mac'larda bir xil bo'ladi."))
                    .font(.system(size: 12)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                primary(L("Hozir sinxronlash"), enabled: !sync.running) { sync.syncNow() }
            }
            Button { confirmSignOut = true } label: {
                Text(L("Chiqish")).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.pink)
                    .frame(maxWidth: .infinity).frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white))
            }
            .buttonStyle(.press)
            .confirmationDialog(L("Hisobdan chiqilsinmi?"), isPresented: $confirmSignOut) {
                Button(L("Chiqish"), role: .destructive) {
                    Task { await account.signOut(); sync.signedOut(); email = ""; code = "" }
                }
                Button(L("Bekor qilish"), role: .cancel) {}
            } message: {
                Text(L("Vazifalar shu Mac'da qoladi, faqat sinxronlash to'xtaydi."))
            }
        }
    }

    private var statusLine: some View {
        TimelineView(.periodic(from: .now, by: 30)) { _ in
            Group {
                if sync.running {
                    Label(L("Sinxronlanmoqda…"), systemImage: "arrow.triangle.2.circlepath")
                } else if sync.lastError {
                    Label(L(sync.lastErrorIsNetwork ? "Sinxronlanmadi — internetni tekshiring"
                                                    : "Xatolik yuz berdi. Qayta urinib ko'ring"),
                          systemImage: sync.lastErrorIsNetwork ? "wifi.exclamationmark" : "exclamationmark.icloud")
                        .foregroundStyle(Theme.pink)
                } else if let at = sync.lastSync {
                    Label(L("Sinxronlandi") + " · " + Self.relative(at), systemImage: "checkmark.icloud.fill")
                        .foregroundStyle(Color(hex: 0x16A34A))
                } else {
                    Label(L("Hali sinxronlanmagan"), systemImage: "icloud")
                }
            }
            .font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
        }
    }

    static func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: Lang.current.rawValue)
        f.unitsStyle = .full
        return f.localizedString(for: min(date, .now), relativeTo: .now)
    }

    private func send() {
        guard !email.isEmpty, !account.busy else { return }
        Task { await account.sendCode(to: email); if case .codeSent = account.state { code = "" } }
    }

    private func verify() {
        guard code.count == 6, !account.busy else { return }
        Task {
            await account.verify(code: code)
            if case .signedIn = account.state { sync.start(); sync.syncNow() } else { code = "" }
        }
    }

    // MARK: Pieces

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) { content() }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(.white))
    }

    private func field(_ prompt: String, text: Binding<String>, field: Field) -> some View {
        TextField(prompt, text: text)
            .textFieldStyle(.plain)
            .font(.system(size: 15))
            .padding(.horizontal, 14).frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0xF3F1EE)))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(focus == field ? Theme.primary.opacity(0.6) : .clear, lineWidth: 1.5))
            .focused($focus, equals: field)
            .disabled(account.busy)
    }

    private func primary(_ title: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if account.busy { ProgressView().controlSize(.small).tint(.white) }
                Text(title).font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity).frame(height: 44)
            .background(Capsule().fill(LinearGradient(colors: [Theme.primary, Theme.pink],
                                                      startPoint: .leading, endPoint: .trailing)))
            .opacity(enabled && !account.busy ? 1 : 0.5)
        }
        .buttonStyle(.press)
        .disabled(!enabled || account.busy)
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.primary)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .disabled(account.busy)
    }
}
