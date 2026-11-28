import SwiftData
import SwiftUI

/// Month view of every class. Tap a day to see and mark its classes.
struct CalendarScreen: View {
    @Query(sort: \Tuition.sortOrder) private var tuitions: [Tuition]
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    @State private var month = Date.now
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var showingAddClass = false

    private var calendar: Calendar { .current }

    var body: some View {
        let items = Agenda.items(on: selectedDay, tuitions: tuitions)
        let earned = items.filter { $0.occurrence.status == .completed }.reduce(Decimal(0)) { $0 + $1.tuition.rate }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    PeriodHeader(
                        title: month.formatted(.dateTime.month(.wide).year()),
                        onPrevious: { step(-1) },
                        onNext: { step(1) },
                        onToday: {
                            month = .now
                            selectedDay = calendar.startOfDay(for: .now)
                        }
                    )

                    MonthGrid(month: month, selectedDay: $selectedDay, tuitions: tuitions)
                        .padding(12)
                        .card(radius: 20)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            SectionHeader(
                                title: selectedDay.formatted(.dateTime.weekday(.wide).day().month(.wide)),
                                detail: items.isEmpty ? nil : "\(earned.money(currency)) earned"
                            )
                            Button {
                                showingAddClass = true
                            } label: {
                                Label("Add class", systemImage: "plus")
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                        if items.isEmpty {
                            Text("No classes on this day.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.muted)
                                .padding(.vertical, 6)
                        } else {
                            SessionList(items: items)
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Calendar")
            .sheet(isPresented: $showingAddClass) { AddClassSheet(initialDay: selectedDay) }
        }
        .tint(Theme.pink)
    }

    private func step(_ direction: Int) {
        month = calendar.date(byAdding: .month, value: direction, to: month) ?? month
        let interval = calendar.monthInterval(containing: month)
        if !interval.contains(selectedDay) {
            let today = calendar.startOfDay(for: .now)
            selectedDay = interval.contains(today) ? today : interval.start
        }
    }
}

/// Each day shows a dot per class, filled pink when done.
struct MonthGrid: View {
    let month: Date
    @Binding var selectedDay: Date
    let tuitions: [Tuition]

    private var calendar: Calendar { .current }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        let plans = tuitions.map { $0.plan(calendar: calendar) }
        let planner = SessionPlanner(calendar: calendar)
        let today = calendar.startOfDay(for: .now)
        let cells = calendar.monthGrid(for: month)

        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(calendar.orderedWeekdays, id: \.self) { weekday in
                    Text(calendar.veryShortSymbol(forWeekday: weekday))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        DayCell(
                            day: day,
                            occurrences: planner.occurrences(on: day, for: plans),
                            isToday: day == today,
                            isSelected: calendar.isDate(day, inSameDayAs: selectedDay)
                        )
                        .onTapGesture { selectedDay = day }
                    } else {
                        Color.clear.frame(height: 50)
                    }
                }
            }
        }
    }
}

private struct DayCell: View {
    let day: Date
    let occurrences: [Occurrence]
    let isToday: Bool
    let isSelected: Bool

    var body: some View {
        let done = occurrences.filter { $0.status == .completed }.count
        VStack(spacing: 4) {
            Text("\(Calendar.current.component(.day, from: day))")
                .font(.callout.weight(isToday ? .bold : .medium))
                .foregroundStyle(isSelected ? Theme.onPink : (isToday ? Theme.pink : Theme.ink))
            HStack(spacing: 2) {
                ForEach(Array(occurrences.prefix(4).enumerated()), id: \.offset) { _, occurrence in
                    Circle()
                        .fill(dotColor(occurrence.status))
                        .overlay(Circle().strokeBorder(dotStroke(occurrence.status), lineWidth: 1))
                        .frame(width: 6, height: 6)
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? Theme.pink : (isToday ? Theme.pinkSoft : Color.clear))
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(occurrences.isEmpty ? "No classes" : "\(done) of \(occurrences.count) classes done")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func dotColor(_ status: SessionStatus) -> Color {
        if isSelected { return status == .completed ? Color.white : Color.white.opacity(0.0) }
        switch status {
        case .completed: return Theme.done
        case .postponed: return Theme.postponed
        case .cancelled: return Theme.cancelled.opacity(0.5)
        case .pending: return Color.clear
        }
    }

    private func dotStroke(_ status: SessionStatus) -> Color {
        if isSelected { return Color.white }
        return status == .pending ? Theme.pink : Color.clear
    }
}
