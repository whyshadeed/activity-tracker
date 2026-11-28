import SwiftData
import SwiftUI

/// Everything about one day: progress, the checklist, and calendar events.
struct DayDetailView: View {
    let day: Date

    @Environment(CalendarService.self) private var calendarService
    @Query(filter: #Predicate<Activity> { $0.isArchived == false }, sort: \Activity.sortOrder)
    private var activities: [Activity]

    var body: some View {
        let progress = ProgressCalculator().progress(on: day, for: activities.map { $0.snapshot() })
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 16) {
                    ProgressRing(progress: progress.rate ?? 0, lineWidth: 10)
                        .frame(width: 64, height: 64)
                    VStack(alignment: .leading) {
                        Text("\(progress.completed) of \(progress.total) done")
                            .font(.title3.bold())
                        Text(progress.rate.percentText)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                DayChecklist(day: day, activities: activities)

                if calendarService.hasAccess {
                    SectionHeader(title: "Calendar")
                    CalendarEventsList(day: day)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month().day()))
        .navigationBarTitleDisplayMode(.inline)
    }
}
