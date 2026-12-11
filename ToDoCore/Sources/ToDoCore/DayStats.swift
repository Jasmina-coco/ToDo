import Foundation

public struct DayStats: Equatable, Sendable {
    public let done: Int
    public let total: Int
    public init(done: Int, total: Int) { self.done = done; self.total = total }
    public var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
}

public enum Mood: Sendable, Equatable {
    case calm, happy, celebrating

    public static func from(_ s: DayStats) -> Mood {
        if s.total > 0 && s.done == s.total { return .celebrating }
        return s.done >= 3 ? .happy : .calm
    }
}

public func uchqunMessage(_ s: DayStats, lang: Lang = .current) -> String {
    let key: String
    if s.total == 0 { key = "Bo'sh kun" }
    else if s.done == 0 { key = "Nimadan boshlaymiz?" }
    else if s.done == s.total { key = "Kun yopildi. Zo'r!" }
    else { key = s.fraction < 0.5 ? "Yaxshi boshlanish" : "Ozgina qoldi" }
    return L(key, lang)
}

extension TaskStore {
    public func stats(on date: Date) -> DayStats {
        let list = tasks(on: date)
        return DayStats(done: list.filter { isDone($0, on: date) }.count, total: list.count)
    }

    public func remainingToday(now: Date = Date()) -> Int {
        let s = stats(on: now)
        return s.total - s.done
    }
}
