import SwiftUI
import KunlarimCore

struct DayHeader: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let day = model.selectedDay
        let stats = model.stats(on: day)

        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(subtitle(for: day))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(hex: 0x7C3AED))
                Text(CalendarGrid.dayTitle(day))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
            }
            Spacer()
            HStack(spacing: 14) {
                Text(uchqunMessage(stats))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.primaryDark)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12,
                                                       bottomTrailingRadius: 4, topTrailingRadius: 12).fill(.white))
                    .overlay(UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12,
                                                    bottomTrailingRadius: 4, topTrailingRadius: 12)
                        .strokeBorder(Theme.gaugeTrack))
                    .id(uchqunMessage(stats))
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                UchqunView(mood: Mood.from(stats), size: 56)
                GaugeView(fraction: stats.fraction, label: "\(stats.done)/\(stats.total)")
            }
            .animation(.easeOut(duration: 0.25), value: uchqunMessage(stats))
        }
    }

    private func subtitle(for day: Date) -> String {
        let cal = Calendar.uz
        let weekday = CalendarGrid.weekdayName(day)
        if cal.isDateInToday(day) { return "\(L("Bugun")) · \(weekday)" }
        if cal.isDateInTomorrow(day) { return "\(L("Ertaga")) · \(weekday)" }
        if cal.isDateInYesterday(day) { return "\(L("Kecha")) · \(weekday)" }
        return weekday.prefix(1).uppercased() + weekday.dropFirst()
    }
}
