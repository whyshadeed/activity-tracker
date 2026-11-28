import Foundation
import Testing
@testable import ActivityTracker

struct SessionPlannerTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2 // Monday
        return calendar
    }()

    /// November 2026: Mon 2, Tue 3, Wed 4 … Sun 8.
    func day(_ dayOfMonth: Int, month: Int = 11) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth))!
    }

    let monWed5pm = [RoutineSlot(weekday: 2, minuteOfDay: 1020), RoutineSlot(weekday: 4, minuteOfDay: 1020)]

    func plan(slots: [RoutineSlot], start: Date, rate: Decimal = 500, records: [SessionRecord] = [], active: Bool = true) -> TuitionPlan {
        TuitionPlan(id: UUID(), slots: slots, startDay: start, isActive: active, rate: rate, records: records)
    }

    func record(_ day: Date, _ status: SessionStatus, minute: Int = 1020, extra: Bool = false) -> SessionRecord {
        SessionRecord(id: UUID(), day: day, minuteOfDay: minute, isExtra: extra, status: status)
    }

    @Test func routineCreatesClassesOnScheduledDays() {
        let planner = SessionPlanner(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1))
        #expect(planner.occurrences(on: day(2), for: p).count == 1)
        #expect(planner.occurrences(on: day(3), for: p).isEmpty)
        #expect(planner.occurrences(on: day(4), for: p).first?.status == .pending)
    }

    @Test func nothingBeforeStartOrWhenPaused() {
        let planner = SessionPlanner(calendar: calendar)
        #expect(planner.occurrences(on: day(2), for: plan(slots: monWed5pm, start: day(3))).isEmpty)
        #expect(planner.occurrences(on: day(2), for: plan(slots: monWed5pm, start: day(1), active: false)).isEmpty)
    }

    @Test func savedStatusReplacesRoutineClass() {
        let planner = SessionPlanner(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1), records: [record(day(2), .completed)])
        let classes = planner.occurrences(on: day(2), for: p)
        #expect(classes.count == 1)
        #expect(classes.first?.status == .completed)
        #expect(classes.first?.recordID != nil)
    }

    @Test func extraClassIsAddedAlongsideRoutine() {
        let planner = SessionPlanner(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1), records: [record(day(2), .completed, minute: 600, extra: true)])
        let classes = planner.occurrences(on: day(2), for: p)
        #expect(classes.count == 2)
        #expect(classes.map(\.minuteOfDay) == [600, 1020])
    }

    @Test func pausedTuitionStillShowsSavedClasses() {
        let planner = SessionPlanner(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1), records: [record(day(2), .completed)], active: false)
        #expect(planner.occurrences(on: day(2), for: p).count == 1)
        #expect(planner.occurrences(on: day(4), for: p).isEmpty)
    }

    @Test func earningsAreCompletedClassesTimesRate() {
        let calculator = EarningsCalculator(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1), rate: 600, records: [
            record(day(2), .completed),
            record(day(4), .postponed),
            record(day(5), .completed, minute: 1020, extra: true), // make-up on Thursday
            record(day(9), .cancelled),
        ])
        // Interval: Sun 1 – Sat 14. Today is Wed 11.
        let totals = calculator.totals(for: p, in: calendar.interval(from: day(1), through: day(14)), today: day(11))
        #expect(totals.completed == 2)
        #expect(totals.postponed == 1)
        #expect(totals.cancelled == 1)
        #expect(totals.earned == 1200)
        // Unmarked before today: none (Mon 9 cancelled). Upcoming: Wed 11.
        #expect(totals.unmarked == 0)
        #expect(totals.upcoming == 1)
        #expect(totals.projected == 1800)
    }

    @Test func unmarkedListsPastPendingClassesNewestFirst() {
        let planner = SessionPlanner(calendar: calendar)
        let p = plan(slots: monWed5pm, start: day(1), records: [record(day(4), .completed)])
        let pending = planner.unmarked(before: day(10), lookbackDays: 14, for: [p])
        #expect(pending.map(\.day) == [day(9), day(2)])
    }

    @Test func routineEncodingRoundTrips() {
        let slots = [RoutineSlot(weekday: 7, minuteOfDay: 600), RoutineSlot(weekday: 2, minuteOfDay: 1020), RoutineSlot(weekday: 2, minuteOfDay: 1020)]
        let decoded = RoutineSlot.decode(RoutineSlot.encode(slots))
        #expect(decoded == [RoutineSlot(weekday: 2, minuteOfDay: 1020), RoutineSlot(weekday: 7, minuteOfDay: 600)])
        #expect(RoutineSlot.decode("garbage,9@10,2@99999").isEmpty)
    }
}
