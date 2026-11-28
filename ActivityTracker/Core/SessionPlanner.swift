import Foundation

enum SessionStatus: String, CaseIterable, Codable, Sendable {
    case pending, completed, postponed, cancelled

    var label: String {
        switch self {
        case .pending: "Not marked"
        case .completed: "Done"
        case .postponed: "Postponed"
        case .cancelled: "Cancelled"
        }
    }
}

/// A saved class record (a status for a routine class, or a one-off class).
struct SessionRecord: Hashable, Sendable {
    let id: UUID
    let day: Date
    let minuteOfDay: Int
    /// True for one-off and make-up classes that are not part of the weekly routine.
    let isExtra: Bool
    let status: SessionStatus
    var rescheduledTo: Date? = nil
    var movedFrom: Date? = nil
}

/// Plain-value copy of a tuition, so scheduling and earnings maths can be unit tested.
struct TuitionPlan: Sendable {
    let id: UUID
    let slots: [RoutineSlot]
    let startDay: Date
    /// Paused or ended tuitions stop generating routine classes.
    let isActive: Bool
    let rate: Decimal
    let records: [SessionRecord]
}

/// One class on one day: either from the weekly routine or from a saved record.
struct Occurrence: Hashable, Identifiable, Sendable {
    let tuitionID: UUID
    let day: Date
    let minuteOfDay: Int
    let isExtra: Bool
    let status: SessionStatus
    let recordID: UUID?
    var rescheduledTo: Date? = nil
    var movedFrom: Date? = nil

    var id: String {
        "\(tuitionID.uuidString)|\(Int(day.timeIntervalSince1970))|\(minuteOfDay)|\(recordID?.uuidString ?? "routine")"
    }
}

struct SessionPlanner: Sendable {
    var calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    /// Saved records for the day, plus routine classes that have no record yet.
    func occurrences(on date: Date, for plan: TuitionPlan) -> [Occurrence] {
        let day = calendar.startOfDay(for: date)
        let records = plan.records.filter { calendar.isDate($0.day, inSameDayAs: day) }
        var result = records.map { record in
            Occurrence(
                tuitionID: plan.id, day: day, minuteOfDay: record.minuteOfDay, isExtra: record.isExtra,
                status: record.status, recordID: record.id, rescheduledTo: record.rescheduledTo, movedFrom: record.movedFrom
            )
        }
        if plan.isActive && day >= calendar.startOfDay(for: plan.startDay) {
            let weekday = calendar.component(.weekday, from: day)
            for slot in plan.slots where slot.weekday == weekday {
                let covered = records.contains { !$0.isExtra && $0.minuteOfDay == slot.minuteOfDay }
                if !covered {
                    result.append(Occurrence(
                        tuitionID: plan.id, day: day, minuteOfDay: slot.minuteOfDay, isExtra: false,
                        status: .pending, recordID: nil
                    ))
                }
            }
        }
        return result.sorted { $0.minuteOfDay < $1.minuteOfDay }
    }

    func occurrences(on date: Date, for plans: [TuitionPlan]) -> [Occurrence] {
        plans.flatMap { occurrences(on: date, for: $0) }.sorted { $0.minuteOfDay < $1.minuteOfDay }
    }

    func occurrences(in interval: DateInterval, for plan: TuitionPlan) -> [Occurrence] {
        calendar.days(in: interval).flatMap { occurrences(on: $0, for: plan) }
    }

    /// Routine classes before `today` that were never marked, newest first.
    func unmarked(before today: Date, lookbackDays: Int, for plans: [TuitionPlan]) -> [Occurrence] {
        let end = calendar.startOfDay(for: today)
        let start = calendar.addingDays(-lookbackDays, to: end)
        let interval = DateInterval(start: start, end: end)
        return plans
            .flatMap { occurrences(in: interval, for: $0) }
            .filter { $0.status == .pending }
            .sorted { ($0.day, $0.minuteOfDay) > ($1.day, $1.minuteOfDay) }
    }
}

struct TuitionTotals: Sendable, Identifiable {
    let tuitionID: UUID
    var completed = 0
    var postponed = 0
    var cancelled = 0
    /// Classes before today that were never marked.
    var unmarked = 0
    /// Classes from today on that haven't happened yet.
    var upcoming = 0
    var rate: Decimal = 0

    var id: UUID { tuitionID }
    /// Completed classes × rate.
    var earned: Decimal { rate * Decimal(completed) }
    /// What you'd have if every upcoming class in the period also happens.
    var projected: Decimal { rate * Decimal(completed + upcoming) }
}

struct EarningsSummary: Sendable {
    var tuitions: [TuitionTotals] = []

    var completed: Int { tuitions.reduce(0) { $0 + $1.completed } }
    var postponed: Int { tuitions.reduce(0) { $0 + $1.postponed } }
    var cancelled: Int { tuitions.reduce(0) { $0 + $1.cancelled } }
    var unmarked: Int { tuitions.reduce(0) { $0 + $1.unmarked } }
    var upcoming: Int { tuitions.reduce(0) { $0 + $1.upcoming } }
    var earned: Decimal { tuitions.reduce(Decimal(0)) { $0 + $1.earned } }
    var projected: Decimal { tuitions.reduce(Decimal(0)) { $0 + $1.projected } }
}

struct EarningsCalculator: Sendable {
    var planner: SessionPlanner

    init(calendar: Calendar = .current) {
        planner = SessionPlanner(calendar: calendar)
    }

    func totals(for plan: TuitionPlan, in interval: DateInterval, today: Date) -> TuitionTotals {
        let today = planner.calendar.startOfDay(for: today)
        var totals = TuitionTotals(tuitionID: plan.id, rate: plan.rate)
        for occurrence in planner.occurrences(in: interval, for: plan) {
            switch occurrence.status {
            case .completed: totals.completed += 1
            case .postponed: totals.postponed += 1
            case .cancelled: totals.cancelled += 1
            case .pending:
                if occurrence.day < today { totals.unmarked += 1 } else { totals.upcoming += 1 }
            }
        }
        return totals
    }

    func summary(for plans: [TuitionPlan], in interval: DateInterval, today: Date) -> EarningsSummary {
        EarningsSummary(tuitions: plans.map { totals(for: $0, in: interval, today: today) })
    }

    /// From the earliest tuition start or record up to the end of today.
    func allTimeInterval(for plans: [TuitionPlan], today: Date) -> DateInterval {
        let calendar = planner.calendar
        let starts = plans.map(\.startDay) + plans.flatMap { $0.records.map(\.day) }
        let first = starts.min() ?? today
        return calendar.interval(from: first, through: today)
    }
}
