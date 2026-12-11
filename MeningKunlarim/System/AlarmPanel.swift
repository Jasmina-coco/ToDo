import AppKit
import SwiftUI
import KunlarimCore

/// While ToDo is in front, macOS shows a reminder only as a short banner. So the app
/// shows its own alarm card over the window instead: Uchqun hops, the sound repeats,
/// and it stays until "Bajarildi", "10 daqiqadan keyin" or "Yopish" is clicked.
@MainActor
enum AlarmPanel {
    private static var panel: FloatingPanel?
    private static var ringer: Task<Void, Never>?

    static func show(title: String, time: String, taskID: UUID, firedAt: Date,
                     sound: ReminderSound, onDone: @escaping () -> Void, onSnooze: @escaping () -> Void) {
        close()
        let size = CGSize(width: 380, height: 330)
        let p = FloatingPanel(size: size) {
            AlarmCard(title: title, time: time,
                      done: { close(); onDone() },
                      snooze: { close(); onSnooze() },
                      dismiss: { close() })
                .frame(width: size.width, height: size.height)
                .preferredColorScheme(.light)
        }
        p.level = .modalPanel
        panel = p
        let parent = NSApp.windows.first { $0.title == "ToDo" } ?? NSApp.keyWindow
        let screen = (parent?.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        let w = parent?.frame ?? screen
        let frame = CGRect(x: w.midX - size.width / 2, y: w.midY - size.height / 2 + 40,
                           width: size.width, height: size.height)
        p.present(at: frame, over: parent)
        // Ring like an alarm: every 3 s for about half a minute, until closed.
        ringer = Task { @MainActor in
            for _ in 0..<10 {
                sound.preview()
                try? await Task.sleep(for: .seconds(3))
                if Task.isCancelled { return }
            }
        }
    }

    static func close() {
        ringer?.cancel(); ringer = nil
        panel?.dismiss(); panel = nil
    }
}

private struct AlarmCard: View {
    let title: String
    let time: String
    let done: () -> Void
    let snooze: () -> Void
    let dismiss: () -> Void
    @State private var ring = false

    var body: some View {
        VStack(spacing: 10) {
            UchqunView(mood: .celebrating, size: 70)
                .offset(y: ring ? -6 : 0)
                .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: ring)
            Text("⏰ " + L("Vaqti keldi!")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.pink)
            Text(time).font(.system(size: 34, weight: .heavy).monospacedDigit()).foregroundStyle(Theme.primaryDark)
            Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(2)
            HStack(spacing: 8) {
                Button(action: done) {
                    Text("✓ " + L("Bajarildi")).font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.primary))
                }
                .buttonStyle(.press)
                .keyboardShortcut(.defaultAction)
                Button(action: snooze) {
                    Text(L("10 daqiqadan keyin")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.softViolet))
                }
                .buttonStyle(.press)
            }
            .padding(.top, 4)
            Button(L("Yopish"), action: dismiss)
                .buttonStyle(.press)
                .font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
                .keyboardShortcut(.cancelAction)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.gaugeTrack, lineWidth: 2))
        .onAppear { ring = true }
    }
}
