import SwiftUI
import KunlarimCore

struct AddTaskField: View {
    var onSubmit: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.primary)
            TextField("", text: $text, prompt: Text(L("Bu kunga vazifa yozing…")).foregroundStyle(Color(hex: 0xA9A398)))
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink)
                .focused($focused)
                .onSubmit(submit)
            Text("Enter ↵")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.muted)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Theme.chipBg))
                .opacity(text.isEmpty ? 0.6 : 1)
        }
        .padding(.leading, 16).padding(.trailing, 14)
        .frame(height: 50)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .strokeBorder(focused ? Theme.primary : Theme.primary.opacity(0.55), lineWidth: focused ? 2 : 1.5))
        .animation(.easeOut(duration: 0.15), value: focused)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }

    private func submit() {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        onSubmit(t)
        text = ""
    }
}
