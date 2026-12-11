import Foundation
import Testing
@testable import KunlarimCore

func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
    Calendar.uz.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

struct CalendarGridTests {
    @Test func december2026() {
        let grid = CalendarGrid.monthGrid(for: day(2026, 12, 10))
        #expect(grid.count == 5)
        #expect(grid.allSatisfy { $0.count == 7 })
        let first = grid[0]
        #expect(first[0].date == day(2026, 11, 30))
        #expect(first[0].inMonth == false)
        #expect(first[1].date == day(2026, 12, 1))
        #expect(first[6].date == day(2026, 12, 6))
        #expect(grid[4][6].date == day(2027, 1, 3))
        #expect(first[5].isWeekend && first[6].isWeekend)
        #expect(grid[1][0].date == day(2026, 12, 7))
        #expect(grid[1][0].isWeekend == false)
    }

    @Test func february2027() {
        let grid = CalendarGrid.monthGrid(for: day(2027, 2, 14))
        #expect((4...6).contains(grid.count))
        #expect(grid.allSatisfy { $0.count == 7 })
        let inMonth = grid.flatMap { $0 }.filter(\.inMonth).map(\.date)
        #expect(inMonth.count == 28)
        #expect(Set(inMonth).count == 28)
    }

    @Test func march2027DST() {
        let cells = CalendarGrid.monthGrid(for: day(2027, 3, 1)).flatMap { $0 }
        let inMonth = cells.filter(\.inMonth).map(\.date)
        #expect(Set(inMonth).count == 31)
        #expect(cells.allSatisfy { Calendar.uz.startOfDay(for: $0.date) == $0.date })
    }

    @Test func titles() {
        let d = day(2026, 12, 10, 15, 30)
        #expect(CalendarGrid.monthTitle(d) == "Dekabr 2026")
        #expect(CalendarGrid.dayTitle(d) == "10-dekabr")
        #expect(CalendarGrid.weekdayName(d) == "payshanba")
        #expect(CalendarGrid.weekdaySymbols(.uz) == ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"])
    }
}
