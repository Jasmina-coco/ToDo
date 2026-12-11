import Foundation

/// Picks an emoji for a task from words in its title (Uzbek, Russian, English).
public enum IconGuess {
    static let rules: [(String, [String])] = [
        ("💊", ["dori", "tabletka", "лекарств", "таблет", "pill", "medicine", "vitamin"]),
        ("🏃", ["mashq", "yugur", "sport", "zal", "трениров", "бег", "спорт", "workout", "run", "gym", "exercise"]),
        ("🛒", ["do'kon", "dokon", "xarid", "bozor", "магазин", "купить", "покуп", "shop", "buy", "grocer"]),
        ("📖", ["kitob", "o'qi", "книг", "читать", "book", "read"]),
        ("📞", ["qo'ng'iroq", "qongiroq", "telefon", "позвон", "звонок", "call", "phone"]),
        ("📄", ["hisobot", "hujjat", "отчёт", "отчет", "документ", "report", "document"]),
        ("✉️", ["xat", "pochta", "почт", "письм", "email", "mail"]),
        ("🍳", ["nonushta", "ovqat", "tushlik", "kechki", "завтрак", "обед", "ужин", "еда", "breakfast", "lunch", "dinner", "cook"]),
        ("🧹", ["tozala", "yig'ishtir", "уборк", "убрать", "clean"]),
        ("💼", ["ish", "uchrashuv", "majlis", "встреч", "работ", "meeting", "work"]),
        ("🎬", ["kino", "film", "кино", "фильм", "movie"]),
        ("😴", ["uxla", "dam ol", "сон", "спать", "sleep", "nap"]),
        ("📚", ["dars", "o'qish", "ingliz", "урок", "учеб", "lesson", "study", "homework"]),
        ("🚗", ["mashina", "yo'l", "машин", "дорог", "drive", "car"]),
    ]

    public static func icon(for title: String) -> String {
        let t = title.lowercased()
        let words = t.split { !$0.isLetter && $0 != "'" }.map(String.init)
        // Short keys must start a word ("run" is not in "Kechqurun"); longer ones are stems.
        func hit(_ key: String) -> Bool {
            key.count <= 4 && !key.contains(" ") ? words.contains { $0.hasPrefix(key) } : t.contains(key)
        }
        for (icon, keys) in rules where keys.contains(where: hit) { return icon }
        return "✨"
    }

    /// Icons offered in the task sheet.
    public static let choices = ["✨", "🏃", "💊", "📄", "🛒", "📖", "📞", "✉️", "🍳", "🧹", "💼", "🎬", "😴", "📚", "🚗", "❤️"]
}

/// The selected day as a timeline: untimed tasks apart, timed ones in order,
/// with a gap marker where an hour or more is free.
public struct Timeline: Equatable {
    public enum Entry: Equatable, Hashable {
        case task(UUID)
        case gap(minutes: Int)
    }
    public let untimed: [TaskItem]
    public let entries: [Entry]

    public static let minimumGap = 60

    @MainActor
    public static func make(_ tasks: [TaskItem]) -> Timeline {
        let timed = tasks.filter { $0.minutes != nil }.sorted { $0.minutes! < $1.minutes! }
        var entries: [Entry] = []
        var freeFrom: Int?
        for t in timed {
            let start = t.minutes!
            if let f = freeFrom, start - f >= minimumGap { entries.append(.gap(minutes: start - f)) }
            entries.append(.task(t.id))
            freeFrom = max(freeFrom ?? 0, start + (t.duration ?? 0))
        }
        return Timeline(untimed: tasks.filter { $0.minutes == nil }, entries: entries)
    }

    public static func == (a: Timeline, b: Timeline) -> Bool {
        a.untimed.map(\.id) == b.untimed.map(\.id) && a.entries == b.entries
    }
}

/// Ready-made tasks offered when adding one: one click fills everything in.
public struct Suggestion: Sendable, Identifiable {
    public let key: String
    public let icon: String
    public let color: TaskColor
    public let minutes: Int?
    public let duration: Int?
    public let repeatRule: RepeatRule
    public let reminder: ReminderOption
    public var id: String { key }

    public func title(_ lang: Lang = .current) -> String { L(key, lang) }

    public static let all: [Suggestion] = [
        Suggestion(key: "Ertalabki mashq", icon: "🏃", color: .green, minutes: 7 * 60, duration: 30, repeatRule: .daily, reminder: .atTime),
        Suggestion(key: "Dori ichish", icon: "💊", color: .pink, minutes: 8 * 60, duration: nil, repeatRule: .daily, reminder: .atTime),
        Suggestion(key: "Nonushta", icon: "🍳", color: .amber, minutes: 8 * 60 + 30, duration: 30, repeatRule: .none, reminder: .off),
        Suggestion(key: "Xatlarga javob berish", icon: "✉️", color: .blue, minutes: 10 * 60, duration: 30, repeatRule: .none, reminder: .off),
        Suggestion(key: "Do'konga borish", icon: "🛒", color: .amber, minutes: 18 * 60, duration: 60, repeatRule: .none, reminder: .atTime),
        Suggestion(key: "Kitob o'qish", icon: "📖", color: .violet, minutes: 21 * 60, duration: 30, repeatRule: .daily, reminder: .atTime),
        Suggestion(key: "Uxlash", icon: "😴", color: .blue, minutes: 23 * 60, duration: nil, repeatRule: .daily, reminder: .atTime),
    ]
}
