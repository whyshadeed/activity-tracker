import SwiftUI

/// Events from the user's calendars for one day (read-only).
struct CalendarEventsList: View {
    let day: Date
    @Environment(CalendarService.self) private var calendarService

    var body: some View {
        let events = calendarService.events(on: day)
        VStack(alignment: .leading, spacing: 8) {
            if events.isEmpty {
                Text("No calendar events.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(events) { event in
                HStack(spacing: 12) {
                    Capsule()
                        .fill(event.color)
                        .frame(width: 4, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text(timeText(event))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func timeText(_ event: CalendarEventItem) -> String {
        let calendarName = event.calendarTitle.isEmpty ? "" : " · \(event.calendarTitle)"
        if event.isAllDay { return "All day" + calendarName }
        let start = event.start.formatted(date: .omitted, time: .shortened)
        let end = event.end.formatted(date: .omitted, time: .shortened)
        return "\(start) – \(end)" + calendarName
    }
}
