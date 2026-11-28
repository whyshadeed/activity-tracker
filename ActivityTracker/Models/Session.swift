import Foundation
import SwiftData

/// A saved class: the status of a routine class, or a one-off / make-up class.
/// Routine classes with no status yet are not stored; they come from the tuition's routine.
@Model
final class Session {
    var id: UUID = UUID()
    /// Start of the day the class is on.
    var day: Date = Date.distantPast
    var minuteOfDay: Int = 0
    var isExtra: Bool = false
    var statusRaw: String = "pending"
    /// For a postponed class: the day it moved to.
    var rescheduledTo: Date?
    /// For a make-up class: the day it was moved from.
    var movedFrom: Date?
    var note: String = ""
    var updatedAt: Date = Date.now
    var tuition: Tuition?

    init(day: Date, minuteOfDay: Int, isExtra: Bool, status: SessionStatus, movedFrom: Date? = nil) {
        self.day = day
        self.minuteOfDay = minuteOfDay
        self.isExtra = isExtra
        self.statusRaw = status.rawValue
        self.movedFrom = movedFrom
        self.updatedAt = .now
    }
}

extension Session {
    var status: SessionStatus {
        get { SessionStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue; updatedAt = .now }
    }

    func record(calendar: Calendar = .current) -> SessionRecord {
        SessionRecord(
            id: id,
            day: calendar.startOfDay(for: day),
            minuteOfDay: minuteOfDay,
            isExtra: isExtra,
            status: status,
            rescheduledTo: rescheduledTo,
            movedFrom: movedFrom
        )
    }
}
