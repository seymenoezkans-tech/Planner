import Foundation
import SwiftData

enum Priority: Int, Codable, CaseIterable, Identifiable {
    case low = 0, medium = 1, high = 2
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .low: "Niedrig"
        case .medium: "Mittel"
        case .high: "Hoch"
        }
    }
}

@Model
final class TodoItem {
    /// Stable id used for drag & drop.
    var uuid: UUID = UUID()
    var title: String
    var notes: String
    var dueDate: Date?
    var priorityRaw: Int
    var isDone: Bool
    var createdAt: Date

    var priority: Priority {
        get { Priority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    init(title: String, notes: String = "", dueDate: Date? = nil, priority: Priority = .medium) {
        self.uuid = UUID()
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.priorityRaw = priority.rawValue
        self.isDone = false
        self.createdAt = .now
    }
}
