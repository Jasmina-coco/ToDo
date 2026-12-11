import SwiftUI
import KunlarimCore

/// What the task panel is for: a new task (maybe with a typed title) or an existing one.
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

/// The add / edit card that opens in its own floating panel, half outside the app window:
/// a coloured header with the task's icon and name, ready-made suggestions, then
/// day, time, repeat and reminder — all by clicking, nothing to type but the name.
struct TaskSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings
    let target: SettingsTarget
    let baseDay: Date
    var onDone: () -> Void

    @State private var title = ""
    @State private var icon = "✨"
    @State private var iconTouched = false
    @State private var color: TaskColor = .violet
    @State private var choosingIcon = false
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
    @FocusState private var titleFocused: Bool

    private let cal = Calendar.uz
    /// Quick times: morning, midday, evening.
    private static let presets: [(icon: String, minutes: Int)] = [("🌅", 8 * 60), ("☀️", 13 * 60), ("🌙", 19 * 60)]

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if choosingIcon { iconAndColor.transition(.opacity.combined(with: .move(edge: .top))) }
                    if !isEditing && title.trimmingCharacters(in: .whitespaces).isEmpty { suggestions }
                    settingsBlock
                }
                .padding(.horizontal, 22).padding(.top, 18).padding(.bottom, 12)
            }
            .scrollIndicators(.never)
            footer
        }
        .frame(width: 460)
        .background(RoundedRectangle(cornerRadius: 22).fill(.white))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.black.opacity(0.06)))
        .foregroundStyle(Theme.ink)
        .environment(\.colorScheme, .light)
        .animation(.spring(duration: 0.3, bounce: 0.2), value: choosingIcon)
        .animation(.easeOut(duration: 0.15), value: pickingTime)
        .animation(.easeOut(duration: 0.18), value: showDayGrid)
        .animation(.easeOut(duration: 0.18), value: title.isEmpty)
        .onAppear(perform: load)
        .onExitCommand { onDone() }
        .onChange(of: title) { _, t in
            // Guess an icon from the name until the user picks one ("dori" → 💊).
            guard !iconTouched else { return }
            icon = IconGuess.icon(for: t)
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button(action: onDone) {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(.white.opacity(0.25)))
                }
                .buttonStyle(.press)
                .keyboardShortcut(.cancelAction)
                .help(L("Yopish"))
                Spacer()
                Text(L(isEditing ? "Vazifani tahrirlash" : "Yangi vazifa"))
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
            }
            HStack(spacing: 16) {
                Button { choosingIcon.toggle() } label: {
                    Text(icon).font(.system(size: 34))
                        .frame(width: 72, height: 72)
                        .background(Circle().fill(.white))
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "pencil").font(.system(size: 10, weight: .bold))
                                .foregroundStyle(color.strong)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(.white).shadow(color: .black.opacity(0.15), radius: 2))
                        }
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                }
                .buttonStyle(.press)
                .help(L("Ikonka"))

                VStack(alignment: .leading, spacing: 4) {
                    TextField("", text: $title,
                              prompt: Text(L("Vazifa nomi")).foregroundStyle(.white.opacity(0.6)))
                        .textFieldStyle(.plain)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .focused($titleFocused)
                        .onSubmit(save)
                    Rectangle().fill(.white.opacity(0.55)).frame(height: 2)
                }
            }
        }
        .padding(.horizontal, 22).padding(.top, 18).padding(.bottom, 24)
        .background(LinearGradient(colors: [color.strong, color.strong.mix(with: Theme.pink, by: 0.45)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .animation(.easeOut(duration: 0.25), value: color)
    }

    private var iconAndColor: some View {
        VStack(alignment: .leading, spacing: 12) {
            group(L("Ikonka")) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(36), spacing: 6), count: 8), spacing: 6) {
                    ForEach(IconGuess.choices, id: \.self) { e in
                        Button { icon = e; iconTouched = true } label: {
                            Text(e).font(.system(size: 18)).frame(width: 36, height: 36)
                                .background(Circle().fill(e == icon ? color.fill : Theme.chipBg))
                                .overlay(Circle().strokeBorder(e == icon ? color.strong : .clear, lineWidth: 2))
                        }
                        .buttonStyle(.press)
                    }
                }
            }
            group(L("Rang")) {
                HStack(spacing: 10) {
                    ForEach(TaskColor.allCases, id: \.self) { c in
                        Button { color = c } label: {
                            Circle().fill(c.strong).frame(width: 24, height: 24)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 2.5).opacity(c == color ? 1 : 0))
                                .overlay(Circle().strokeBorder(c.strong, lineWidth: 1.5).padding(-3).opacity(c == color ? 1 : 0))
                        }
                        .buttonStyle(.press)
                    }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.windowBg))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line))
    }

    private var suggestions: some View {
        group(L("Takliflar — bir bosishda tayyor")) {
            VStack(spacing: 0) {
                ForEach(Array(Suggestion.all.enumerated()), id: \.element.id) { i, s in
                    SuggestionRow(s: s) { apply(s) }
                    if i < Suggestion.all.count - 1 { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 56) }
                }
            }
            .background(RoundedRectangle(cornerRadius: 14).fill(.white))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line))
        }
    }

    private var settingsBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            group(L("Sana")) {
                HStack(spacing: 6) {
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
            }
            if showDayGrid {
                MiniMonthPicker(selection: $day) {
                    pickingDay = !cal.isDate(day, inSameDayAs: baseDay) && !cal.isDate(day, inSameDayAs: nextDay)
                    showDayGrid = false
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            group(L("Vaqt")) {
                HStack(spacing: 6) {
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
                }
                chip(L("Vaqtsiz"), on: !hasTime) { hasTime = false; pickingTime = false }
            }
            if hasTime && pickingTime {
                TimeStepper(hour: $hour, minute: $minute)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            group(L("Takrorlash")) {
                HStack(spacing: 6) {
                    chip(L("Takrorlanmasin"), on: repeatRule == .none) { repeatRule = .none }
                    chip(L("Har kuni"), on: repeatRule == .daily) { repeatRule = .daily }
                    chip(L("Har hafta"), on: repeatRule == .weekly) { repeatRule = .weekly }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                group(L("Eslatma")) {
                    HStack(spacing: 6) {
                        chip("🔔 " + L("Vaqtida"), on: hasTime && reminder == .atTime) { reminder = .atTime }
                        chip(L("10 daqiqa oldin"), on: hasTime && reminder == .tenMinutesBefore) { reminder = .tenMinutesBefore }
                        chip(L("O'chiq"), on: !hasTime || reminder == .off) { reminder = .off }
                    }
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
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if case .edit(let task) = target {
                Button(L("O'chirish"), role: .destructive) { model.delete(task); onDone() }
                    .buttonStyle(.press).foregroundStyle(Theme.importantText)
                    .font(.system(size: 13, weight: .semibold))
            }
            Button(action: save) {
                Text(L(isEditing ? "Saqlash" : "Qo'shish"))
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 46)
                    .background(RoundedRectangle(cornerRadius: 14).fill(color.strong))
                    .shadow(color: color.strong.opacity(0.35), radius: 8, y: 4)
            }
            .buttonStyle(.press)
            .keyboardShortcut(.defaultAction)
            .disabled(trimmedTitle.isEmpty)
            .opacity(trimmedTitle.isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, 22).padding(.vertical, 16)
        .background(.white)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    // MARK: State

    private var isEditing: Bool { if case .edit = target { return true } else { return false } }
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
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

    /// A suggestion fills in everything at once; the user can still change any of it.
    private func apply(_ s: Suggestion) {
        title = s.title()
        icon = s.icon; iconTouched = true; color = s.color
        if let m = s.minutes { setTime(m); pickingTime = !Self.presets.contains { $0.minutes == m } } else { hasTime = false }
        repeatRule = s.repeatRule
        reminder = s.reminder == .off ? .off : settings.defaultReminder
    }

    private func load() {
        switch target {
        case .new(let t):
            title = t; day = baseDay; hasTime = false; hour = 9; minute = 0
            reminder = settings.defaultReminder
            icon = IconGuess.icon(for: t)
            titleFocused = true
        case .edit(let task):
            title = task.title; day = task.day
            icon = task.icon; iconTouched = true; color = task.color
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
        guard !trimmedTitle.isEmpty else { return }
        let m: Int? = hasTime ? minutes : nil
        let rem: ReminderOption = hasTime ? reminder : .off
        switch target {
        case .new:
            if model.add(title: title, day: day, minutes: m, isImportant: important,
                         repeatRule: repeatRule, reminder: rem, icon: icon, color: color) != nil {
                if !cal.isDate(day, inSameDayAs: model.selectedDay) { model.select(day) }
            }
        case .edit(let task):
            task.title = trimmedTitle; task.day = cal.startOfDay(for: day); task.minutes = m; task.isImportant = important
            task.repeatRule = repeatRule; task.reminder = rem
            task.icon = icon; task.color = color
            model.update(task)
        }
        onDone()
    }

    // MARK: Building blocks

    private func group<Content: View>(_ label: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
            content()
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
        .buttonStyle(.press)
        .animation(.easeOut(duration: 0.12), value: on)
    }
}

/// One ready-made task in the suggestions list; highlights under the pointer.
private struct SuggestionRow: View {
    let s: Suggestion
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(s.icon).font(.system(size: 18))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(s.color.fill))
                VStack(alignment: .leading, spacing: 2) {
                    Text(detail).font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.muted)
                    Text(s.title()).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Image(systemName: "plus.circle.fill").font(.system(size: 17))
                    .foregroundStyle(Theme.primary).opacity(hovering ? 1 : 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(hovering ? Theme.softViolet.opacity(0.6) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }

    private var detail: String {
        var parts: [String] = []
        if let m = s.minutes { parts.append(ReminderPlan.timeText(m)) }
        if let d = s.duration { parts.append(d >= 60 ? "\(d / 60) \(L("soat"))" : "\(d) \(L("daq"))") }
        if s.repeatRule == .daily { parts.append(L("Har kuni")) }
        return parts.joined(separator: " · ")
    }
}
