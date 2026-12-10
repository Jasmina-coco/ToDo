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
    public static let weekdaySymbols = ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"]
    static let monthNames = ["Yanvar", "Fevral", "Mart", "Aprel", "May", "Iyun", "Iyul",
                             "Avgust", "Sentabr", "Oktabr", "Noyabr", "Dekabr"]
    /// Indexed by Calendar weekday (1 = Sunday).
    static let weekdayNames = ["yakshanba", "dushanba", "seshanba", "chorshanba",
                               "payshanba", "juma", "shanba"]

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

    public static func monthTitle(_ month: Date, calendar: Calendar = .uz) -> String {
        let c = calendar.dateComponents([.year, .month], from: month)
        return "\(monthNames[c.month! - 1]) \(c.year!)"
    }

    public static func dayTitle(_ day: Date, calendar: Calendar = .uz) -> String {
        let c = calendar.dateComponents([.day, .month], from: day)
        return "\(c.day!)-\(monthNames[c.month! - 1].lowercased())"
    }

    public static func weekdayName(_ day: Date, calendar: Calendar = .uz) -> String {
        weekdayNames[calendar.component(.weekday, from: day) - 1]
    }
}
