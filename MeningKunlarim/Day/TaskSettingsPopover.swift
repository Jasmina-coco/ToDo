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
    @Environment(AppSettings.self) private var settings
    let target: SettingsTarget
    let baseDay: Date
    var onDone: () -> Void

    @State private var title = ""
    @State private var day = Date()
    @State private var pickingDay = false
    @State private var showDayGrid = false
    @State private var hasTime = false
    @State private var hour = 9
    @State private var minute = 0
    @State private var pickingTime = false
    @State private var repeatRule: RepeatRule = .none
    @State private var reminder: ReminderOption = .atTime
    @State private var important = false

    private let cal = Calendar.uz
    /// Quick times: morning, midday, evening.
    private static let presets: [(icon: String, minutes: Int)] = [("🌅", 8 * 60), ("☀️", 13 * 60), ("🌙", 19 * 60)]

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
        VStack(alignment: .leading, spacing: 12) {
            Text(L(isEditing ? "Vazifani tahrirlash" : "Vazifa sozlamalari"))
                .font(.system(size: 15, weight: .semibold))

            TextField(L("Vazifa nomi"), text: $title)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 10).frame(height: 34)
                .background(RoundedRectangle(cornerRadius: 9).fill(Theme.chipBg))

            group(L("Sana")) {
                chip(dayChipTitle(baseDay), on: !pickingDay && cal.isDate(day, inSameDayAs: baseDay)) {
                    pickingDay = false; showDayGrid = false; day = baseDay
                }
                chip(nextDayTitle, on: !pickingDay && cal.isDate(day, inSameDayAs: nextDay)) {
                    pickingDay = false; showDayGrid = false; day = nextDay
                }
                chip("📅 " + (pickingDay ? CalendarGrid.shortDayTitle(day) : L("Boshqa kun")), on: pickingDay || showDayGrid) {
                    showDayGrid.toggle()
                }
            }

            group(L("Vaqt")) {
                ForEach(Self.presets, id: \.minutes) { p in
                    chip("\(p.icon) \(ReminderPlan.timeText(p.minutes))",
                         on: hasTime && !pickingTime && minutes == p.minutes) {
                        setTime(p.minutes); pickingTime = false
                    }
                }
                chip("🕐 " + (hasTime && pickingTime ? ReminderPlan.timeText(minutes) : L("Boshqa vaqt")),
                     on: hasTime && pickingTime) {
                    if !hasTime { setTime(minutes) }
                    pickingTime = true; showDayGrid = false
                }
                chip(L("Vaqtsiz"), on: !hasTime) { hasTime = false; pickingTime = false }
            }
            if hasTime && pickingTime {
                TimeStepper(hour: $hour, minute: $minute)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            group(L("Takrorlash")) {
                chip(L("Takrorlanmasin"), on: repeatRule == .none) { repeatRule = .none }
                chip(L("Har kuni"), on: repeatRule == .daily) { repeatRule = .daily }
                chip(L("Har hafta"), on: repeatRule == .weekly) { repeatRule = .weekly }
            }

            VStack(alignment: .leading, spacing: 6) {
                group(L("Eslatma")) {
                    chip("🔔 " + L("Vaqtida"), on: hasTime && reminder == .atTime) { reminder = .atTime }
                    chip(L("10 daqiqa oldin"), on: hasTime && reminder == .tenMinutesBefore) { reminder = .tenMinutesBefore }
                    chip(L("O'chiq"), on: !hasTime || reminder == .off) { reminder = .off }
                }
                .disabled(!hasTime)
                .opacity(hasTime ? 1 : 0.45)
                Text(reminderSummary)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(hasTime && reminder != .off ? Theme.primaryDark : Theme.muted)
            }

            Toggle(isOn: $important) {
                Text(L("Muhim")).font(.system(size: 13, weight: .medium))
            }
            .toggleStyle(.switch).controlSize(.small).tint(Theme.pink)

            HStack {
                if case .edit(let task) = target {
                    Button(L("O'chirish"), role: .destructive) { model.delete(task); onDone() }
                        .buttonStyle(.plain).foregroundStyle(Theme.importantText)
                        .font(.system(size: 13, weight: .medium))
                } else {
                    Button(L("Bekor qilish")) { onDone() }
                        .buttonStyle(.plain).foregroundStyle(Theme.muted)
                        .font(.system(size: 13, weight: .medium))
                }
                Spacer()
                Button(action: save) {
                    Text(L(isEditing ? "Saqlash" : "Qo'shish"))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.primary))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .frame(width: 434)
            if showDayGrid {
                // A small month calendar beside the settings: click a day and it closes.
                MiniMonthPicker(selection: $day) {
                    pickingDay = !cal.isDate(day, inSameDayAs: baseDay) && !cal.isDate(day, inSameDayAs: nextDay)
                    showDayGrid = false
                }
                .padding(.top, 70)
                .transition(.opacity.combined(with: .move(edge: .leading)))
            }
        }
        .padding(18)
        .foregroundStyle(Theme.ink)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .presentationBackground(.white)
        .animation(.easeOut(duration: 0.15), value: pickingTime)
        .animation(.easeOut(duration: 0.15), value: showDayGrid)
        .onAppear(perform: load)
        .onExitCommand { onDone() }
    }

    // MARK: State

    private var isEditing: Bool { if case .edit = target { return true } else { return false } }
    private var nextDay: Date { cal.date(byAdding: .day, value: 1, to: baseDay)! }
    private var nextDayTitle: String { cal.isDateInToday(baseDay) ? L("Ertaga") : dayChipTitle(nextDay) }
    private var minutes: Int { hour * 60 + minute }
    private func setTime(_ m: Int) { hasTime = true; hour = m / 60; minute = m % 60 }

    private func dayChipTitle(_ d: Date) -> String {
        let short = CalendarGrid.shortDayTitle(d)
        return cal.isDateInToday(d) ? "\(L("Bugun")) · \(short)" : short
    }

    /// When the reminder will show, e.g. "🔔 11-dekabr · 08:50".
    private var reminderSummary: String {
        guard hasTime else { return L("Eslatma uchun vaqt tanlang") }
        guard reminder != .off else { return "🔕 " + L("O'chiq") }
        var at = minutes - (reminder == .tenMinutesBefore ? 10 : 0)
        var d = day
        if at < 0 { at += 24 * 60; d = cal.date(byAdding: .day, value: -1, to: day)! }
        if repeatRule == .none,
           let fire = cal.date(bySettingHour: at / 60, minute: at % 60, second: 0, of: d), fire <= .now {
            return "⚠️ " + L("Bu vaqt o'tib ketgan — eslatma chiqmaydi")
        }
        return "🔔 \(CalendarGrid.dayTitle(d)) · \(ReminderPlan.timeText(at))"
    }

    private func load() {
        switch target {
        case .new(let t):
            title = t; day = baseDay; hasTime = false; hour = 9; minute = 0
            reminder = settings.defaultReminder
        case .edit(let task):
            title = task.title; day = task.day
            pickingDay = !cal.isDate(task.day, inSameDayAs: baseDay)
                && !cal.isDate(task.day, inSameDayAs: nextDay)
            hasTime = task.minutes != nil
            let m = task.minutes ?? 9 * 60
            hour = m / 60; minute = m % 60
            pickingTime = hasTime && !Self.presets.contains { $0.minutes == m }
            repeatRule = task.repeatRule
            reminder = task.reminder == .off && !hasTime ? settings.defaultReminder : task.reminder
            important = task.isImportant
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
            task.title = t; task.day = cal.startOfDay(for: day); task.minutes = m; task.isImportant = important
            task.repeatRule = repeatRule; task.reminder = rem
            model.update(task)
        }
        onDone()
    }

    // MARK: Building blocks

    private func group<Content: View>(_ label: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.muted)
            HStack(spacing: 6) { content() }
        }
    }

    private func chip(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13, weight: on ? .semibold : .medium))
                .foregroundStyle(on ? Theme.primary : Theme.ink)
                .lineLimit(1).fixedSize()
                .padding(.horizontal, 11).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 9).fill(on ? Theme.softViolet : Theme.chipBg))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(on ? Theme.primary.opacity(0.35) : .clear))
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: on)
    }
}
