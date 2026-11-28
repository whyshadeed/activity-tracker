import SwiftData
import SwiftUI

/// One row per activity, one column per day. Tap a circle to tick it off.
struct WeekGrid: View {
    let week: Date
    @Binding var selectedDay: Date
    let activities: [Activity]

    @Environment(\.modelContext) private var context
    @State private var tapCount = 0

    private var calendar: Calendar { .current }

    var body: some View {
        let days = calendar.days(in: calendar.weekInterval(containing: week))
        let today = calendar.startOfDay(for: .now)
        let calculator = ProgressCalculator(calendar: calendar)
        let snapshots = activities.map { $0.snapshot(calendar: calendar) }

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) {
                ForEach(days, id: \.self) { day in
                    let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
                    Button {
                        selectedDay = day
                    } label: {
                        VStack(spacing: 2) {
                            Text(calendar.veryShortSymbol(forWeekday: calendar.component(.weekday, from: day)))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text("\(calendar.component(.day, from: day))")
                                .font(.callout.weight(day == today ? .bold : .regular))
                                .foregroundStyle(day == today ? Color.accentColor : Color.primary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? Color.accentColor.opacity(0.15) : .clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if activities.isEmpty {
                Text("Add activities to see them here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(activities) { activity in
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text(activity.name).font(.subheadline.weight(.semibold))
                    } icon: {
                        Image(systemName: activity.symbol).foregroundStyle(activity.color.color)
                    }
                    HStack(spacing: 4) {
                        ForEach(days, id: \.self) { day in
                            cell(activity: activity, day: day, today: today)
                        }
                    }
                }
            }

            if !activities.isEmpty {
                Divider()
                HStack(spacing: 4) {
                    ForEach(days, id: \.self) { day in
                        let progress = calculator.progress(on: day, for: snapshots)
                        Text(day > today || progress.total == 0 ? "–" : "\(progress.completed)/\(progress.total)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(progress.isPerfect ? Color.accentColor : .secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: tapCount)
    }

    @ViewBuilder
    private func cell(activity: Activity, day: Date, today: Date) -> some View {
        let done = activity.isCompleted(on: day, calendar: calendar)
        let scheduled = activity.isScheduled(on: day, calendar: calendar)
        let isFuture = day > today
        let tint = activity.color.color

        Button {
            withAnimation(.snappy) {
                activity.toggleCompletion(on: day, in: context, calendar: calendar)
            }
            tapCount += 1
        } label: {
            ZStack {
                if done {
                    Circle().fill(tint)
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                } else if scheduled {
                    Circle()
                        .strokeBorder(tint.opacity(isFuture ? 0.35 : 0.8), style: StrokeStyle(lineWidth: 2, dash: isFuture ? [3, 3] : []))
                } else {
                    Circle()
                        .fill(Color.secondary.opacity(0.25))
                        .frame(width: 6, height: 6)
                }
            }
            .frame(width: 30, height: 30)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        .accessibilityLabel("\(activity.name), \(day.formatted(.dateTime.weekday(.wide)))")
        .accessibilityValue(done ? "Done" : (scheduled ? "Not done" : "Not scheduled"))
    }
}
