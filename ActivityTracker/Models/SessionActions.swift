import Foundation
import SwiftData

/// Every change to a class's status goes through here, so the rules live in one place.
@MainActor
enum SessionActions {
    /// One tap: done ↔ not marked.
    static func toggleDone(_ occurrence: Occurrence, tuition: Tuition, in context: ModelContext) {
        setStatus(occurrence.status == .completed ? .pending : .completed, for: occurrence, tuition: tuition, in: context)
    }

    static func setStatus(_ status: SessionStatus, for occurrence: Occurrence, tuition: Tuition, in context: ModelContext) {
        if let id = occurrence.recordID, let record = tuition.session(id: id) {
            if record.status == .postponed && status != .postponed {
                removeMakeUp(for: record, tuition: tuition, in: context)
                record.rescheduledTo = nil
            }
            if status == .pending && !record.isExtra {
                // Back to a plain routine class: no record needed.
                tuition.sessions?.removeAll { $0 === record }
                context.delete(record)
            } else {
                record.status = status
            }
        } else if status != .pending {
            insert(Session(day: occurrence.day, minuteOfDay: occurrence.minuteOfDay, isExtra: occurrence.isExtra, status: status), into: tuition, context: context)
        }
        try? context.save()
    }

    /// Marks a class as postponed and, if a new date is given, adds a make-up class on that date.
    static func postpone(_ occurrence: Occurrence, tuition: Tuition, to newDate: Date?, minuteOfDay: Int, in context: ModelContext, calendar: Calendar = .current) {
        let record: Session
        if let id = occurrence.recordID, let existing = tuition.session(id: id) {
            record = existing
            if record.status == .postponed { removeMakeUp(for: record, tuition: tuition, in: context) }
        } else {
            record = Session(day: occurrence.day, minuteOfDay: occurrence.minuteOfDay, isExtra: occurrence.isExtra, status: .postponed)
            insert(record, into: tuition, context: context)
        }
        record.status = .postponed
        record.rescheduledTo = newDate.map { calendar.startOfDay(for: $0) }
        if let newDate {
            let makeUp = Session(day: calendar.startOfDay(for: newDate), minuteOfDay: minuteOfDay, isExtra: true, status: .pending, movedFrom: occurrence.day)
            insert(makeUp, into: tuition, context: context)
        }
        try? context.save()
    }

    /// A one-off class that isn't part of the weekly routine.
    static func addClass(for tuition: Tuition, on day: Date, minuteOfDay: Int, alreadyDone: Bool, in context: ModelContext, calendar: Calendar = .current) {
        let session = Session(day: calendar.startOfDay(for: day), minuteOfDay: minuteOfDay, isExtra: true, status: alreadyDone ? .completed : .pending)
        insert(session, into: tuition, context: context)
        try? context.save()
    }

    /// Removes a one-off or make-up class.
    static func remove(_ occurrence: Occurrence, tuition: Tuition, in context: ModelContext) {
        guard let id = occurrence.recordID, let record = tuition.session(id: id) else { return }
        if record.status == .postponed { removeMakeUp(for: record, tuition: tuition, in: context) }
        tuition.sessions?.removeAll { $0 === record }
        context.delete(record)
        try? context.save()
    }

    private static func insert(_ session: Session, into tuition: Tuition, context: ModelContext) {
        context.insert(session)
        session.tuition = tuition
    }

    /// Deletes the make-up class created by a postponement, if it hasn't been marked yet.
    private static func removeMakeUp(for record: Session, tuition: Tuition, in context: ModelContext, calendar: Calendar = .current) {
        guard let target = record.rescheduledTo else { return }
        let makeUps = (tuition.sessions ?? []).filter { session in
            session.isExtra && session.status == .pending
                && calendar.isDate(session.day, inSameDayAs: target)
                && session.movedFrom.map { calendar.isDate($0, inSameDayAs: record.day) } == true
        }
        for makeUp in makeUps {
            tuition.sessions?.removeAll { $0 === makeUp }
            context.delete(makeUp)
        }
    }
}
