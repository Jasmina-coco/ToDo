import SwiftUI
import KunlarimCore

struct TaskListView: View {
    @Environment(AppModel.self) private var model
    var onEdit: (TaskItem) -> Void = { _ in }

    var body: some View {
        let day = model.selectedDay
        let tasks = model.tasks(on: day)

        Group {
            if tasks.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "sun.haze").font(.system(size: 22)).foregroundStyle(Theme.primary.opacity(0.7))
                    Text(L("Bu kunga hali vazifa yo'q")).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
                .card()
                .hoverCard(lift: false)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(tasks.enumerated()), id: \.element.id) { i, task in
                            TaskRow(task: task, day: day, onEdit: onEdit)
                            if i < tasks.count - 1 { Rectangle().fill(Theme.line).frame(height: 1) }
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: CGFloat(tasks.count) * 55)
                .card()
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .hoverCard(lift: false)
            }
        }
        .animation(.easeOut(duration: 0.2), value: tasks.map(\.id))
    }
}

struct TaskRow: View {
    @Environment(AppModel.self) private var model
    let task: TaskItem
    let day: Date
    var onEdit: (TaskItem) -> Void
    @State private var editing = false
    @State private var draft = ""
    @State private var hovering = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        let done = model.isDone(task, on: day)
        HStack(spacing: 14) {
            Button {
                withAnimation(.spring(duration: 0.35, bounce: 0.4)) { model.toggle(task, on: day) }
            } label: {
                ZStack {
                    Circle().fill(task.color.fill).opacity(hovering && !done ? 1 : 0)
                    Circle().strokeBorder(hovering ? task.color.strong : Color(hex: 0xC9C3B8), lineWidth: 1.75)
                        .opacity(done ? 0 : 1)
                    Circle().fill(Theme.primary).scaleEffect(done ? 1 : 0.2).opacity(done ? 1 : 0)
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                        .scaleEffect(done ? 1 : 0.4).opacity(done ? 1 : 0)
                }
                .frame(width: 22, height: 22)
                .overlay(CheckBurst(trigger: done, colors: [task.color.strong, Theme.pink, Theme.allDone]))
                .contentShape(Circle())
            }
            .buttonStyle(.press)
            .help(done ? L("Bajarilmagan deb belgilash") : L("Bajarildi deb belgilash"))

            Text(task.icon)
                .font(.system(size: 15))
                .frame(width: 30, height: 30)
                .background(Circle().fill(task.color.fill))
                .overlay(Circle().strokeBorder(task.color.strong.opacity(hovering ? 0.5 : 0), lineWidth: 1.5))
                .scaleEffect(hovering ? 1.12 : 1)
                .rotationEffect(.degrees(hovering ? -8 : 0))
                .opacity(done ? 0.5 : 1)

            if editing {
                TextField("", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .medium))
                    .focused($fieldFocused)
                    .onSubmit(commit)
                    .onExitCommand { editing = false }
                    .onChange(of: fieldFocused) { _, f in if !f { commit() } }
            } else {
                Text(task.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(done ? Color(hex: 0xB3ADA3) : Theme.ink)
                    .strikethrough(done, color: Color(hex: 0xB3ADA3))
                    .onTapGesture(count: 2) { startEditing() }
            }

            Spacer(minLength: 8)

            if task.repeatRule != .none {
                Image(systemName: "repeat").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                    .help(task.repeatRule == .daily ? L("Har kuni") : L("Har hafta"))
            }
            if task.reminder != .off && task.minutes != nil {
                Image(systemName: "bell").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            if task.isImportant {
                Text(L("Muhim"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.importantText)
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.importantBg))
            }
            if let m = task.minutes {
                Text(ReminderPlan.timeText(m))
                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
            Menu {
                rowMenu
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
                    .frame(width: 22, height: 22)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .opacity(hovering ? 1 : 0)
        }
        .padding(.horizontal, 18)
        .frame(height: 54)
        .background(hovering ? task.color.fill.opacity(0.55) : .white)
        // A coloured edge slides in on the left while the pointer is over the row.
        .overlay(alignment: .leading) {
            Capsule().fill(task.color.strong)
                .frame(width: 4, height: hovering ? 30 : 0)
                .padding(.leading, 5)
        }
        .contentShape(Rectangle())
        .pressFeedback()
        .onHover { hovering = $0 }
        .animation(.spring(duration: 0.28, bounce: 0.35), value: hovering)
        .contextMenu { rowMenu }
    }

    @ViewBuilder
    private var rowMenu: some View {
        Button(L("Sozlamalar…")) { onEdit(task) }
        Button(L("Nomini o'zgartirish")) { startEditing() }
        Button(task.isImportant ? L("Muhim emas") : L("Muhim")) {
            task.isImportant.toggle(); model.update(task)
        }
        Divider()
        Button(L("O'chirish"), role: .destructive) {
            withAnimation { model.delete(task) }
        }
    }

    private func startEditing() {
        draft = task.title
        editing = true
        fieldFocused = true
    }

    private func commit() {
        guard editing else { return }
        editing = false
        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t != task.title else { return }
        task.title = t
        model.update(task)
    }
}
