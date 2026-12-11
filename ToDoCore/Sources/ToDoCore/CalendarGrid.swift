import Foundation

extension Calendar {
    /// Gregorian calendar, week starts Monday, current time zone.
    public static var uz: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        c.timeZone = .current
        return c
    }
}

public struct DayCell: Hashable, Sendable {
    public let date: Date
    public let inMonth: Bool
    public let isWeekend: Bool
}

public enum CalendarGrid {
    public static func weekdaySymbols(_ lang: Lang = .current) -> [String] {
        switch lang {
        case .uz: return ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"]
        case .ru: return ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        case .en: return ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
        }
    }
    static func monthNames(_ lang: Lang) -> [String] {
        switch lang {
        case .uz: return ["Yanvar", "Fevral", "Mart", "Aprel", "May", "Iyun", "Iyul",
                          "Avgust", "Sentabr", "Oktabr", "Noyabr", "Dekabr"]
        case .ru: return ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль",
                          "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"]
        case .en: return ["January", "February", "March", "April", "May", "June", "July",
                          "August", "September", "October", "November", "December"]
        }
    }
    /// Russian day titles need the genitive month ("11 декабря").
    static let ruMonthsGenitive = ["января", "февраля", "марта", "апреля", "мая", "июня", "июля",
                                   "августа", "сентября", "октября", "ноября", "декабря"]
    /// Indexed by Calendar weekday (1 = Sunday).
    static func weekdayNames(_ lang: Lang) -> [String] {
        switch lang {
        case .uz: return ["yakshanba", "dushanba", "seshanba", "chorshanba", "payshanba", "juma", "shanba"]
        case .ru: return ["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"]
        case .en: return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        }
    }

    /// Weeks (Monday-first) covering the month of `month`, padded with neighbour days
    /// only to complete the first and last week.
    public static func monthGrid(for month: Date, calendar: Calendar = .uz) -> [[DayCell]] {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month))!
        let daysInMonth = calendar.range(of: .day, in: .month, for: monthStart)!.count
        // 0 = Monday ... 6 = Sunday
        let lead = (calendar.component(.weekday, from: monthStart) + 5) % 7
        let total = Int((Double(lead + daysInMonth) / 7).rounded(.up)) * 7
        let monthIndex = calendar.component(.month, from: monthStart)

        var cells: [DayCell] = []
        for i in 0..<total {
            let date = calendar.startOfDay(for: calendar.date(byAdding: .day, value: i - lead, to: monthStart)!)
            let weekday = calendar.component(.weekday, from: date)
            cells.append(DayCell(date: date,
                                 inMonth: calendar.component(.month, from: date) == monthIndex,
                                 isWeekend: weekday == 1 || weekday == 7))
        }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    public static func monthTitle(_ month: Date, calendar: Calendar = .uz, lang: Lang = .current) -> String {
        let c = calendar.dateComponents([.year, .month], from: month)
        return "\(monthNames(lang)[c.month! - 1]) \(c.year!)"
    }

    public static func dayTitle(_ day: Date, calendar: Calendar = .uz, lang: Lang = .current) -> String {
        let c = calendar.dateComponents([.day, .month], from: day)
        let m = c.month! - 1
        switch lang {
        case .uz: return "\(c.day!)-\(monthNames(.uz)[m].lowercased())"
        case .ru: return "\(c.day!) \(ruMonthsGenitive[m])"
        case .en: return "\(monthNames(.en)[m]) \(c.day!)"
        }
    }

    /// Short form for chips: "11-dek", "11 дек", "Dec 11".
    public static func shortDayTitle(_ day: Date, calendar: Calendar = .uz, lang: Lang = .current) -> String {
        let c = calendar.dateComponents([.day, .month], from: day)
        let m = c.month! - 1
        switch lang {
        case .uz: return "\(c.day!)-\(monthNames(.uz)[m].lowercased().prefix(3))"
        case .ru: return "\(c.day!) \(ruMonthsGenitive[m].prefix(3))"
        case .en: return "\(monthNames(.en)[m].prefix(3)) \(c.day!)"
        }
    }

    public static func weekdayName(_ day: Date, calendar: Calendar = .uz, lang: Lang = .current) -> String {
        weekdayNames(lang)[calendar.component(.weekday, from: day) - 1]
    }
}
