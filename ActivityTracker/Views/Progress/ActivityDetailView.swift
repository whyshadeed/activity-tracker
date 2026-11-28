import SwiftData
import SwiftUI

/// One activity's full record: streaks, totals, a 16-week history and recent completions.
struct ActivityDetailView: View {
    let activity: Activity

    @Environment(\.dismiss) private var dismiss
    @State private var editing = false

    private var calendar: Calendar { .current }

    var body: some View {
        if activity.isDeleted || activity.modelContext == nil {
            ContentUnavailableView("Activity deleted", systemImage: "trash")
        } else {
            content
        }
    }

    private var content: some View {
        let calculator = ProgressCalculator(calendar: calendar)
        let snapshot = activity.snapshot(calendar: calendar)
        let today = Date.now
        let last30 = DateInterval(start: calendar.addingDays(-29, to: calendar.startOfDay(for: today)), end: calendar.addingDays(1, to: calendar.startOfDay(for: today)))
        let recent = (activity.completions ?? []).sorted { $0.day > $1.day }.prefix(10)

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    ActivityIcon(symbol: activity.symbol, color: activity.color.color, size: 56)
                    VStack(alignment: .leading) {
                        Text(activity.name)
                            .font(.title2.bold())
                        Text([activity.scheduleDescription, activity.timeDescription].compactMap { $0 }.joined(separator: " · "))
                            .foregroundStyle(.secondary)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(title: "Current streak", value: "\(calculator.currentStreak(for: snapshot, today: today))", symbol: "flame.fill", tint: .orange)
                    StatTile(title: "Best streak", value: "\(calculator.bestStreak(for: snapshot, today: today))", symbol: "trophy.fill", tint: .yellow)
                    StatTile(title: "Last 30 days", value: calculator.summary(in: last30, for: [snapshot], today: today).rate.percentText, symbol: "chart.pie.fill", tint: activity.color.color)
                    StatTile(title: "Total done", value: "\(snapshot.completedDays.count)", symbol: "checkmark.circle.fill", tint: .green)
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Last 16 weeks")
                    HistoryHeatmap(activity: snapshot, tint: activity.color.color, today: today)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "Recent")
                    if recent.isEmpty {
                        Text("Not completed yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(Array(recent), id: \.persistentModelID) { completion in
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(activity.color.color)
                            Text(completion.day.formatted(.dateTime.weekday(.abbreviated).month().day()))
                            Spacer()
                            Text("ticked \(completion.completedAt.formatted(date: .omitted, time: .shortened))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(activity.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { editing = true }
        }
        .sheet(isPresented: $editing, onDismiss: {
            if activity.isDeleted || activity.modelContext == nil { dismiss() }
        }) {
            ActivityEditorView(activity: activity)
        }
    }
}

private struct HistoryHeatmap: View {
    let activity: ActivitySnapshot
    let tint: Color
    let today: Date

    private let weeks = 16
    private var calendar: Calendar { .current }

    var body: some View {
        if activity.isDeleted || activity.modelContext == nil {
            ContentUnavailableView("Activity deleted", systemImage: "trash")
        } else {
            content
        }
    }

    private var content: some View {
        let calculator = ProgressCalculator(calendar: calendar)
        let lastDay = calendar.startOfDay(for: today)
        let firstWeek = calendar.date(byAdding: .weekOfYear, value: -(weeks - 1), to: calendar.weekInterval(containing: today).start) ?? lastDay

        HStack(alignment: .top, spacing: 3) {
            VStack(spacing: 3) {
                ForEach(calendar.orderedWeekdays, id: \.self) { weekday in
                    Text(calendar.veryShortSymbol(forWeekday: weekday))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .frame(width: 12, height: 14)
                }
            }
            ForEach(0..<weeks, id: \.self) { week in
                VStack(spacing: 3) {
                    ForEach(0..<7, id: \.self) { offset in
                        let day = calendar.addingDays(week * 7 + offset, to: firstWeek)
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(color(for: day, lastDay: lastDay, calculator: calculator))
                            .frame(height: 14)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("History for the last 16 weeks")
    }

    private func color(for day: Date, lastDay: Date, calculator: ProgressCalculator) -> Color {
        if day > lastDay { return .clear }
        if calculator.isCompleted(activity, on: day) { return tint }
        if calculator.isScheduled(activity, on: day) { return Color.secondary.opacity(day == lastDay ? 0.15 : 0.3) }
        return Color.secondary.opacity(0.08)
    }
}
