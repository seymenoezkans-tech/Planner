import SwiftUI
import SwiftData

enum PlannerSection: String, CaseIterable, Identifiable {
    case today = "Heute"
    case week = "Woche"
    case month = "Monat"
    case all = "Alle"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .week: "calendar.day.timeline.left"
        case .month: "calendar"
        case .all: "tray.full"
        }
    }
}

struct ContentView: View {
    @State private var section: PlannerSection? = .today

    var body: some View {
        NavigationSplitView {
            List(PlannerSection.allCases, selection: $section) { item in
                Label(item.rawValue, systemImage: item.symbol).tag(item)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180)
        } detail: {
            TodoListView(section: section ?? .today)
        }
    }
}

struct TodoListView: View {
    let section: PlannerSection
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.createdAt) private var items: [TodoItem]
    @State private var newTitle = ""

    private var visible: [TodoItem] {
        let cal = Calendar.current
        let now = Date.now
        let filtered = items.filter { item in
            guard let due = item.dueDate else { return section == .all }
            switch section {
            case .today: return cal.isDateInToday(due) || (due < now && !item.isDone)
            case .week: return cal.isDate(due, equalTo: now, toGranularity: .weekOfYear)
            case .month: return cal.isDate(due, equalTo: now, toGranularity: .month)
            case .all: return true
            }
        }
        return filtered.sorted {
            if $0.isDone != $1.isDone { return !$0.isDone }
            return $0.priorityRaw > $1.priorityRaw
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Neue Aufgabe …", text: $newTitle)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(add)
                Button("Hinzufügen", action: add)
                    .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()

            List {
                ForEach(visible) { item in
                    TodoRow(item: item)
                }
                .onDelete { offsets in
                    offsets.map { visible[$0] }.forEach(context.delete)
                }
            }
            .overlay {
                if visible.isEmpty {
                    ContentUnavailableView("Keine Aufgaben", systemImage: "checkmark.circle",
                                           description: Text("Leg oben eine neue Aufgabe an."))
                }
            }
        }
        .navigationTitle(section.rawValue)
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let due: Date? = section == .all ? nil : Calendar.current.startOfDay(for: .now)
        context.insert(TodoItem(title: title, dueDate: due))
        newTitle = ""
    }
}

struct TodoRow: View {
    @Bindable var item: TodoItem

    var body: some View {
        HStack {
            Button {
                item.isDone.toggle()
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
            }
            .buttonStyle(.plain)

            Text(item.title)
                .strikethrough(item.isDone)
                .foregroundStyle(item.isDone ? .secondary : .primary)

            Spacer()

            if let due = item.dueDate {
                Text(due, format: .dateTime.day().month())
                    .foregroundStyle(.secondary)
            }

            Picker("", selection: $item.priority) {
                ForEach(Priority.allCases) { Text($0.label).tag($0) }
            }
            .labelsHidden()
            .frame(width: 90)
        }
    }
}
