import Foundation
import Observation
import SwiftUI
import UIKit
@preconcurrency import EventKit

/// A calendar event shown inside the app.
struct CalendarEventItem: Identifiable, Hashable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let calendarTitle: String
    let color: Color
}

/// Syncs activities with the iOS Calendar (and so with iCloud, Google or Outlook
/// calendars added on the device) and reads the user's events for display.
///
/// Activities that have a time and "Add to Calendar" switched on are written as
/// weekly repeating events into a dedicated "Activity Tracker" calendar.
@MainActor
@Observable
final class CalendarService {
    static let trackerCalendarTitle = "Activity Tracker"
    private static let trackerCalendarKey = "trackerCalendarIdentifier"

    private let store = EKEventStore()
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    private(set) var status: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
    /// Bumped whenever the calendar database changes, so views reload events.
    private(set) var revision = 0
    var lastError: String?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: store,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.revision += 1
            }
        }
    }

    var hasAccess: Bool { status == .fullAccess }
    var canAsk: Bool { status == .notDetermined }

    @discardableResult
    func requestAccess() async -> Bool {
        let granted: Bool = await withCheckedContinuation { continuation in
            store.requestFullAccessToEvents { granted, _ in
                continuation.resume(returning: granted)
            }
        }
        status = EKEventStore.authorizationStatus(for: .event)
        revision += 1
        return granted
    }

    func refreshStatus() {
        status = EKEventStore.authorizationStatus(for: .event)
    }

    // MARK: Reading events

    func events(on day: Date, calendar: Calendar = .current) -> [CalendarEventItem] {
        let start = calendar.startOfDay(for: day)
        return events(in: DateInterval(start: start, end: calendar.addingDays(1, to: start)))
    }

    func events(in interval: DateInterval) -> [CalendarEventItem] {
        _ = revision
        guard hasAccess else { return [] }
        let trackerID = UserDefaults.standard.string(forKey: Self.trackerCalendarKey)
        let calendars = store.calendars(for: .event).filter { $0.calendarIdentifier != trackerID }
        guard !calendars.isEmpty else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        return store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .map { event in
                CalendarEventItem(
                    id: "\(event.eventIdentifier ?? UUID().uuidString)-\(event.startDate.timeIntervalSince1970)",
                    title: event.title ?? "Untitled",
                    start: event.startDate,
                    end: event.endDate,
                    isAllDay: event.isAllDay,
                    calendarTitle: event.calendar?.title ?? "",
                    color: event.calendar.map { Color(cgColor: $0.cgColor) } ?? .gray
                )
            }
    }

    /// Start-of-day dates that have at least one event, for calendar dots.
    func daysWithEvents(in interval: DateInterval, calendar: Calendar = .current) -> Set<Date> {
        var days = Set<Date>()
        for event in events(in: interval) {
            var day = calendar.startOfDay(for: max(event.start, interval.start))
            let last = min(event.end, interval.end)
            repeat {
                days.insert(day)
                day = calendar.addingDays(1, to: day)
            } while day < last
        }
        return days
    }

    // MARK: Writing activities

    func sync(_ activity: Activity) {
        guard hasAccess else { return }
        do {
            guard activity.syncToCalendar, activity.hasTime, !activity.isArchived, !activity.weekdays.isEmpty else {
                try removeEvent(for: activity)
                return
            }
            let trackerCalendar = try trackerCalendar()
            let event: EKEvent
            if let id = activity.calendarEventID, let existing = store.event(withIdentifier: id) {
                event = existing
            } else {
                event = EKEvent(eventStore: store)
                event.calendar = trackerCalendar
            }
            let start = nextStart(for: activity)
            event.title = activity.name
            event.startDate = start
            event.endDate = start.addingTimeInterval(Double(max(activity.durationMinutes, 5)) * 60)
            event.notes = "Tracked in Activity Tracker"
            let days = activity.weekdays.sorted()
                .compactMap { EKWeekday(rawValue: $0) }
                .map { EKRecurrenceDayOfWeek($0) }
            event.recurrenceRules = [
                EKRecurrenceRule(
                    recurrenceWith: .weekly,
                    interval: 1,
                    daysOfTheWeek: days,
                    daysOfTheMonth: nil,
                    monthsOfTheYear: nil,
                    weeksOfTheYear: nil,
                    daysOfTheYear: nil,
                    setPositions: nil,
                    end: nil
                ),
            ]
            try store.save(event, span: .futureEvents, commit: true)
            activity.calendarEventID = event.eventIdentifier
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    func syncAll(_ activities: [Activity]) {
        activities.forEach(sync)
    }

    func removeEvent(for activity: Activity) throws {
        guard hasAccess, let id = activity.calendarEventID else { return }
        if let event = store.event(withIdentifier: id) {
            try store.remove(event, span: .futureEvents, commit: true)
        }
        activity.calendarEventID = nil
    }

    // MARK: Helpers

    private func nextStart(for activity: Activity, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: .now)
        for offset in 0..<7 {
            let day = calendar.addingDays(offset, to: today)
            if activity.weekdaySet.contains(calendar.component(.weekday, from: day)),
               let start = activity.time(on: day, calendar: calendar) {
                return start
            }
        }
        return activity.time(on: today, calendar: calendar) ?? .now
    }

    private func trackerCalendar() throws -> EKCalendar {
        if let id = UserDefaults.standard.string(forKey: Self.trackerCalendarKey),
           let existing = store.calendar(withIdentifier: id) {
            return existing
        }
        var lastFailure: (any Error)?
        for source in candidateSources() {
            let calendar = EKCalendar(for: .event, eventStore: store)
            calendar.title = Self.trackerCalendarTitle
            calendar.cgColor = UIColor.systemTeal.cgColor
            calendar.source = source
            do {
                try store.saveCalendar(calendar, commit: true)
                UserDefaults.standard.set(calendar.calendarIdentifier, forKey: Self.trackerCalendarKey)
                return calendar
            } catch {
                lastFailure = error
            }
        }
        throw lastFailure ?? CalendarSyncError.noWritableSource
    }

    /// Prefer the account new events go to (often iCloud), then iCloud, then on-device.
    private func candidateSources() -> [EKSource] {
        var sources: [EKSource] = []
        if let preferred = store.defaultCalendarForNewEvents?.source { sources.append(preferred) }
        sources += store.sources.filter { $0.sourceType == .calDAV && $0.title.localizedCaseInsensitiveContains("icloud") }
        sources += store.sources.filter { $0.sourceType == .local }
        sources += store.sources.filter { $0.sourceType == .calDAV }
        var seen = Set<String>()
        return sources.filter { seen.insert($0.sourceIdentifier).inserted }
    }
}

enum CalendarSyncError: LocalizedError {
    case noWritableSource

    var errorDescription: String? {
        "No calendar account on this device allows new calendars."
    }
}
