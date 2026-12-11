import Foundation

/// Days travel between Macs as "YYYY-MM-DD" so a time-zone difference never moves a task.
public enum DayKey {
    public static func string(_ day: Date, calendar: Calendar = .uz) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    public static func date(_ s: String, calendar: Calendar = .uz) -> Date? {
        let parts = s.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, s.count == 10 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
