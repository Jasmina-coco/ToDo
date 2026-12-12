import SwiftUI
import ToDoCore
import ToDoCloud

/// Shown over the main window when ToDo opens and nobody is signed in:
/// sign in by email, or go on without an account (then it does not come back; Settings › Hisob still works).
struct WelcomeView: View {
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            Theme.windowBg.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 18) {
                Image("Logo")
                    .resizable().scaledToFit()
                    .frame(width: 76, height: 76)
                    .shadow(color: Theme.primary.opacity(0.25), radius: 12, y: 6)
                VStack(spacing: 6) {
                    Text(L("ToDo'ga xush kelibsiz"))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                    Text(L("Vazifalaringiz boshqa Mac'larda ham bo'lishi uchun emailingiz bilan kiring."))
                        .font(.system(size: 14)).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                AccountPage()
                VStack(spacing: 4) {
                    Button(action: onSkip) {
                        Text(L("Hisobsiz davom etish"))
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.primary)
                    }
                    .buttonStyle(.plain)
                    .pointerStyle(.link)
                    Text(L("Keyinroq Sozlamalar → Hisob bo'limidan kirishingiz mumkin."))
                        .font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
            }
            .padding(28)
            .frame(width: 440)
            .background(RoundedRectangle(cornerRadius: 26).fill(Color(hex: 0xF7F5F2)))
            .shadow(color: .black.opacity(0.12), radius: 30, y: 12)
        }
    }
}
