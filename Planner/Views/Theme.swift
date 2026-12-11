import SwiftUI

enum Theme {
    static let accent = Color.indigo

    static func color(for priority: Priority) -> Color {
        switch priority {
        case .high: Color(red: 0.93, green: 0.36, blue: 0.36)
        case .medium: Color(red: 0.96, green: 0.62, blue: 0.24)
        case .low: Color(red: 0.45, green: 0.60, blue: 0.90)
        }
    }
}

extension PlannerSection {
    var color: Color {
        switch self {
        case .today: Color(red: 0.96, green: 0.62, blue: 0.24)
        case .week: Theme.accent
        case .month: Color(red: 0.30, green: 0.70, blue: 0.55)
        case .all: Color.gray
        }
    }
}
