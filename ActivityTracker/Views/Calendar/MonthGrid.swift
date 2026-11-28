import SwiftUI

/// A month of days, each shaded by how much got done.
struct MonthGrid: View {
    let month: Date
    @Binding var selectedDay: Date
    let activities: [Activity]
    let eventDays: Set<Date>

    private var calendar: Calendar { .current }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        let calculator = ProgressCalculator(calendar: calendar)
        let snapshots = activities.map { $0.snapshot(calendar: calendar) }
        let today = calendar.startOfDay(for: .now)
        let cells = calendar.monthGrid(for: month)

        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(calendar.orderedWeekdays, id: \.self) { weekday in
                    Text(calendar.veryShortSymbol(forWeekday: weekday))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        DayCell(
                            day: day,
                            progress: calculator.progress(on: day, for: snapshots),
                            isToday: day == today,
                            isFuture: day > today,
                            isSelected: calendar.isDate(day, inSameDayAs: selectedDay),
                            hasEvents: eventDays.contains(day)
                        )
                        .onTapGesture { selectedDay = day }
                    } else {
                        Color.clear.frame(height: 46)
                    }
                }
            }

            HStack(spacing: 6) {
                Text("Less")
                ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.accentColor.opacity(0.12 + level * 0.78))
                        .frame(width: 12, height: 12)
                }
                Text("More")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.top, 4)
        }
    }
}

private struct DayCell: View {
    let day: Date
    let progress: DayProgress
    let isToday: Bool
    let isFuture: Bool
    let isSelected: Bool
    let hasEvents: Bool

    private var fill: Color {
        guard !isFuture, let rate = progress.rate else { return Color(.tertiarySystemFill).opacity(0.5) }
        return Color.accentColor.opacity(0.12 + rate * 0.78)
    }

    var body: some View {
        let rate = isFuture ? nil : progress.rate
        VStack(spacing: 2) {
            Text("\(Calendar.current.component(.day, from: day))")
                .font(.callout.weight(isToday ? .bold : .medium))
                .foregroundStyle((rate ?? 0) > 0.6 ? Color.white : Color.primary)
            Circle()
                .fill(hasEvents ? Color.secondary : .clear)
                .frame(width: 4, height: 4)
        }
        .frame(maxWidth: .infinity, minHeight: 46)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(fill))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isSelected ? Color.primary : (isToday ? Color.accentColor : .clear), lineWidth: 2)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(isFuture ? "Upcoming" : "\(progress.completed) of \(progress.total) done")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
