import SwiftUI

/// Seven small rings for the current week. Tapping a day opens its details.
struct WeekStrip: View {
    let days: [DayProgress]
    let today: Date

    private var calendar: Calendar { .current }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(days) { day in
                let isToday = calendar.isDate(day.day, inSameDayAs: today)
                let isFuture = day.day > calendar.startOfDay(for: today)
                NavigationLink(value: day.day) {
                    VStack(spacing: 6) {
                        Text(calendar.veryShortSymbol(forWeekday: calendar.component(.weekday, from: day.day)))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isToday ? Color.accentColor : .secondary)
                        ZStack {
                            ProgressRing(progress: isFuture ? 0 : (day.rate ?? 0), lineWidth: 4)
                            if day.isPerfect {
                                Image(systemName: "checkmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.accentColor)
                            } else {
                                Text("\(calendar.component(.day, from: day.day))")
                                    .font(.caption.weight(isToday ? .bold : .regular))
                            }
                        }
                        .frame(width: 36, height: 36)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isToday ? Color.accentColor.opacity(0.12) : .clear)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(day.day.formatted(date: .complete, time: .omitted))
                .accessibilityValue("\(day.completed) of \(day.total) done")
            }
        }
        .padding(8)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
