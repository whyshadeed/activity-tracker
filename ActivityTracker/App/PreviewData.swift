import Foundation
import SwiftData

/// Sample data for SwiftUI previews only.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: Tuition.self, Session.self, configurations: config)
        let context = container.mainContext
        let calendar = Calendar.current
        let start = calendar.addingDays(-45, to: calendar.startOfDay(for: .now))
        let samples: [(String, String, Decimal, TuitionColor, [RoutineSlot])] = [
            ("Aarav", "Grade 9 Maths", 600, .rose, [RoutineSlot(weekday: 2, minuteOfDay: 960), RoutineSlot(weekday: 4, minuteOfDay: 960)]),
            ("Meera", "Grade 6 Science", 500, .periwinkle, [RoutineSlot(weekday: 3, minuteOfDay: 1050), RoutineSlot(weekday: 6, minuteOfDay: 1050)]),
            ("Kabir", "A-level Physics", 900, .teal, [RoutineSlot(weekday: 7, minuteOfDay: 600)]),
        ]
        for (index, sample) in samples.enumerated() {
            let tuition = Tuition(name: sample.0, detail: sample.1, rate: sample.2, color: sample.3, slots: sample.4, startDate: start, sortOrder: index)
            context.insert(tuition)
            let plan = tuition.plan(calendar: calendar)
            let past = DateInterval(start: start, end: calendar.startOfDay(for: .now))
            for (n, occurrence) in SessionPlanner(calendar: calendar).occurrences(in: past, for: plan).enumerated() where n % 5 != 4 {
                let session = Session(day: occurrence.day, minuteOfDay: occurrence.minuteOfDay, isExtra: false, status: n % 9 == 3 ? .postponed : .completed)
                context.insert(session)
                session.tuition = tuition
            }
        }
        return container
    }()
}
