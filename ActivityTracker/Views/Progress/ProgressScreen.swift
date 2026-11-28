import Charts
import SwiftData
import SwiftUI

/// Weekly and monthly records: totals, a daily chart and per-activity breakdowns.
struct ProgressScreen: View {
    enum Period: String, CaseIterable, Identifiable {
        case week = "Week"
        case month = "Month"
        var id: String { rawValue }
    }

    @Query(filter: #Predicate<Activity> { $0.isArchived == false }, sort: \Activity.sortOrder)
    private var activities: [Activity]

    @State private var period: Period = .week
    @State private var anchor = Date.now

    private var calendar: Calendar { .current }

    private var interval: DateInterval {
        period == .week ? calendar.weekInterval(containing: anchor) : calendar.monthInterval(containing: anchor)
    }

    var body: some View {
        let calculator = ProgressCalculator(calendar: calendar)
        let snapshots = activities.map { $0.snapshot(calendar: calendar) }
        let today = Date.now
        let summary = calculator.summary(in: interval, for: snapshots, today: today)
        let daily = calculator.dailyProgress(in: interval, for: snapshots)
        let bestCurrentStreak = snapshots.map { calculator.currentStreak(for: $0, today: today) }.max() ?? 0

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Period", selection: $period) {
                        ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    PeriodHeader(title: title, onPrevious: { step(-1) }, onNext: { step(1) }, onToday: { anchor = .now })

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        StatTile(title: "Completion", value: summary.rate.percentText, symbol: "chart.pie.fill")
                        StatTile(title: "Done", value: "\(summary.completed)/\(summary.total)", symbol: "checkmark.circle.fill", tint: .green)
                        StatTile(title: "Perfect days", value: "\(summary.perfectDays)", symbol: "star.fill", tint: .yellow)
                        StatTile(title: "Best streak now", value: "\(bestCurrentStreak)", symbol: "flame.fill", tint: .orange)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Daily completion")
                        DailyChart(days: daily, period: period, today: today)
                            .frame(height: 180)
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "By activity", detail: "Tap one for its full history.")
                        if activities.isEmpty {
                            Text("No activities yet.")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(activities) { activity in
                            let snapshot = activity.snapshot(calendar: calendar)
                            NavigationLink(value: activity) {
                                ActivityProgressRow(
                                    activity: activity,
                                    summary: calculator.summary(in: interval, for: [snapshot], today: today),
                                    streak: calculator.currentStreak(for: snapshot, today: today)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progress")
            .navigationDestination(for: Activity.self) { ActivityDetailView(activity: $0) }
        }
    }

    private var title: String {
        switch period {
        case .month:
            return anchor.formatted(.dateTime.month(.wide).year())
        case .week:
            let start = interval.start
            let end = calendar.addingDays(-1, to: interval.end)
            return "\(start.formatted(.dateTime.month(.abbreviated).day())) – \(end.formatted(.dateTime.month(.abbreviated).day()))"
        }
    }

    private func step(_ direction: Int) {
        let component: Calendar.Component = period == .month ? .month : .weekOfYear
        anchor = calendar.date(byAdding: component, value: direction, to: anchor) ?? anchor
    }
}

private struct DailyChart: View {
    let days: [DayProgress]
    let period: ProgressScreen.Period
    let today: Date

    var body: some View {
        let lastDay = Calendar.current.startOfDay(for: today)
        Chart(days) { day in
            BarMark(
                x: .value("Day", day.day, unit: .day),
                y: .value("Completion", day.day > lastDay ? 0 : (day.rate ?? 0) * 100)
            )
            .foregroundStyle(day.isPerfect ? Color.green.gradient : Color.accentColor.gradient)
            .cornerRadius(4)
        }
        .chartYScale(domain: 0.0...100.0)
        .chartYAxis {
            AxisMarks(values: [0.0, 50.0, 100.0]) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let percent = value.as(Double.self) { Text("\(Int(percent))%") }
                }
            }
        }
        .chartXAxis {
            if period == .week {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            } else {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day())
                }
            }
        }
        .accessibilityLabel("Daily completion chart")
    }
}

private struct ActivityProgressRow: View {
    let activity: Activity
    let summary: PeriodSummary
    let streak: Int

    var body: some View {
        HStack(spacing: 14) {
            ActivityIcon(symbol: activity.symbol, color: activity.color.color)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(activity.name)
                        .font(.headline)
                    Spacer()
                    Text(summary.rate.percentText)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                }
                ProgressView(value: summary.rate ?? 0)
                    .tint(activity.color.color)
                HStack {
                    Text("\(summary.completed) of \(summary.total) done")
                    Spacer()
                    if streak > 0 {
                        Label("\(streak)", systemImage: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
    }
}
