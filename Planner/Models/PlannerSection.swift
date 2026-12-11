import Foundation

enum PlannerSection: String, CaseIterable, Identifiable {
    case today = "Heute"
    case week = "Diese Woche"
    case month = "Dieser Monat"
    case all = "Alle Aufgaben"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .today: "sun.max.fill"
        case .week: "calendar.day.timeline.left"
        case .month: "calendar"
        case .all: "tray.full.fill"
        }
    }

    /// Default due date for tasks created in this section.
    var defaultDueDate: Date? {
        self == .all ? nil : Calendar.current.startOfDay(for: .now)
    }

    func contains(_ item: TodoItem, now: Date = .now) -> Bool {
        let cal = Calendar.current
        guard let due = item.dueDate else { return self == .all }
        let overdue = due < cal.startOfDay(for: now) && !item.isDone
        switch self {
        case .today: return cal.isDateInToday(due) || overdue
        case .week: return cal.isDate(due, equalTo: now, toGranularity: .weekOfYear) || overdue
        case .month: return cal.isDate(due, equalTo: now, toGranularity: .month) || overdue
        case .all: return true
        }
    }
}
