import Foundation
import SwiftData

@Model
final class Tuition {
    var id: UUID = UUID()
    var name: String = ""
    /// Student, subject or class, e.g. "Grade 9 Maths".
    var detail: String = ""
    /// Fee for one class.
    var rate: Decimal = 0
    var colorName: String = "rose"
    /// Weekly routine, encoded by `RoutineSlot.encode`.
    var scheduleRaw: String = ""
    var durationMinutes: Int = 60
    /// Routine classes are generated from this day on.
    var startDate: Date = Date.now
    /// Paused or finished tuitions keep their history but stop appearing as new classes.
    var isArchived: Bool = false
    var sortOrder: Int = 0
    var notes: String = ""
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \Session.tuition)
    var sessions: [Session]? = []

    init(name: String, detail: String = "", rate: Decimal, color: TuitionColor, slots: [RoutineSlot], durationMinutes: Int = 60, startDate: Date = .now, sortOrder: Int = 0) {
        self.name = name
        self.detail = detail
        self.rate = rate
        self.colorName = color.rawValue
        self.scheduleRaw = RoutineSlot.encode(slots)
        self.durationMinutes = durationMinutes
        self.startDate = startDate
        self.sortOrder = sortOrder
        self.createdAt = .now
    }
}

extension Tuition {
    var color: TuitionColor { TuitionColor(rawValue: colorName) ?? .rose }

    var slots: [RoutineSlot] {
        get { RoutineSlot.decode(scheduleRaw) }
        set { scheduleRaw = RoutineSlot.encode(newValue) }
    }

    var routineDescription: String { RoutineSlot.describe(slots) }

    func session(id: UUID) -> Session? {
        (sessions ?? []).first { $0.id == id }
    }

    func plan(calendar: Calendar = .current) -> TuitionPlan {
        TuitionPlan(
            id: id,
            slots: slots,
            startDay: calendar.startOfDay(for: startDate),
            isActive: !isArchived,
            rate: rate,
            records: (sessions ?? []).map { $0.record(calendar: calendar) }
        )
    }
}
