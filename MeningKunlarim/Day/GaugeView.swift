import SwiftUI

/// Half-circle progress gauge (violet → pink) with "n/m" in the middle.
struct GaugeView: View {
    let fraction: Double
    let label: String
    @State private var shown: Double = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            HalfArc()
                .stroke(Theme.gaugeTrack, style: StrokeStyle(lineWidth: 10, lineCap: .round))
            HalfArc()
                .trim(from: 0, to: max(0.001, shown))
                .stroke(LinearGradient(colors: [Theme.primary, Theme.pink], startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .opacity(shown > 0.001 ? 1 : 0)
            Text(label)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.primaryDark)
                .contentTransition(.numericText())
                .offset(y: 4)
        }
        .frame(width: 104, height: 62)
        .onAppear { withAnimation(.spring(duration: 1.2, bounce: 0.15)) { shown = fraction } }
        .onChange(of: fraction) { _, new in
            withAnimation(.spring(duration: 0.9, bounce: 0.2)) { shown = new }
        }
        .accessibilityElement()
        .accessibilityLabel("Bajarildi \(label)")
    }
}

/// Semicircle from the left end, over the top, to the right end of a 104×62 box.
nonisolated struct HalfArc: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = (rect.width - 24) / 2
        p.addArc(center: CGPoint(x: rect.midX, y: rect.maxY - 10), radius: r,
                 startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        return p
    }
}
