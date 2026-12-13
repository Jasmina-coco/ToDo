import SwiftUI
import ToDoCore

/// A compact month calendar for "Other day": same look as the sidebar calendar, weekends in pink.
struct MiniMonthPicker: View {
    @Binding var selection: Date
    var onPick: () -> Void
    @State private var month: Date = .now
    private let cal = Calendar.uz

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(CalendarGrid.monthTitle(month)).font(.system(size: 13, weight: .semibold))
                Spacer()
                arrow("chevron.left") { shift(-1) }
                arrow("chevron.right") { shift(1) }
            }
            let symbols = CalendarGrid.weekdaySymbols()
            HStack(spacing: 2) {
                ForEach(0..<7, id: \.self) { i in
                    Text(symbols[i]).font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(i >= 5 ? Theme.weekendText : Theme.muted)
                        .frame(width: 30)
                }
            }
            ForEach(CalendarGrid.monthGrid(for: month), id: \.self) { week in
                HStack(spacing: 2) {
                    ForEach(week, id: \.self) { cell in dayButton(cell) }
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.windowBg))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
        .onAppear { month = selection }
    }

    private func dayButton(_ cell: DayCell) -> some View {
        let selected = cal.isDate(cell.date, inSameDayAs: selection)
        let today = cal.isDateInToday(cell.date)
        return Button { selection = cell.date; onPick() } label: {
            Text("\(cal.component(.day, from: cell.date))")
                .font(.system(size: 12, weight: selected || today ? .bold : .medium))
                .foregroundStyle(selected ? .white
                                 : !cell.inMonth ? Theme.muted.opacity(0.5)
                                 : cell.isWeekend ? Theme.weekendText : Theme.ink)
                .frame(width: 30, height: 24)
                .background(RoundedRectangle(cornerRadius: 7)
                    .fill(selected ? Theme.primary : cell.isWeekend && cell.inMonth ? Theme.weekendBg : .clear))
                .overlay(RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(today && !selected ? Theme.primary : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.press)
    }

    private func arrow(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                .frame(width: 24, height: 22)
                .background(Circle().fill(Theme.chipBg))
        }
        .buttonStyle(.press)
    }

    private func shift(_ delta: Int) {
        month = cal.date(byAdding: .month, value: delta, to: month) ?? month
    }
}

/// "Soat − 09 +  :  Daqiqa − 30 +": big numbers and plain buttons, nothing to type.
struct TimeStepper: View {
    @Binding var hour: Int
    @Binding var minute: Int

    var body: some View {
        HStack(spacing: 14) {
            part(L("Soat"), value: hour, minus: { hour = (hour + 23) % 24 }, plus: { hour = (hour + 1) % 24 })
            Text(":").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundStyle(Theme.muted)
                .padding(.top, 12)
            part(L("Daqiqa"), value: minute,
                 minus: { minute = (minute + 55) / 5 * 5 % 60 },
                 plus: { minute = (minute / 5 * 5 + 5) % 60 })
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.softViolet.opacity(0.6)))
    }

    private func part(_ label: String, value: Int, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                round("minus", minus)
                Text(String(format: "%02d", value))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.primaryDark)
                    .frame(width: 40)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.15), value: value)
                round("plus", plus)
            }
        }
    }

    private func round(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.primary)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Theme.surface))
                .overlay(Circle().strokeBorder(Theme.primary.opacity(0.25)))
        }
        .buttonStyle(.press)
        .buttonRepeatBehavior(.enabled)  // hold to scroll through numbers
    }
}
