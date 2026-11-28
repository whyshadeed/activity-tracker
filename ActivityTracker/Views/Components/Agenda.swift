import Foundation

/// A class paired with its tuition, ready to show.
struct SessionItem: Identifiable {
    let occurrence: Occurrence
    let tuition: Tuition

    var id: String { occurrence.id }
}

@MainActor
enum Agenda {
    static func items(on day: Date, tuitions: [Tuition], calendar: Calendar = .current) -> [SessionItem] {
        let planner = SessionPlanner(calendar: calendar)
        return tuitions
            .flatMap { tuition in planner.occurrences(on: day, for: tuition.plan(calendar: calendar)).map { SessionItem(occurrence: $0, tuition: tuition) } }
            .sorted { ($0.occurrence.minuteOfDay, $0.tuition.sortOrder) < ($1.occurrence.minuteOfDay, $1.tuition.sortOrder) }
    }

    /// Routine classes from the last `days` days that still need a status.
    static func unmarked(tuitions: [Tuition], today: Date = .now, days: Int = 14, calendar: Calendar = .current) -> [SessionItem] {
        let byID = Dictionary(uniqueKeysWithValues: tuitions.map { ($0.id, $0) })
        return SessionPlanner(calendar: calendar)
            .unmarked(before: today, lookbackDays: days, for: tuitions.map { $0.plan(calendar: calendar) })
            .compactMap { occurrence in byID[occurrence.tuitionID].map { SessionItem(occurrence: occurrence, tuition: $0) } }
    }
}
