import SwiftUI
import AppKit
import UserNotifications
import ToDoCore

/// The reminder sounds the user can pick. The three cheerful ones are bundled with the app
/// (made by tools/make-sounds.py).
enum ReminderSound: String, CaseIterable, Identifiable {
    case bell, marimba, hop, system, silent
    var id: String { rawValue }

    var title: String {
        switch self {
        case .bell: return L("Qo'ng'iroqcha")
        case .marimba: return L("Marimba")
        case .hop: return L("Sakrash")
        case .system: return L("Mac ovozi")
        case .silent: return L("Ovozsiz")
        }
    }

    var fileName: String? {
        switch self {
        case .bell: return "uchqun-qongiroq.wav"
        case .marimba: return "uchqun-marimba.wav"
        case .hop: return "uchqun-sakrash.wav"
        case .system, .silent: return nil
        }
    }

    var notificationSound: UNNotificationSound? {
        switch self {
        case .silent: return nil
        case .system: return .default
        default: return UNNotificationSound(named: UNNotificationSoundName(fileName!))
        }
    }

    /// Plays the sound in the app (Settings › Play).
    func preview() {
        switch self {
        case .silent: return
        case .system: NSSound(named: "Glass")?.play()
        default:
            guard let url = Bundle.main.url(forResource: fileName, withExtension: nil) else { return }
            NSSound(contentsOf: url, byReference: true)?.play()
        }
    }
}

/// User preferences, kept in UserDefaults.
@Observable
final class AppSettings {
    private let defaults: UserDefaults
    /// Called when something that changes scheduled reminders (text or sound) changes.
    var onRemindersChanged: (() -> Void)?

    var lang: Lang {
        didSet {
            Lang.current = lang
            defaults.set(lang.rawValue, forKey: "lang")
            onRemindersChanged?()
        }
    }
    var sound: ReminderSound {
        didSet { defaults.set(sound.rawValue, forKey: "sound"); onRemindersChanged?() }
    }
    /// Reminder preselected for a new task once it gets a time.
    var defaultReminder: ReminderOption {
        didSet { defaults.set(defaultReminder.rawValue, forKey: "defaultReminder") }
    }

    /// Day / night look (Settings › Ko'rinish). Applied to every ToDo window except the sticker.
    var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: "appearance"); applyAppearance() }
    }

    func applyAppearance() {
        switch appearance {
        case .light: NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp?.appearance = NSAppearance(named: .darkAqua)
        case .system: NSApp?.appearance = nil
        }
    }

    /// Desktop sticker with today's tasks.
    var stickerOn: Bool {
        didSet { defaults.set(stickerOn, forKey: "stickerOn"); onStickerChanged?() }
    }
    /// true: above every window; false: on the desktop, under windows.
    var stickerOnTop: Bool {
        didSet { defaults.set(stickerOnTop, forKey: "stickerOnTop"); onStickerChanged?() }
    }
    var stickerColor: StickerColor {
        didSet { defaults.set(stickerColor.rawValue, forKey: "stickerColor") }
    }
    /// Called when the sticker is turned on/off or moves between desktop and top.
    var onStickerChanged: (() -> Void)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        stickerOn = defaults.object(forKey: "stickerOn") as? Bool ?? true
        stickerOnTop = defaults.bool(forKey: "stickerOnTop")
        stickerColor = StickerColor(rawValue: defaults.string(forKey: "stickerColor") ?? "") ?? .violet
        lang = Lang(rawValue: defaults.string(forKey: "lang") ?? "") ?? .uz
        appearance = AppearanceMode(saved: defaults.string(forKey: "appearance"))
        sound = ReminderSound(rawValue: defaults.string(forKey: "sound") ?? "") ?? .bell
        defaultReminder = ReminderOption(rawValue: defaults.string(forKey: "defaultReminder") ?? "") ?? .atTime
        Lang.current = lang
    }
}

/// Paper colours for the desktop sticker.
enum StickerColor: String, CaseIterable, Identifiable {
    case violet, yellow, mint, sky
    var id: String { rawValue }
    var colors: [Color] {
        switch self {
        case .violet: return [Color(hex: 0xA78BFA), Color(hex: 0xF472B6)]
        case .yellow: return [Color(hex: 0xFEF08A), Color(hex: 0xFDBA74)]
        case .mint: return [Color(hex: 0xA7F3D0), Color(hex: 0x6EE7B7)]
        case .sky: return [Color(hex: 0xBAE6FD), Color(hex: 0xA5B4FC)]
        }
    }
    var title: String {
        switch self {
        case .violet: return L("Binafsha-pushti")
        case .yellow: return L("Sariq")
        case .mint: return L("Yalpiz")
        case .sky: return L("Osmon")
        }
    }
}
