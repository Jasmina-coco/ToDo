import Foundation

/// Day / night look of the app, chosen in Settings › Ko'rinish.
public enum AppearanceMode: String, CaseIterable, Sendable {
    case light, dark, system

    /// The saved choice, or day (ToDo's original look) when nothing valid is saved.
    public init(saved: String?) {
        self = saved.flatMap(AppearanceMode.init(rawValue:)) ?? .light
    }

    public func title(_ lang: Lang = .current) -> String {
        switch self {
        case .light: return L("Kun", lang)
        case .dark: return L("Tun", lang)
        case .system: return L("Avtomatik", lang)
        }
    }
}
