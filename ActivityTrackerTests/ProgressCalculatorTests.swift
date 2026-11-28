import Foundation
import Testing
@testable import ActivityTracker

struct ProgressCalculatorTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2 // Monday
        return calendar
    }()

    /// Monday 2 Nov 2026 … Sunday 8 Nov 2026.
    func day(_ dayOfMonth: Int, month: Int = 11) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth))!
    }

    func snapshot(_ weekdays: Set<Int>, start: Date, done: [Date]) -> ActivitySnapshot {
        ActivitySnapshot(weekdays: weekdays, startDay: start, completedDays: Set(done), calendar: calendar)
    }

    @Test func dayProgressCountsScheduledAndExtraCompletions() {
        let calc = ProgressCalculator(calendar: calendar)
        let everyDay = snapshot(Schedule.everyDay, start: day(1), done: [day(2)])
        let weekendsOnly = snapshot(Schedule.weekends, start: day(1), done: [day(2)]) // done on a Monday anyway
        let notDone = snapshot(Schedule.everyDay, start: day(1), done: [])

        let progress = calc.progress(on: day(2), for: [everyDay, weekendsOnly, notDone])
        #expect(progress.completed == 2)
        #expect(progress.total == 3)
        #expect(!progress.isPerfect)
    }

    @Test func nothingCountsBeforeStartDay() {
        let calc = ProgressCalculator(calendar: calendar)
        let activity = snapshot(Schedule.everyDay, start: day(5), done: [])
        #expect(calc.progress(on: day(4), for: [activity]).total == 0)
        #expect(calc.progress(on: day(5), for: [activity]).total == 1)
    }

    @Test func backfilledCompletionMovesStartDayEarlier() {
        let activity = snapshot(Schedule.everyDay, start: day(5), done: [day(3)])
        #expect(activity.startDay == day(3))
    }

    @Test func streakIgnoresUnfinishedToday() {
        let calc = ProgressCalculator(calendar: calendar)
        let activity = snapshot(Schedule.everyDay, start: day(1), done: [day(4), day(5), day(6)])
        #expect(calc.currentStreak(for: activity, today: day(7)) == 3)
        #expect(calc.currentStreak(for: activity, today: day(8)) == 0)
    }

    @Test func streakSkipsUnscheduledDays() {
        let calc = ProgressCalculator(calendar: calendar)
        // Weekdays only: Fri 6 Nov and Mon 9 Nov done, weekend in between is skipped.
        let activity = snapshot(Schedule.weekdays, start: day(2), done: [day(5), day(6), day(9)])
        #expect(calc.currentStreak(for: activity, today: day(9)) == 3)
    }

    @Test func bestStreakFindsLongestRun() {
        let calc = ProgressCalculator(calendar: calendar)
        let done = [day(2), day(3), day(4), day(6), day(7)]
        let activity = snapshot(Schedule.everyDay, start: day(2), done: done)
        #expect(calc.bestStreak(for: activity, today: day(8)) == 3)
    }

    @Test func weekSummaryStopsAtToday() {
        let calc = ProgressCalculator(calendar: calendar)
        let activity = snapshot(Schedule.everyDay, start: day(1), done: [day(2), day(3)])
        let week = calendar.weekInterval(containing: day(4))
        #expect(week.start == day(2))

        let summary = calc.summary(in: week, for: [activity], today: day(4))
        #expect(summary.total == 3)
        #expect(summary.completed == 2)
        #expect(summary.perfectDays == 2)
        #expect(summary.rate == 2.0 / 3.0)
    }

    @Test func perfectDayStreak() {
        let calc = ProgressCalculator(calendar: calendar)
        let a = snapshot(Schedule.everyDay, start: day(1), done: [day(4), day(5), day(6)])
        let b = snapshot(Schedule.everyDay, start: day(1), done: [day(5), day(6)])
        #expect(calc.perfectDayStreak(for: [a, b], today: day(6)) == 2)
        #expect(calc.perfectDayStreak(for: [], today: day(6)) == 0)
    }

    @Test func monthGridAlignsFirstDay() {
        // 1 Nov 2026 is a Sunday; with Monday first, six blanks come before it.
        let grid = calendar.monthGrid(for: day(15))
        #expect(grid.prefix(6).allSatisfy { $0 == nil })
        #expect(grid[6] == day(1))
        #expect(grid.compactMap { $0 }.count == 30)
    }

    @Test func scheduleDescriptions() {
        #expect(Schedule.describe(Schedule.everyDay) == "Every day")
        #expect(Schedule.describe(Schedule.weekdays) == "Weekdays")
        #expect(Schedule.describe(Schedule.weekends) == "Weekends")
    }
}
