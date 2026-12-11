import Foundation
import Testing
@testable import KunlarimCore

struct LangTests {
    @Test func translatesAndFallsBack() {
        #expect(L("Bugun", .uz) == "Bugun")
        #expect(L("Bugun", .ru) == "Сегодня")
        #expect(L("Bugun", .en) == "Today")
        #expect(L("Bunday kalit yo'q", .en) == "Bunday kalit yo'q")
    }

    @Test func everyRowHasAllLanguagesAndNoDuplicates() {
        let keys = Strings.rows.map(\.0)
        #expect(Set(keys).count == keys.count)
        for (uz, ru, en) in Strings.rows {
            #expect(!uz.isEmpty && !ru.isEmpty && !en.isEmpty, "\(uz)")
        }
    }

    @Test func calendarNamesPerLanguage() {
        let d = day(2026, 12, 11)
        #expect(CalendarGrid.monthTitle(d, lang: .uz) == "Dekabr 2026")
        #expect(CalendarGrid.monthTitle(d, lang: .ru) == "Декабрь 2026")
        #expect(CalendarGrid.monthTitle(d, lang: .en) == "December 2026")
        #expect(CalendarGrid.dayTitle(d, lang: .uz) == "11-dekabr")
        #expect(CalendarGrid.dayTitle(d, lang: .ru) == "11 декабря")
        #expect(CalendarGrid.dayTitle(d, lang: .en) == "December 11")
        #expect(CalendarGrid.weekdayName(d, lang: .ru) == "пятница")
        #expect(CalendarGrid.weekdayName(d, lang: .en) == "Friday")
        #expect(CalendarGrid.weekdaySymbols(.ru) == ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"])
        #expect(CalendarGrid.weekdaySymbols(.en) == ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"])
    }

    @Test func uchqunSpeaksTheLanguage() {
        #expect(uchqunMessage(DayStats(done: 2, total: 2), lang: .en) == "Day done. Great!")
        #expect(uchqunMessage(DayStats(done: 0, total: 0), lang: .ru) == "Свободный день")
    }
}
