import Foundation

extension Calendar {
    /// Weekday numbers (1 = Sunday … 7 = Saturday) ordered from the locale's first weekday.
    var orderedWeekdays: [Int] {
        (0..<7).map { (firstWeekday - 1 + $0) % 7 + 1 }
    }

    func shortSymbol(forWeekday weekday: Int) -> String {
        shortWeekdaySymbols[(weekday - 1) % 7]
    }

    func veryShortSymbol(forWeekday weekday: Int) -> String {
        veryShortWeekdaySymbols[(weekday - 1) % 7]
    }

    func addingDays(_ days: Int, to date: Date) -> Date {
        self.date(byAdding: .day, value: days, to: date) ?? date.addingTimeInterval(Double(days) * 86_400)
    }

    func weekInterval(containing date: Date) -> DateInterval {
        dateInterval(of: .weekOfYear, for: date)
            ?? DateInterval(start: startOfDay(for: date), duration: 7 * 86_400)
    }

    func monthInterval(containing date: Date) -> DateInterval {
        dateInterval(of: .month, for: date)
            ?? DateInterval(start: startOfDay(for: date), duration: 30 * 86_400)
    }

    /// The start of every day inside the interval.
    func days(in interval: DateInterval) -> [Date] {
        var result: [Date] = []
        var day = startOfDay(for: interval.start)
        while day < interval.end {
            result.append(day)
            let next = addingDays(1, to: day)
            guard next > day else { break }
            day = next
        }
        return result
    }

    /// Days of the month with leading `nil` placeholders so the first day lines up
    /// under the correct weekday column.
    func monthGrid(for date: Date) -> [Date?] {
        let interval = monthInterval(containing: date)
        let leading = (component(.weekday, from: interval.start) - firstWeekday + 7) % 7
        return Array(repeating: nil, count: leading) + days(in: interval).map { Optional($0) }
    }
}

enum Schedule {
    static let everyDay: Set<Int> = Set(1...7)
    static let weekdays: Set<Int> = [2, 3, 4, 5, 6]
    static let weekends: Set<Int> = [1, 7]

    static func describe(_ days: Set<Int>, calendar: Calendar = .current) -> String {
        switch days {
        case everyDay: return "Every day"
        case weekdays: return "Weekdays"
        case weekends: return "Weekends"
        case []: return "No days selected"
        default:
            return calendar.orderedWeekdays
                .filter(days.contains)
                .map { calendar.shortSymbol(forWeekday: $0) }
                .joined(separator: ", ")
        }
    }
}
