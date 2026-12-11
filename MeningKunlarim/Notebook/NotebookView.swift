import SwiftUI
import KunlarimCore

/// Free-form ruled notebook page for the selected day. Saves 0.6 s after the last
/// keystroke, and immediately when the day changes or the view goes away.
struct NotebookView: View {
    @Environment(AppModel.self) private var model
    let day: Date

    @State private var text = ""
    @State private var loadedDay: Date?
    @State private var saveTask: Task<Void, Never>?

    private let lineHeight: CGFloat = 32
    private let fontSize: CGFloat = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(L("Kun daftari")).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                Text(L("Xohlaganingizcha yozing · avtomatik saqlanadi"))
                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
            }

            ZStack(alignment: .topLeading) {
                RuledPaper(lineHeight: lineHeight, firstLine: 14 + lineHeight)
                TextEditor(text: $text)
                    .font(.system(size: fontSize))
                    .foregroundStyle(Theme.ink)
                    .lineSpacing(lineHeight - NSFont.systemFont(ofSize: fontSize).boundingRectForFont.height)
                    .scrollContentBackground(.hidden)
                    .background(.clear)
                    .padding(.leading, 52).padding(.trailing, 18)
                    .padding(.top, 14 + lineHeight - 23)
                    .onChange(of: text) { _, _ in scheduleSave() }
            }
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.paperBorder))
            .hoverCard(lift: false)
            .frame(minHeight: 160, maxHeight: .infinity)
        }
        .onAppear { load(day) }
        .onChange(of: day) { old, new in
            saveNow(for: old)
            load(new)
        }
        .onDisappear { saveNow(for: loadedDay) }
    }

    private func load(_ d: Date) {
        saveTask?.cancel()
        loadedDay = d
        text = model.note(for: d)
    }

    private func scheduleSave() {
        guard let d = loadedDay, text != model.note(for: d) else { return }
        saveTask?.cancel()
        let snapshot = text
        saveTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            model.setNote(snapshot, for: d)
        }
    }

    private func saveNow(for d: Date?) {
        saveTask?.cancel()
        guard let d, text != model.note(for: d) else { return }
        model.setNote(text, for: d)
    }
}

/// Horizontal ruled lines plus a pink margin line, like a school notebook.
struct RuledPaper: View {
    let lineHeight: CGFloat
    let firstLine: CGFloat

    var body: some View {
        Canvas { ctx, size in
            var y = firstLine
            while y < size.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(Theme.paperLine))
                y += lineHeight
            }
            ctx.fill(Path(CGRect(x: 40, y: 0, width: 1.5, height: size.height)), with: .color(Theme.margin))
        }
        .allowsHitTesting(false)
    }
}
