import SwiftUI
import AppKit
import UserNotifications
import KunlarimCore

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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        lang = Lang(rawValue: defaults.string(forKey: "lang") ?? "") ?? .uz
        sound = ReminderSound(rawValue: defaults.string(forKey: "sound") ?? "") ?? .bell
        defaultReminder = ReminderOption(rawValue: defaults.string(forKey: "defaultReminder") ?? "") ?? .atTime
        Lang.current = lang
    }
}
