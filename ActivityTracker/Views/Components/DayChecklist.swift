import SwiftData
import SwiftUI

/// The activities for one day, each completable with a single tap.
struct DayChecklist: View {
    let day: Date
    let activities: [Activity]
    var showUnscheduled = true

    @Environment(\.modelContext) private var context
    @State private var tapCount = 0
    @State private var editing: Activity?

    private var calendar: Calendar { .current }
    private var isFuture: Bool { calendar.startOfDay(for: day) > calendar.startOfDay(for: .now) }

    var body: some View {
        let scheduled = activities.filter { $0.isScheduled(on: day, calendar: calendar) }.sorted(by: Activity.dayOrder)
        let others = activities.filter { !$0.isScheduled(on: day, calendar: calendar) }

        VStack(alignment: .leading, spacing: 10) {
            if scheduled.isEmpty {
                Text("Nothing scheduled for this day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            }
            ForEach(scheduled) { row(for: $0) }

            if showUnscheduled && !others.isEmpty && !isFuture {
                SectionHeader(title: "Other activities", detail: "Did one anyway? Tap it.")
                    .padding(.top, 8)
                ForEach(others) { row(for: $0) }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: tapCount)
        .sheet(item: $editing) { ActivityEditorView(activity: $0) }
    }

    private func row(for activity: Activity) -> some View {
        ActivityRow(
            activity: activity,
            isCompleted: activity.isCompleted(on: day, calendar: calendar),
            subtitle: activity.timeDescription
        ) {
            withAnimation(.snappy) {
                activity.toggleCompletion(on: day, in: context, calendar: calendar)
            }
            tapCount += 1
        }
        .disabled(isFuture)
        .opacity(isFuture ? 0.6 : 1)
        .contextMenu {
            Button("Edit", systemImage: "pencil") { editing = activity }
        }
    }
}
