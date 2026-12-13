import SwiftUI
import ToDoCore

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

/// Cards answer the pointer: they rise a little, the shadow deepens and the edge glows violet.
private struct HoverCard: ViewModifier {
    var radius: CGFloat
    var lift: Bool
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .overlay(RoundedRectangle(cornerRadius: radius)
                .strokeBorder(Theme.primary.opacity(hovering ? 0.35 : 0), lineWidth: 1.2)
                .allowsHitTesting(false))
            .shadow(color: Theme.primary.opacity(hovering ? 0.16 : 0), radius: hovering ? 14 : 0, y: hovering ? 6 : 0)
            .offset(y: hovering && lift ? -2 : 0)
            .animation(.spring(duration: 0.32, bounce: 0.25), value: hovering)
            .onHover { hovering = $0 }
    }
}

/// Whole areas that are not Buttons (task rows) squeeze slightly while pressed with the
/// mouse or a trackpad tap, without taking clicks away from what is inside them.
private struct PressFeedback: ViewModifier {
    var amount: CGFloat = 0.985
    @GestureState private var down = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(down ? amount : 1)
            .animation(.spring(duration: 0.2, bounce: 0.4), value: down)
            .simultaneousGesture(DragGesture(minimumDistance: 0).updating($down) { _, s, _ in s = true })
    }
}

extension View {
    func hoverCard(radius: CGFloat = 14, lift: Bool = true) -> some View { modifier(HoverCard(radius: radius, lift: lift)) }
    func pressFeedback(_ amount: CGFloat = 0.985) -> some View { modifier(PressFeedback(amount: amount)) }
}

/// A small burst of coloured dots around a checkbox the moment a task is finished.
struct CheckBurst: View {
    let trigger: Bool
    var colors: [Color] = [Theme.primary, Theme.pink, Theme.allDone]
    @State private var fire = false

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                Circle()
                    .fill(colors[i % colors.count])
                    .frame(width: 5, height: 5)
                    .offset(x: fire ? cos(angle) * 20 : 0, y: fire ? sin(angle) * 20 : 0)
                    .scaleEffect(fire ? 0.3 : 1)
                    .opacity(fire ? 0 : 1)
            }
        }
        .opacity(fire || trigger ? 1 : 0)
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, on in
            guard on else { return }
            fire = false
            withAnimation(.easeOut(duration: 0.55)) { fire = true }
        }
    }
}

extension TaskColor {
    /// Soft fill behind the icon.
    var fill: Color {
        switch self {
        case .violet: return Color(day: 0xEDE9FE, night: 0x3B2F5C)
        case .pink: return Color(day: 0xFCE7F3, night: 0x4A2440)
        case .green: return Color(day: 0xDCFCE7, night: 0x1F3D2C)
        case .amber: return Color(day: 0xFEF3C7, night: 0x45371A)
        case .blue: return Color(day: 0xDBEAFE, night: 0x1E3150)
        case .rose: return Color(day: 0xFFE4E6, night: 0x4A2229)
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
