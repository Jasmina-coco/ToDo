import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

enum Theme {
    static let primary = Color(hex: 0x8B5CF6)
    static let primaryDark = Color(hex: 0x6D28D9)
    static let pink = Color(hex: 0xEC4899)
    static let weekendText = Color(hex: 0xDB2777)
    static let weekendBg = Color(hex: 0xFDF2F8)
    static let allDone = Color(hex: 0xF59E0B)
    static let windowBg = Color(hex: 0xFFFDF9)
    static let sidebar = Color(hex: 0xF4F1EC)
    static let ink = Color(hex: 0x2B2B2B)
    static let muted = Color(hex: 0x8A857D)
    static let line = Color(hex: 0xE7E2D9)
    static let softViolet = Color(hex: 0xF1ECFE)
    static let gaugeTrack = Color(hex: 0xE6DEFB)
    static let paper = Color(hex: 0xFFFBEF)
    static let paperLine = Color(hex: 0xEDE3C6)
    static let paperBorder = Color(hex: 0xEFE6CC)
    static let margin = Color(hex: 0xF2C4C4)
    static let importantBg = Color(hex: 0xFCE7F3)
    static let importantText = Color(hex: 0xBE185D)
    static let chipBg = Color(hex: 0xF4F1EC)
}

/// White rounded card with a hairline border, used across the app.
struct CardStyle: ViewModifier {
    var radius: CGFloat = 14
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.line))
    }
}

extension View {
    func card(radius: CGFloat = 14) -> some View { modifier(CardStyle(radius: radius)) }
}
