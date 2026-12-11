import SwiftUI
import KunlarimCore

/// "Uchqun": a calm violet pebble that breathes, blinks, smiles as the day fills up,
/// and jumps with sparkles when everything is done. Drawn in a 56×56 design space.
struct UchqunView: View {
    let mood: Mood
    var size: CGFloat = 60
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var celebrateStart: Date?
    @State private var hovering = false

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            figure(t: reduceMotion ? 0 : t, now: context.date)
        }
        .frame(width: size, height: size)
        .scaleEffect(hovering ? 1.08 : 1, anchor: .bottom)
        .animation(.spring(duration: 0.3, bounce: 0.45), value: hovering)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .pointerStyle(.link)
        // A click makes Uchqun hop, just for fun.
        .onTapGesture { celebrateStart = .now }
        .onAppear { if mood == .celebrating { celebrateStart = .now } }
        .onChange(of: mood) { _, new in celebrateStart = new == .celebrating ? .now : nil }
        .accessibilityLabel(mood == .celebrating ? "Uchqun xursand" : "Uchqun")
    }

    @ViewBuilder
    private func figure(t: Double, now: Date) -> some View {
        let period = mood == .calm ? 3.2 : 2.4
        let breathe = sin(t * 2 * .pi / period)
        let blinkPhase = t.truncatingRemainder(dividingBy: 4.5)
        let blinking = blinkPhase > 2.1 && blinkPhase < 2.28
        let jump = jumpOffset(now: now)

        ZStack {
            Ellipse().fill(Color(hex: 0xE3DAFB))
                .frame(width: 26 - jump * 0.6, height: 5.2)
                .position(x: 28, y: 52)

            if mood == .celebrating {
                sparkle(t: t, delay: 0, x: 6, y: 15, r: 5, color: Theme.pink)
                sparkle(t: t, delay: 0.5, x: 50, y: 10.6, r: 3.8, color: Color(hex: 0xA78BFA))
                sparkle(t: t, delay: 1.0, x: 52, y: 35, r: 3, color: Color(hex: 0xF472B6))
            }

            ZStack {
                PebbleShape()
                    .fill(LinearGradient(colors: [Color(hex: 0xA78BFA), Color(hex: 0x7C3AED)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                Ellipse().fill(.white.opacity(0.28)).frame(width: 10, height: 5.2)
                    .rotationEffect(.degrees(-20)).position(x: 20, y: 18)
                Ellipse().fill(Color(hex: 0xF9A8D4).opacity(0.55)).frame(width: 6, height: 3.6).position(x: 16.5, y: 35)
                Ellipse().fill(Color(hex: 0xF9A8D4).opacity(0.55)).frame(width: 6, height: 3.6).position(x: 39.5, y: 35)
                eyes(blinking: blinking)
                mouth
            }
            .scaleEffect(x: 1 + breathe * 0.012, y: 1 - breathe * 0.012, anchor: .bottom)
            .offset(y: -jump)
        }
        .frame(width: 56, height: 56)
        .scaleEffect(size / 56)
        .frame(width: size, height: size)
    }

    private func jumpOffset(now: Date) -> CGFloat {
        guard let start = celebrateStart, !reduceMotion else { return 0 }
        let e = now.timeIntervalSince(start)
        guard e < 1.6 else { return 0 }
        let p = e.truncatingRemainder(dividingBy: 0.8) / 0.8
        return CGFloat(sin(p * .pi) * 9)
    }

    @ViewBuilder
    private func eyes(blinking: Bool) -> some View {
        let ink = Color(hex: 0x2E1065)
        if mood == .celebrating {
            HappyEye().stroke(ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 6, height: 4).position(x: 21.5, y: 28.5)
            HappyEye().stroke(ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .frame(width: 6, height: 4).position(x: 34.5, y: 28.5)
        } else {
            Group {
                Ellipse().fill(ink).frame(width: 4.8, height: 6.4).position(x: 21.5, y: 29)
                Ellipse().fill(ink).frame(width: 4.8, height: 6.4).position(x: 34.5, y: 29)
            }
            .scaleEffect(y: blinking ? 0.1 : 1, anchor: UnitPoint(x: 0.5, y: 29 / 56))
        }
    }

    @ViewBuilder
    private var mouth: some View {
        let ink = Color(hex: 0x2E1065)
        if mood == .calm {
            Capsule().fill(ink).frame(width: 6, height: 2).position(x: 28, y: 37.5)
        } else {
            Smile().stroke(ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: 9, height: 4.5).position(x: 28, y: 38)
        }
    }

    private func sparkle(t: Double, delay: Double, x: CGFloat, y: CGFloat, r: CGFloat, color: Color) -> some View {
        let p = ((t + delay).truncatingRemainder(dividingBy: 1.6)) / 1.6
        let opacity = reduceMotion ? 1 : (p < 0.3 ? p / 0.3 : 1 - (p - 0.3) / 0.7)
        let scale = reduceMotion ? 1 : (p < 0.3 ? 0.3 + p / 0.3 * 0.7 : 1 - (p - 0.3) / 0.7 * 0.4)
        return SparkleShape().fill(color)
            .frame(width: r * 2, height: r * 2)
            .scaleEffect(scale)
            .opacity(opacity)
            .position(x: x, y: y - (reduceMotion ? 0 : p * 4))
    }
}

nonisolated struct PebbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 28, y: 8))
        p.addCurve(to: CGPoint(x: 48, y: 31), control1: CGPoint(x: 42, y: 8), control2: CGPoint(x: 48, y: 20))
        p.addCurve(to: CGPoint(x: 28, y: 48), control1: CGPoint(x: 48, y: 42), control2: CGPoint(x: 39, y: 48))
        p.addCurve(to: CGPoint(x: 8, y: 31), control1: CGPoint(x: 17, y: 48), control2: CGPoint(x: 8, y: 42))
        p.addCurve(to: CGPoint(x: 28, y: 8), control1: CGPoint(x: 8, y: 20), control2: CGPoint(x: 14, y: 8))
        return p
    }
}

nonisolated struct HappyEye: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height))
        return p
    }
}

nonisolated struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY + rect.height))
        return p
    }
}

nonisolated struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY), r = rect.width / 2, k = r * 0.32
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addLine(to: CGPoint(x: c.x + k, y: c.y - k))
        p.addLine(to: CGPoint(x: c.x + r, y: c.y))
        p.addLine(to: CGPoint(x: c.x + k, y: c.y + k))
        p.addLine(to: CGPoint(x: c.x, y: c.y + r))
        p.addLine(to: CGPoint(x: c.x - k, y: c.y + k))
        p.addLine(to: CGPoint(x: c.x - r, y: c.y))
        p.addLine(to: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }
}
