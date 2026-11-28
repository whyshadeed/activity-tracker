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

    /// From the start of `from` up to the end of `through` (both days included).
    func interval(from: Date, through: Date) -> DateInterval {
        let start = startOfDay(for: min(from, through))
        let end = addingDays(1, to: startOfDay(for: max(from, through)))
        return DateInterval(start: start, end: end)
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

    /// Days of the month with leading `nil` placeholders so day 1 sits under the right weekday.
    func monthGrid(for date: Date) -> [Date?] {
        let interval = monthInterval(containing: date)
        let leading = (component(.weekday, from: interval.start) - firstWeekday + 7) % 7
        return Array(repeating: nil, count: leading) + days(in: interval).map { Optional($0) }
    }
}
