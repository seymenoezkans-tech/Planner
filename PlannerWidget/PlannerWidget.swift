import WidgetKit
import SwiftUI
import SwiftData
import AppIntents

// MARK: - Data

struct WidgetTask: Identifiable {
    let id: String
    let title: String
    let priority: Priority
    let overdue: Bool
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let tasks: [WidgetTask]
    let totalOpen: Int
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, tasks: [
            WidgetTask(id: "1", title: "Wichtige Aufgabe", priority: .high, overdue: false),
            WidgetTask(id: "2", title: "Einkaufen", priority: .medium, overdue: false),
            WidgetTask(id: "3", title: "Mail beantworten", priority: .low, overdue: false),
        ], totalOpen: 3)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let entry = loadEntry()
        // Refresh shortly after midnight so "Heute" rolls over.
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now))!
        completion(Timeline(entries: [entry], policy: .after(tomorrow.addingTimeInterval(60))))
    }

    private func loadEntry() -> TodayEntry {
        let context = ModelContext(SharedStore.container)
        let items = TodoItem.todayOpen(in: context)
        let todayStart = Calendar.current.startOfDay(for: .now)
        let tasks = items.map {
            WidgetTask(id: $0.uuid.uuidString, title: $0.title, priority: $0.priority,
                       overdue: ($0.dueDate ?? .now) < todayStart)
        }
        return TodayEntry(date: .now, tasks: tasks, totalOpen: tasks.count)
    }
}

// MARK: - Intent (check off a task right in the widget)

struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Aufgabe abhaken"

    @Parameter(title: "Aufgabe")
    var taskID: String

    init() {}
    init(taskID: String) { self.taskID = taskID }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: taskID) else { return .result() }
        let context = ModelContext(SharedStore.container)
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.uuid == uuid })
        if let item = try context.fetch(descriptor).first {
            item.isDone.toggle()
            try context.save()
        }
        return .result()
    }
}

// MARK: - Views

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    private var maxRows: Int {
        switch family {
        case .systemSmall: 3
        case .systemMedium: 4
        default: 10
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            header
            if entry.tasks.isEmpty {
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Alles erledigt").font(.callout.weight(.medium))
                }
                Spacer()
            } else {
                ForEach(entry.tasks.prefix(maxRows)) { task in
                    row(task)
                }
                if entry.tasks.count > maxRows {
                    Text("+\(entry.tasks.count - maxRows) weitere")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { Color(nsColor: .windowBackgroundColor) }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.date.formatted(.dateTime.weekday(.wide)))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.indigo)
                Text("Heute")
                    .font(.system(size: family == .systemSmall ? 18 : 20, weight: .bold, design: .rounded))
            }
            Spacer()
            Text("\(entry.totalOpen)")
                .font(.system(size: family == .systemSmall ? 22 : 26, weight: .bold, design: .rounded))
                .foregroundStyle(entry.totalOpen == 0 ? Color.secondary : Color.indigo)
        }
    }

    private func row(_ task: WidgetTask) -> some View {
        HStack(spacing: 8) {
            Button(intent: ToggleTaskIntent(taskID: task.id)) {
                Circle()
                    .strokeBorder(task.priority.color, lineWidth: 1.6)
                    .frame(width: family == .systemSmall ? 12 : 14, height: family == .systemSmall ? 12 : 14)
            }
            .buttonStyle(.plain)

            Text(task.title)
                .font(family == .systemSmall ? .caption : .callout)
                .lineLimit(1)
            Spacer(minLength: 0)
            if task.overdue && family != .systemSmall {
                Text("überfällig")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Priority.high.color)
            }
        }
    }
}

// MARK: - Widget

struct TodayWidget: Widget {
    let kind = "PlannerToday"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Heute")
        .description("Deine offenen Aufgaben für heute, nach Priorität sortiert.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct PlannerWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
    }
}
