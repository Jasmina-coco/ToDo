import SwiftUI
import KunlarimCore

/// Every button answers the pointer: on hover it rises a touch, brightens and shows a
/// pointing hand; on a click (or trackpad tap) it dips and springs back.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration)
    }
}

private struct PressBody: View {
    let configuration: ButtonStyleConfiguration
    @State private var hovering = false
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : (hovering && enabled ? 1.03 : 1))
            .brightness(configuration.isPressed ? -0.05 : (hovering && enabled ? 0.03 : 0))
            .animation(.spring(duration: 0.22, bounce: 0.45), value: configuration.isPressed)
            .animation(.spring(duration: 0.25, bounce: 0.3), value: hovering)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .pointerStyle(enabled ? .link : nil)
    }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
}

/// For tappable things that are not Buttons (calendar days): the same hover lift
/// and a short squeeze on click.
private struct Tappable: ViewModifier {
    let action: () -> Void
    @State private var hovering = false
    @State private var pressed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed ? 0.9 : (hovering ? 1.06 : 1))
            .animation(.spring(duration: 0.22, bounce: 0.45), value: pressed)
            .animation(.spring(duration: 0.25, bounce: 0.3), value: hovering)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .pointerStyle(.link)
            .onTapGesture {
                pressed = true
                action()
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(120))
                    pressed = false
                }
            }
    }
}

extension View {
    func tappable(_ action: @escaping () -> Void) -> some View { modifier(Tappable(action: action)) }
}

extension TaskColor {
    /// Soft fill behind the icon.
    var fill: Color {
        switch self {
        case .violet: return Color(hex: 0xEDE9FE)
        case .pink: return Color(hex: 0xFCE7F3)
        case .green: return Color(hex: 0xDCFCE7)
        case .amber: return Color(hex: 0xFEF3C7)
        case .blue: return Color(hex: 0xDBEAFE)
        case .rose: return Color(hex: 0xFFE4E6)
        }
    }
    /// Strong tone for rings and the selected swatch.
    var strong: Color {
        switch self {
        case .violet: return Color(hex: 0x8B5CF6)
        case .pink: return Color(hex: 0xEC4899)
        case .green: return Color(hex: 0x22C55E)
        case .amber: return Color(hex: 0xF59E0B)
        case .blue: return Color(hex: 0x3B82F6)
        case .rose: return Color(hex: 0xF43F5E)
        }
    }
}
