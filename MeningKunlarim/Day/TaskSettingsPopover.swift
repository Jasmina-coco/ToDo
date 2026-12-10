import SwiftUI
import KunlarimCore

/// What the settings popover is for: a new task (title typed in the add field) or an existing one.
enum SettingsTarget: Identifiable {
    case new(String)
    case edit(TaskItem)
    var id: String {
        switch self {
        case .new(let t): return "new-\(t)"
        case .edit(let task): return task.id.uuidString
        }
    }
}

struct TaskSettingsPopover: View {
    @Environment(AppModel.self) private var model
    let target: SettingsTarget
    let baseDay: Date
    var onDone: () -> Void

    @State private var title = ""
    @State private var day = Date()
    @State private var pickingDay = false
    @State private var hasTime = false
    @State private var time = Date()
    @State private var pickingTime = false
    @State private var repeatRule: RepeatRule = .none
    @State private var reminder: ReminderOption = .atTime
    @State private var important = false

    private let cal = Calendar.uz

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isEditing ? "Vazifani tahrirlash" : "Vazifa sozlamalari")
                .font(.system(size: 15, weight: .semibold))

            TextField("Vazifa nomi", text: $title)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 10).frame(height: 34)
                .background(RoundedRectangle(cornerRadius: 9).fill(Theme.chipBg))

            group("Sana") {
                chip(dayChipTitle(baseDay), on: !pickingDay && cal.isDate(day, inSameDayAs: baseDay)) {
                    pickingDay = false; day = baseDay
                }
                chip(nextDayTitle, on: !pickingDay && cal.isDate(day, inSameDayAs: nextDay)) {
                    pickingDay = false; day = nextDay
                }
                chip(pickingDay ? CalendarGrid.dayTitle(day) : "Boshqa kun…", on: pickingDay) { pickingDay = true }
            }
            if pickingDay {
                DatePicker("", selection: $day, displayedComponents: .date)
                    .datePickerStyle(.field).labelsHidden().fixedSize()
            }

            group("Vaqt") {
                ForEach([7 * 60, 9 * 60], id: \.self) { m in
                    chip(ReminderPlan.timeText(m), on: hasTime && !pickingTime && minutes == m) {
                        hasTime = true; pickingTime = false; time = date(minutes: m)
                    }
                }
                chip(pickingTime ? ReminderPlan.timeText(minutes) : "Boshqa vaqt…", on: hasTime && pickingTime) {
                    hasTime = true; pickingTime = true
                }
                chip("Vaqtsiz", on: !hasTime) { hasTime = false; pickingTime = false }
            }
            if hasTime && pickingTime {
                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.field).labelsHidden().fixedSize()
            }

            group("Takrorlash") {
                chip("Takrorlanmasin", on: repeatRule == .none) { repeatRule = .none }
                chip("Har kuni", on: repeatRule == .daily) { repeatRule = .daily }
                chip("Har hafta", on: repeatRule == .weekly) { repeatRule = .weekly }
            }

            group("Eslatma (o'sha kuni bildirishnoma)") {
                chip("🔔 Vaqtida", on: hasTime && reminder == .atTime) { reminder = .atTime }
                chip("10 daqiqa oldin", on: hasTime && reminder == .tenMinutesBefore) { reminder = .tenMinutesBefore }
                chip("O'chiq", on: !hasTime || reminder == .off) { reminder = .off }
            }
            .disabled(!hasTime)
            .opacity(hasTime ? 1 : 0.45)
            .help(hasTime ? "" : "Eslatma uchun vaqt tanlang")

            Toggle(isOn: $important) {
                Text("Muhim").font(.system(size: 13, weight: .medium))
            }
            .toggleStyle(.switch).controlSize(.small).tint(Theme.pink)

            HStack {
                if case .edit(let task) = target {
                    Button("O'chirish", role: .destructive) { model.delete(task); onDone() }
                        .buttonStyle(.plain).foregroundStyle(Theme.importantText)
                        .font(.system(size: 13, weight: .medium))
                } else {
                    Button("Bekor qilish") { onDone() }
                        .buttonStyle(.plain).foregroundStyle(Theme.muted)
                        .font(.system(size: 13, weight: .medium))
                }
                Spacer()
                Button(action: save) {
                    Text(isEditing ? "Saqlash" : "Qo'shish")
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.primary))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
        .foregroundStyle(Theme.ink)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .presentationBackground(.white)
        .onAppear(perform: load)
        .onExitCommand { onDone() }
    }

    // MARK: State

    private var isEditing: Bool { if case .edit = target { return true } else { return false } }
    private var nextDay: Date { cal.date(byAdding: .day, value: 1, to: baseDay)! }
    private var nextDayTitle: String { cal.isDateInToday(baseDay) ? "Ertaga" : dayChipTitle(nextDay) }
    private var minutes: Int {
        let c = cal.dateComponents([.hour, .minute], from: time)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
    private func date(minutes m: Int) -> Date {
        cal.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: baseDay)!
    }

    private func dayChipTitle(_ d: Date) -> String {
        let day = cal.component(.day, from: d)
        let month = CalendarGrid.dayTitle(d).split(separator: "-").last.map { String($0.prefix(3)) } ?? ""
        return cal.isDateInToday(d) ? "Bugun · \(day)-\(month)" : "\(day)-\(month)"
    }

    private func load() {
        switch target {
        case .new(let t):
            title = t; day = baseDay; hasTime = false; time = date(minutes: 9 * 60)
        case .edit(let task):
            title = task.title; day = task.day
            pickingDay = !cal.isDate(task.day, inSameDayAs: baseDay)
                && !cal.isDate(task.day, inSameDayAs: nextDay)
            hasTime = task.minutes != nil
            time = date(minutes: task.minutes ?? 9 * 60)
            pickingTime = hasTime && ![7 * 60, 9 * 60].contains(task.minutes!)
            repeatRule = task.repeatRule; reminder = task.reminder; important = task.isImportant
        }
    }

    private func save() {
        let m: Int? = hasTime ? minutes : nil
        let rem: ReminderOption = hasTime ? reminder : .off
        switch target {
        case .new:
            if model.add(title: title, day: day, minutes: m, isImportant: important,
                         repeatRule: repeatRule, reminder: rem) != nil {
                if !cal.isDate(day, inSameDayAs: model.selectedDay) { model.select(day) }
            }
        case .edit(let task):
            let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return }
            task.title = t; task.day = day; task.minutes = m; task.isImportant = important
            task.repeatRule = repeatRule; task.reminder = rem
            model.update(task)
        }
        onDone()
    }

    // MARK: Building blocks

    private func group<Content: View>(_ label: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
            HStack(spacing: 8) { content() }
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
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: on)
    }
}
