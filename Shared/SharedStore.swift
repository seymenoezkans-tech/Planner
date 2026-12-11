import Foundation
import Security
import SwiftData
import SwiftUI

/// Data store shared between the app and the widget (App Group container).
enum SharedStore {
    /// Read from our own signed entitlements ($(TeamIdentifierPrefix)de.seymen.Planner),
    /// so the Team ID never has to be hard-coded.
    static let appGroup: String? = {
        guard let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(task, "com.apple.security.application-groups" as CFString, nil),
              let groups = value as? [String] else { return nil }
        return groups.first
    }()

    static var storeURL: URL {
        let base = appGroup.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
            ?? URL.applicationSupportDirectory
        return base.appending(path: "Planner.store")
    }

    static let container: ModelContainer = {
        migrateLegacyStoreIfNeeded()
        let config = ModelConfiguration(url: storeURL)
        do {
            return try ModelContainer(for: TodoItem.self, configurations: config)
        } catch {
            fatalError("Speicher konnte nicht geöffnet werden: \(error)")
        }
    }()

    /// Before the widget existed, tasks lived in the app's own default store. Copy them over once.
    private static func migrateLegacyStoreIfNeeded() {
        let fm = FileManager.default
        let newURL = storeURL
        guard !fm.fileExists(atPath: newURL.path()) else { return }
        let oldURL = URL.applicationSupportDirectory.appending(path: "default.store")
        guard oldURL != newURL, fm.fileExists(atPath: oldURL.path()) else { return }
        try? fm.createDirectory(at: newURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        for suffix in ["", "-wal", "-shm"] {
            let from = URL(filePath: oldURL.path() + suffix)
            let to = URL(filePath: newURL.path() + suffix)
            if fm.fileExists(atPath: from.path()) { try? fm.copyItem(at: from, to: to) }
        }
    }
}

extension Priority {
    var color: Color {
        switch self {
        case .high: Color(red: 0.93, green: 0.36, blue: 0.36)
        case .medium: Color(red: 0.96, green: 0.62, blue: 0.24)
        case .low: Color(red: 0.45, green: 0.60, blue: 0.90)
        }
    }
}

extension TodoItem {
    /// Open tasks due today or overdue, highest priority first.
    static func todayOpen(in context: ModelContext, now: Date = .now) -> [TodoItem] {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))!
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        return items
            .filter { ($0.dueDate ?? .distantFuture) < end }
            .sorted {
                if $0.priorityRaw != $1.priorityRaw { return $0.priorityRaw > $1.priorityRaw }
                return $0.createdAt < $1.createdAt
            }
    }
}
