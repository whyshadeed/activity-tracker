import SwiftData
import SwiftUI

/// Month and week calendars of your progress. Tap a day to see and update it.
struct CalendarScreen: View {
    enum Mode: String, CaseIterable, Identifiable {
        case month = "Month"
        case week = "Week"
        var id: String { rawValue }
    }

    @Environment(CalendarService.self) private var calendarService
    @Query(filter: #Predicate<Activity> { $0.isArchived == false }, sort: \Activity.sortOrder)
    private var activities: [Activity]

    @State private var mode: Mode = .month
    @State private var anchor = Date.now
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)

    private var calendar: Calendar { .current }

    private var interval: DateInterval {
        mode == .month ? calendar.monthInterval(containing: anchor) : calendar.weekInterval(containing: anchor)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("View", selection: $mode) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    PeriodHeader(title: title, onPrevious: { step(-1) }, onNext: { step(1) }, onToday: goToToday)

                    Group {
                        switch mode {
                        case .month:
                            MonthGrid(
                                month: anchor,
                                selectedDay: $selectedDay,
                                activities: activities,
                                eventDays: calendarService.daysWithEvents(in: interval)
                            )
                        case .week:
                            WeekGrid(week: anchor, selectedDay: $selectedDay, activities: activities)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            SectionHeader(title: selectedDay.formatted(.dateTime.weekday(.wide).month().day()))
                            NavigationLink(value: selectedDay) {
                                Text("Details")
                                    .font(.subheadline)
                            }
                        }
                        DayChecklist(day: selectedDay, activities: activities)
                        if calendarService.hasAccess {
                            CalendarEventsList(day: selectedDay)
                                .padding(.top, 6)
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Calendar")
            .navigationDestination(for: Date.self) { DayDetailView(day: $0) }
            .onChange(of: mode) { _, _ in anchor = selectedDay }
        }
    }

    private var title: String {
        switch mode {
        case .month:
            return anchor.formatted(.dateTime.month(.wide).year())
        case .week:
            let start = interval.start
            let end = calendar.addingDays(-1, to: interval.end)
            return "\(start.formatted(.dateTime.month(.abbreviated).day())) – \(end.formatted(.dateTime.month(.abbreviated).day()))"
        }
    }

    private func step(_ direction: Int) {
        let component: Calendar.Component = mode == .month ? .month : .weekOfYear
        anchor = calendar.date(byAdding: component, value: direction, to: anchor) ?? anchor
        let newInterval = interval
        if !newInterval.contains(selectedDay) {
            let today = calendar.startOfDay(for: .now)
            selectedDay = newInterval.contains(today) ? today : newInterval.start
        }
    }

    private func goToToday() {
        anchor = .now
        selectedDay = calendar.startOfDay(for: .now)
    }
}

struct PeriodHeader: View {
    let title: String
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onToday: () -> Void

    var body: some View {
        HStack {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Previous")

            Spacer()
            Text(title)
                .font(.headline)
            Spacer()

            Button(action: onNext) {
                Image(systemName: "chevron.right")
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Next")

            Button("Today", action: onToday)
                .font(.subheadline)
        }
    }
}
