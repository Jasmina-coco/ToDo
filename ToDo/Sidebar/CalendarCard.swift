import SwiftUI
import ToDoCore

struct CalendarCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let grid = CalendarGrid.monthGrid(for: model.shownMonth)
        let marks = model.marks(in: model.shownMonth)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Text(CalendarGrid.monthTitle(model.shownMonth))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                navButton("chevron.left", help: L("Oldingi oy")) { model.shiftMonth(-1) }
                navButton("chevron.right", help: L("Keyingi oy")) { model.shiftMonth(1) }
            }

            VStack(spacing: 4) {
                HStack(spacing: 2) {
                    ForEach(Array(CalendarGrid.weekdaySymbols().enumerated()), id: \.offset) { i, s in
                        let weekend = i >= 5
                        Text(s)
                            .font(.system(size: 12, weight: weekend ? .semibold : .medium))
                            .foregroundStyle(weekend ? Theme.weekendText : Theme.muted)
                            .frame(width: 38, height: 28)
                            .background(RoundedRectangle(cornerRadius: 8).fill(weekend ? Theme.weekendBg : .clear))
                    }
                }
                ForEach(grid, id: \.self) { week in
                    HStack(spacing: 2) {
                        ForEach(week, id: \.self) { cell in
                            DayCellView(cell: cell,
                                        isSelected: cell.date == model.selectedDay,
                                        isToday: Calendar.uz.isDateInToday(cell.date),
                                        mark: cell.inMonth ? marks[cell.date] : nil)
                                .tappable { withAnimation(.spring(duration: 0.3, bounce: 0.35)) { model.select(cell.date) } }
                        }
                    }
                }
            }
        }
        .padding(EdgeInsets(top: 16, leading: 14, bottom: 14, trailing: 14))
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.surface)
            .shadow(color: Color(hex: 0x4C2A80).opacity(0.06), radius: 7, y: 4))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.line))
        .hoverCard(radius: 18)
    }

    private func navButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Theme.softViolet))
        }
        .buttonStyle(.press)
        .help(help)
    }
}

struct DayCellView: View {
    let cell: DayCell
    let isSelected: Bool
    let isToday: Bool
    let mark: DayMark?
    @State private var hovering = false

    var body: some View {
        let day = Calendar.uz.component(.day, from: cell.date)
        VStack(spacing: 3) {
            Text("\(day)")
                .font(.system(size: 15, weight: isSelected || isToday ? .semibold : .medium))
                .foregroundStyle(textColor)
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
                .scaleEffect(hovering && mark != nil ? 1.5 : 1)
        }
        .frame(width: 38, height: 44)
        .background(RoundedRectangle(cornerRadius: 12).fill(background))
        .overlay {
            if isToday && !isSelected {
                RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.primary.opacity(0.6), lineWidth: 1.5)
            }
        }
        .shadow(color: Theme.primary.opacity(isSelected ? 0.35 : 0), radius: 6, y: 3)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .animation(.spring(duration: 0.25, bounce: 0.4), value: hovering)
    }

    private var textColor: Color {
        if isSelected { return .white }
        if !cell.inMonth { return cell.isWeekend ? Theme.outOfMonthWeekend : Theme.outOfMonth }
        return cell.isWeekend ? Theme.weekendText : Theme.ink
    }

    private var background: Color {
        if isSelected { return Theme.primary }
        if hovering { return Theme.softViolet }
        return cell.isWeekend ? Theme.weekendBg : .clear
    }

    private var dotColor: Color {
        switch mark {
        case .none: return .clear
        case .pending: return isSelected ? .white : Theme.primary
        case .allDone: return isSelected ? .white : Theme.allDone
        }
    }
}
