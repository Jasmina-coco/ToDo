import SwiftUI
import AppKit

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    /// One colour for day (light) and one for night (dark); macOS picks by the window's appearance.
    init(day: UInt32, night: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: night) : NSColor(hex: day)
        })
    }
}

enum Theme {
    static let primary = Color(hex: 0x8B5CF6)
    static let primaryDark = Color(day: 0x6D28D9, night: 0xC4B5FD)
    static let accentText = Color(day: 0x7C3AED, night: 0xA78BFA)
    static let pink = Color(hex: 0xEC4899)
    static let weekendText = Color(day: 0xDB2777, night: 0xF472B6)
    static let weekendBg = Color(day: 0xFDF2F8, night: 0x3A2233)
    static let allDone = Color(hex: 0xF59E0B)
    static let windowBg = Color(day: 0xFFFDF9, night: 0x1C1826)
    static let sidebar = Color(day: 0xF4F1EC, night: 0x231E2E)
    /// Cards, fields and panels (white by day).
    static let surface = Color(day: 0xFFFFFF, night: 0x2A2436)
    /// Quiet backgrounds behind grouped cards (Settings, sign-in).
    static let surfaceSoft = Color(day: 0xF3F1EE, night: 0x211C2B)
    static let ink = Color(day: 0x2B2B2B, night: 0xF1ECF9)
    static let muted = Color(day: 0x8A857D, night: 0xA59DB5)
    static let line = Color(day: 0xE7E2D9, night: 0x3A3348)
    static let softViolet = Color(day: 0xF1ECFE, night: 0x352B4D)
    static let gaugeTrack = Color(day: 0xE6DEFB, night: 0x3A3150)
    static let paper = Color(day: 0xFFFBEF, night: 0x27222F)
    static let paperLine = Color(day: 0xEDE3C6, night: 0x3A3343)
    static let paperBorder = Color(day: 0xEFE6CC, night: 0x40384C)
    static let margin = Color(day: 0xF2C4C4, night: 0x7A3E5A)
    static let importantBg = Color(day: 0xFCE7F3, night: 0x4A2038)
    static let importantText = Color(day: 0xBE185D, night: 0xF9A8D4)
    static let chipBg = Color(day: 0xF4F1EC, night: 0x2F293B)
    static let okText = Color(day: 0x15803D, night: 0x4ADE80)
    static let checkRing = Color(day: 0xC9C3B8, night: 0x5E5670)
    static let doneText = Color(day: 0xB3ADA3, night: 0x6F6780)
    static let placeholder = Color(day: 0xA9A398, night: 0x7D758D)
    static let outOfMonth = Color(day: 0xBDB7AD, night: 0x5A5268)
    static let outOfMonthWeekend = Color(day: 0xE9B8CF, night: 0x6E3F58)
}

/// Rounded card with a hairline border, used across the app.
struct CardStyle: ViewModifier {
    var radius: CGFloat = 14
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.line))
    }
}

extension View {
    func card(radius: CGFloat = 14) -> some View { modifier(CardStyle(radius: radius)) }
}
