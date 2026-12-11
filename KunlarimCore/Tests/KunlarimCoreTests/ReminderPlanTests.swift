import Foundation
import Testing
@testable import KunlarimCore

@MainActor
struct ReminderPlanTests {
    func task(_ title: String = "Hisobotni yuborish", _ d: Date = day(2026, 12, 10), minutes: Int? = 14 * 60,
              rule: RepeatRule = .none, reminder: ReminderOption = .atTime) -> TaskItem {
        TaskItem(title: title, day: d, minutes: minutes, isImportant: false, repeatRule: rule, reminder: reminder)
    }
    let morning = day(2026, 12, 10, 8)

    @Test func pastOneOffIsNotScheduled() {
        #expect(ReminderPlan.make(for: task(), now: day(2026, 12, 10, 14, 1)) == nil)
        #expect(ReminderPlan.make(for: task(), now: day(2026, 12, 10, 14, 0)) == nil)
    }

    @Test func offOrUntimedIsNotScheduled() {
        #expect(ReminderPlan.make(for: task(reminder: .off), now: morning) == nil)
        #expect(ReminderPlan.make(for: task(minutes: nil), now: morning) == nil)
    }

    @Test func oneOffAtTime() {
        let t = task()
        let p = ReminderPlan.make(for: t, now: morning)!
        #expect(p.id == t.id.uuidString)
        #expect(p.title == "⏰ Hisobotni yuborish")
        #expect(p.body == "Vaqti keldi · 14:00")
        #expect(p.repeats == false)
        #expect(p.components == DateComponents(year: 2026, month: 12, day: 10, hour: 14, minute: 0))
    }

    @Test func tenMinutesBefore() {
        let p = ReminderPlan.make(for: task(reminder: .tenMinutesBefore), now: morning)!
        #expect(p.components.hour == 13 && p.components.minute == 50)
        #expect(p.title == "⏰ Hisobotni yuborish")
        #expect(p.body == "10 daqiqadan keyin · 14:00")
    }

    @Test func dailyCrossingMidnight() {
        let p = ReminderPlan.make(for: task(minutes: 5, rule: .daily, reminder: .tenMinutesBefore),
                                  now: day(2026, 12, 20))!
        #expect(p.repeats)
        #expect(p.components == DateComponents(hour: 23, minute: 55))
    }

    @Test func weekly() {
        let p = ReminderPlan.make(for: task(minutes: 8 * 60, rule: .weekly), now: day(2027, 1, 1))!
        #expect(p.repeats)
        #expect(p.components == DateComponents(hour: 8, minute: 0, weekday: 5))
    }

    @Test func weeklyTenBeforeMidnightMovesToPreviousWeekday() {
        let p = ReminderPlan.make(for: task(minutes: 5, rule: .weekly, reminder: .tenMinutesBefore), now: morning)!
        #expect(p.components == DateComponents(hour: 23, minute: 55, weekday: 4))
    }

    @Test func editKeepsSameIdentifier() {
        let t = task()
        let before = ReminderPlan.make(for: t, now: morning)!
        t.minutes = 16 * 60
        let after = ReminderPlan.make(for: t, now: morning)!
        #expect(before.id == after.id)
        #expect(after.components.hour == 16)
    }
}

struct ReminderPlanLangTests {
    @Test func englishText() {
        let t = TaskItem(title: "Run", day: day(2026, 12, 10), minutes: 14 * 60, isImportant: false,
                         repeatRule: .none, reminder: .tenMinutesBefore)
        let p = ReminderPlan.make(for: t, now: day(2026, 12, 10, 8), lang: .en)!
        #expect(p.title == "⏰ Run")
        #expect(p.body == "In 10 minutes · 14:00")
    }
}
