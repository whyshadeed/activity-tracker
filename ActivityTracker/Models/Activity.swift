import Foundation
import SwiftData

@Model
final class Activity {
    var id: UUID = UUID()
    var name: String = ""
    var symbol: String = "star.fill"
    var colorName: String = "blue"
    /// Weekday numbers, 1 = Sunday … 7 = Saturday.
    var weekdays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    var hasTime: Bool = false
    /// Minutes after midnight, used when `hasTime` is true.
    var minuteOfDay: Int = 480
    var durationMinutes: Int = 30
    var sortOrder: Int = 0
    var isArchived: Bool = false
    var createdAt: Date = Date.now
    var syncToCalendar: Bool = false
    var calendarEventID: String?

    @Relationship(deleteRule: .cascade, inverse: \Completion.activity)
    var completions: [Completion]? = []

    init(
        name: String,
        symbol: String,
        color: ActivityColor,
        weekdays: Set<Int>,
        hasTime: Bool = false,
        minuteOfDay: Int = 480,
        durationMinutes: Int = 30,
        sortOrder: Int = 0,
        syncToCalendar: Bool = false
    ) {
        self.name = name
        self.symbol = symbol
        self.colorName = color.rawValue
        self.weekdays = weekdays.sorted()
        self.hasTime = hasTime
        self.minuteOfDay = minuteOfDay
        self.durationMinutes = durationMinutes
        self.sortOrder = sortOrder
        self.syncToCalendar = syncToCalendar
        self.createdAt = .now
    }
}

extension Activity {
    var color: ActivityColor { ActivityColor(rawValue: colorName) ?? .blue }
    var weekdaySet: Set<Int> { Set(weekdays) }
    var scheduleDescription: String { Schedule.describe(weekdaySet) }

    func time(on day: Date, calendar: Calendar = .current) -> Date? {
        guard hasTime else { return nil }
        return calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day)
    }

    var timeDescription: String? {
        time(on: .now)?.formatted(date: .omitted, time: .shortened)
    }

    func isScheduled(on day: Date, calendar: Calendar = .current) -> Bool {
        ProgressCalculator(calendar: calendar).isScheduled(snapshot(calendar: calendar), on: day)
    }

    func completion(on day: Date, calendar: Calendar = .current) -> Completion? {
        let target = calendar.startOfDay(for: day)
        return (completions ?? []).first { calendar.isDate($0.day, inSameDayAs: target) }
    }

    func isCompleted(on day: Date, calendar: Calendar = .current) -> Bool {
        completion(on: day, calendar: calendar) != nil
    }

    func snapshot(calendar: Calendar = .current) -> ActivitySnapshot {
        ActivitySnapshot(
            id: id,
            weekdays: weekdaySet,
            startDay: createdAt,
            completedDays: Set((completions ?? []).map(\.day)),
            calendar: calendar
        )
    }

    /// One tap: marks the activity done for the day, or undoes it.
    func toggleCompletion(on day: Date, in context: ModelContext, calendar: Calendar = .current) {
        if let existing = completion(on: day, calendar: calendar) {
            completions?.removeAll { $0 === existing }
            context.delete(existing)
        } else {
            let completion = Completion(day: calendar.startOfDay(for: day))
            context.insert(completion)
            completion.activity = self
        }
        try? context.save()
    }

    /// Timed activities first in time order, then the rest in the user's order.
    static func dayOrder(_ a: Activity, _ b: Activity) -> Bool {
        (a.hasTime ? a.minuteOfDay : Int.max, a.sortOrder) < (b.hasTime ? b.minuteOfDay : Int.max, b.sortOrder)
    }
}
