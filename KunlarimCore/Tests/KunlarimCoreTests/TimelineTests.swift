import Foundation
import Testing
@testable import KunlarimCore

@MainActor
struct TimelineTests {
    let store: TaskStore
    init() throws { store = try TaskStore.inMemory() }

    @Test func newFieldsHaveDefaultsAndRoundTrip() {
        let t = store.add(title: "Mashq", day: day(2026, 12, 11), minutes: 450, isImportant: false,
                          repeatRule: .none, reminder: .off)!
        #expect(t.icon == "🏃")            // guessed from the title
        #expect(t.color == .violet)
        #expect(t.duration == nil)
        let u = store.add(title: "X", day: day(2026, 12, 11), minutes: nil, isImportant: false,
                          repeatRule: .none, reminder: .off, icon: "📞", color: .green, duration: 30)!
        #expect(u.icon == "📞" && u.color == .green && u.duration == 30)
    }

    @Test func iconGuessKnowsThreeLanguages() {
        #expect(IconGuess.icon(for: "Dori ichish") == "💊")
        #expect(IconGuess.icon(for: "Купить хлеб в магазине") == "🛒")
        #expect(IconGuess.icon(for: "Read a book") == "📖")
        #expect(IconGuess.icon(for: "Onamga qo'ng'iroq") == "📞")
        #expect(IconGuess.icon(for: "Nimadir boshqa") == "✨")
    }

    @Test func shortEnglishWordsMatchOnlyWholeWords() {
        // "Kechqurun" contains "run", "Ishxona" — not a workout.
        #expect(IconGuess.icon(for: "Kechqurun kitob o'qish") == "📖")
        #expect(IconGuess.icon(for: "Go for a run") == "🏃")
    }

    @Test func timelineSplitsUntimedAndMarksLongGaps() {
        let d = day(2026, 12, 11)
        func add(_ t: String, _ m: Int?, _ dur: Int? = nil) -> TaskItem {
            store.add(title: t, day: d, minutes: m, isImportant: false, repeatRule: .none, reminder: .off, duration: dur)!
        }
        let call = add("Qo'ng'iroq", nil)
        let run = add("Mashq", 7 * 60 + 30, 30)
        let pill = add("Dori", 8 * 60)
        let report = add("Hisobot", 14 * 60)
        let tl = Timeline.make(store.tasks(on: d))
        #expect(tl.untimed.map(\.id) == [call.id])
        #expect(tl.entries == [.task(run.id), .task(pill.id), .gap(minutes: 6 * 60), .task(report.id)])
    }

    @Test func shortGapsAreNotShown() {
        let d = day(2026, 12, 11)
        let a = store.add(title: "A", day: d, minutes: 600, isImportant: false, repeatRule: .none, reminder: .off, duration: 30)!
        let b = store.add(title: "B", day: d, minutes: 660, isImportant: false, repeatRule: .none, reminder: .off)!
        #expect(Timeline.make(store.tasks(on: d)).entries == [.task(a.id), .task(b.id)])
    }

    @Test func suggestionsAreLocalisedAndComplete() {
        #expect(Suggestion.all.count >= 6)
        let run = Suggestion.all[0]
        #expect(run.title(.uz) == "Ertalabki mashq")
        #expect(run.title(.en) == "Morning workout")
        #expect(run.minutes == 7 * 60 && run.duration == 30 && run.repeatRule == .daily)
    }
}
