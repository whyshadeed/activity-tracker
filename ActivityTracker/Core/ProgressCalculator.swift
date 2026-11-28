import Foundation

/// A plain value copy of an activity's schedule and history, so progress maths
/// can be computed (and unit tested) without touching the database.
struct ActivitySnapshot: Hashable, Sendable {
    let id: UUID
    /// Weekday numbers, 1 = Sunday … 7 = Saturday.
    let weekdays: Set<Int>
    /// First day the activity counts towards progress.
    let startDay: Date
    /// Start-of-day dates on which the activity was completed.
    let completedDays: Set<Date>

    init(id: UUID = UUID(), weekdays: Set<Int>, startDay: Date, completedDays: Set<Date>, calendar: Calendar) {
        let normalized = Set(completedDays.map { calendar.startOfDay(for: $0) })
        self.id = id
        self.weekdays = weekdays
        self.completedDays = normalized
        self.startDay = calendar.startOfDay(for: min(startDay, normalized.min() ?? startDay))
    }
}

struct DayProgress: Hashable, Sendable, Identifiable {
    let day: Date
    let completed: Int
    let total: Int

    var id: Date { day }
    var rate: Double? { total == 0 ? nil : Double(completed) / Double(total) }
    var isPerfect: Bool { total > 0 && completed == total }
}

struct PeriodSummary: Hashable, Sendable {
    var completed = 0
    var total = 0
    /// Days with at least one activity due or done.
    var trackedDays = 0
    /// Days where everything due was done.
    var perfectDays = 0

    var rate: Double? { total == 0 ? nil : Double(completed) / Double(total) }
}

/// Rules:
/// - An activity counts on a day if it is scheduled that day, or if it was done that day anyway.
/// - Nothing counts before the activity's start day.
/// - Today is never treated as "missed": a streak stays alive until the day is over.
struct ProgressCalculator: Sendable {
    var calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func isScheduled(_ activity: ActivitySnapshot, on date: Date) -> Bool {
        let day = calendar.startOfDay(for: date)
        return day >= activity.startDay && activity.weekdays.contains(calendar.component(.weekday, from: day))
    }

    func isCompleted(_ activity: ActivitySnapshot, on date: Date) -> Bool {
        activity.completedDays.contains(calendar.startOfDay(for: date))
    }

    func counts(_ activity: ActivitySnapshot, on date: Date) -> Bool {
        isCompleted(activity, on: date) || isScheduled(activity, on: date)
    }

    func progress(on date: Date, for activities: [ActivitySnapshot]) -> DayProgress {
        let day = calendar.startOfDay(for: date)
        var completed = 0
        var total = 0
        for activity in activities where counts(activity, on: day) {
            total += 1
            if isCompleted(activity, on: day) { completed += 1 }
        }
        return DayProgress(day: day, completed: completed, total: total)
    }

    func dailyProgress(in interval: DateInterval, for activities: [ActivitySnapshot]) -> [DayProgress] {
        calendar.days(in: interval).map { progress(on: $0, for: activities) }
    }

    /// Totals for the interval, ignoring days after `today`.
    func summary(in interval: DateInterval, for activities: [ActivitySnapshot], today: Date) -> PeriodSummary {
        let lastDay = calendar.startOfDay(for: today)
        var summary = PeriodSummary()
        for day in calendar.days(in: interval) where day <= lastDay {
            let result = progress(on: day, for: activities)
            summary.completed += result.completed
            summary.total += result.total
            if result.total > 0 { summary.trackedDays += 1 }
            if result.isPerfect { summary.perfectDays += 1 }
        }
        return summary
    }

    /// Consecutive completions, counting back from today. Unscheduled days are skipped,
    /// and an unfinished today does not break the streak.
    func currentStreak(for activity: ActivitySnapshot, today: Date) -> Int {
        var day = calendar.startOfDay(for: today)
        if !isCompleted(activity, on: day) { day = calendar.addingDays(-1, to: day) }
        var streak = 0
        while day >= activity.startDay {
            if isCompleted(activity, on: day) {
                streak += 1
            } else if isScheduled(activity, on: day) {
                break
            }
            day = calendar.addingDays(-1, to: day)
        }
        return streak
    }

    func bestStreak(for activity: ActivitySnapshot, today: Date) -> Int {
        let lastDay = calendar.startOfDay(for: today)
        var best = 0
        var run = 0
        var day = activity.startDay
        while day <= lastDay {
            if isCompleted(activity, on: day) {
                run += 1
                best = max(best, run)
            } else if isScheduled(activity, on: day) && day < lastDay {
                run = 0
            }
            day = calendar.addingDays(1, to: day)
        }
        return best
    }

    /// Consecutive days on which everything due was done.
    func perfectDayStreak(for activities: [ActivitySnapshot], today: Date) -> Int {
        guard let earliest = activities.map(\.startDay).min() else { return 0 }
        var day = calendar.startOfDay(for: today)
        if !progress(on: day, for: activities).isPerfect { day = calendar.addingDays(-1, to: day) }
        var streak = 0
        while day >= earliest {
            let result = progress(on: day, for: activities)
            if result.isPerfect {
                streak += 1
            } else if result.total > 0 {
                break
            }
            day = calendar.addingDays(-1, to: day)
        }
        return streak
    }
}
