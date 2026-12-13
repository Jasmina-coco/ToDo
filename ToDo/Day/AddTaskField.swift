import SwiftUI
import ToDoCore

struct AddTaskField: View {
    var onSubmit: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool
    @State private var hovering = false
    @State private var plusHover = false

    var body: some View {
        HStack(spacing: 10) {
            // The plus opens the full task card right away.
            Button { submit(allowEmpty: true) } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(LinearGradient(colors: [Theme.primary, Theme.pink],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .shadow(color: Theme.primary.opacity(plusHover ? 0.55 : 0.35), radius: plusHover ? 8 : 5, y: 2)
                    .rotationEffect(.degrees(plusHover ? 90 : 0))
                    .animation(.spring(duration: 0.35, bounce: 0.4), value: plusHover)
            }
            .buttonStyle(.press)
            .onHover { plusHover = $0 }
            .help(L("Yangi vazifa"))
            TextField("", text: $text, prompt: Text(L("Bu kunga vazifa yozing…")).foregroundStyle(Theme.placeholder))
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink)
                .focused($focused)
                .onSubmit { submit(allowEmpty: false) }
            Text("Enter ↵")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.muted)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Theme.chipBg))
                .opacity(text.isEmpty ? 0.6 : 1)
        }
        .padding(.leading, 10).padding(.trailing, 14)
        .frame(height: 50)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .strokeBorder(focused || hovering ? Theme.primary : Theme.primary.opacity(0.55), lineWidth: focused ? 2 : 1.5))
        .shadow(color: Theme.primary.opacity(focused ? 0.22 : (hovering ? 0.12 : 0)), radius: focused ? 10 : 6, y: 3)
        .animation(.easeOut(duration: 0.15), value: focused)
        .animation(.easeOut(duration: 0.18), value: hovering)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .pointerStyle(.horizontalText)
        .onTapGesture { focused = true }
    }

    private func submit(allowEmpty: Bool) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty || allowEmpty else { return }
        onSubmit(t)
        text = ""
    }
}
