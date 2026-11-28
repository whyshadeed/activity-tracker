import Foundation

/// One weekly class time, e.g. Monday at 5:00 PM.
struct RoutineSlot: Hashable, Codable, Sendable, Comparable {
    /// 1 = Sunday … 7 = Saturday (same as `Calendar`).
    var weekday: Int
    /// Minutes after midnight.
    var minuteOfDay: Int

    /// Monday-first ordering for display.
    private var sortKey: (Int, Int) { ((weekday + 5) % 7, minuteOfDay) }

    static func < (lhs: RoutineSlot, rhs: RoutineSlot) -> Bool { lhs.sortKey < rhs.sortKey }

    /// Stored as "2@1020,4@1020" so SwiftData keeps a plain string.
    static func encode(_ slots: [RoutineSlot]) -> String {
        Array(Set(slots)).sorted().map { "\($0.weekday)@\($0.minuteOfDay)" }.joined(separator: ",")
    }

    static func decode(_ raw: String) -> [RoutineSlot] {
        raw.split(separator: ",").compactMap { part in
            let pieces = part.split(separator: "@")
            guard pieces.count == 2, let day = Int(pieces[0]), let minute = Int(pieces[1]),
                  (1...7).contains(day), (0..<1440).contains(minute) else { return nil }
            return RoutineSlot(weekday: day, minuteOfDay: minute)
        }.sorted()
    }

    /// "Mon, Wed · 5:00 PM" — one group per distinct time.
    static func describe(_ slots: [RoutineSlot], calendar: Calendar = .current) -> String {
        guard !slots.isEmpty else { return "No routine set" }
        let byTime = Dictionary(grouping: slots, by: \.minuteOfDay)
        return byTime.keys.sorted().map { minute in
            let days = byTime[minute, default: []].sorted().map { calendar.shortSymbol(forWeekday: $0.weekday) }
            return "\(days.joined(separator: ", ")) · \(TimeText.format(minute, calendar: calendar))"
        }.joined(separator: "; ")
    }
}

enum TimeText {
    static func format(_ minuteOfDay: Int, calendar: Calendar = .current) -> String {
        let date = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: Date(timeIntervalSinceReferenceDate: 0)) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    static func minute(of date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    static func date(_ minuteOfDay: Int, on day: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day) ?? day
    }
}
