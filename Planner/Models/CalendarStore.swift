import Foundation
import EventKit
import SwiftUI

/// Reads events from the macOS calendar database (Apple, Google, Exchange … whatever is set up in Internet Accounts).
@MainActor
@Observable
final class CalendarStore {
    static let shared = CalendarStore()

    enum Access { case unknown, granted, denied }

    let store = EKEventStore()
    private(set) var access: Access = .unknown
    /// Bumped whenever the calendar database changes, so views reload.
    private(set) var revision = 0

    private init() {
        updateAccess()
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.revision += 1 }
        }
    }

    private func updateAccess() {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess, .authorized: access = .granted
        case .notDetermined: access = .unknown
        default: access = .denied
        }
    }

    func requestAccess() async {
        do {
            let ok = try await store.requestFullAccessToEvents()
            access = ok ? .granted : .denied
        } catch {
            access = .denied
        }
        revision += 1
    }

    func events(from start: Date, to end: Date) -> [EKEvent] {
        guard access == .granted else { return [] }
        _ = revision
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: predicate).sorted {
            if $0.isAllDay != $1.isAllDay { return $0.isAllDay }
            return $0.startDate < $1.startDate
        }
    }

    func events(on day: Date) -> [EKEvent] {
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        return events(from: start, to: end)
    }

    /// Adds a task as an all-day event to the default calendar.
    @discardableResult
    func addEvent(for item: TodoItem) -> Bool {
        guard access == .granted, let calendar = store.defaultCalendarForNewEvents else { return false }
        let event = EKEvent(eventStore: store)
        event.title = item.title
        event.notes = item.notes.isEmpty ? nil : item.notes
        let day = Calendar.current.startOfDay(for: item.dueDate ?? .now)
        event.startDate = day
        event.endDate = day
        event.isAllDay = true
        event.calendar = calendar
        do {
            try store.save(event, span: .thisEvent)
            return true
        } catch {
            return false
        }
    }
}

extension EKEvent {
    /// Unique per occurrence (recurring events share their calendarItemIdentifier).
    var listID: String { "\(calendarItemIdentifier)-\(startDate.timeIntervalSince1970)" }

    var color: Color { Color(nsColor: calendar?.color ?? .systemGray) }

    var timeText: String {
        if isAllDay { return "ganztägig" }
        return startDate.formatted(date: .omitted, time: .shortened)
    }
}
