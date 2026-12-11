import SwiftUI
import SwiftData

struct TodoGroup: Identifiable {
    let id: String
    let title: String
    let isOverdue: Bool
    let items: [TodoItem]
}

struct TodoListView: View {
    let section: PlannerSection
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.createdAt) private var items: [TodoItem]
    @State private var newTitle = ""
    @State private var newDate: Date? = nil
    @State private var showDone = false
    @FocusState private var addFocused: Bool
    @State private var calendars = CalendarStore.shared

    private var visible: [TodoItem] {
        items.filter { section.contains($0) && (showDone || !$0.isDone) }
    }

    private var openCount: Int { items.filter { section.contains($0) && !$0.isDone }.count }

    private var groups: [TodoGroup] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: .now)
        let sorted = visible.sorted {
            if $0.isDone != $1.isDone { return !$0.isDone }
            if $0.priorityRaw != $1.priorityRaw { return $0.priorityRaw > $1.priorityRaw }
            return $0.createdAt < $1.createdAt
        }

        var overdue: [TodoItem] = []
        var noDate: [TodoItem] = []
        var byDay: [Date: [TodoItem]] = [:]
        for item in sorted {
            guard let due = item.dueDate else { noDate.append(item); continue }
            let day = cal.startOfDay(for: due)
            if day < todayStart && !item.isDone { overdue.append(item) } else { byDay[day, default: []].append(item) }
        }

        var result: [TodoGroup] = []
        if !overdue.isEmpty {
            result.append(TodoGroup(id: "overdue", title: "Überfällig", isOverdue: true, items: overdue))
        }
        for day in byDay.keys.sorted() {
            result.append(TodoGroup(id: day.ISO8601Format(), title: Self.dayTitle(day), isOverdue: false, items: byDay[day]!))
        }
        if !noDate.isEmpty {
            result.append(TodoGroup(id: "nodate", title: "Ohne Datum", isOverdue: false, items: noDate))
        }
        return result
    }

    static func dayTitle(_ day: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return "Heute" }
        if cal.isDateInTomorrow(day) { return "Morgen" }
        if cal.isDateInYesterday(day) { return "Gestern" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                QuickAddField(text: $newTitle, date: $newDate, focused: $addFocused, onSubmit: add)

                if section == .today {
                    CalendarConnectBanner()
                    let events = calendars.events(on: .now)
                    if !events.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("TERMINE")
                                .font(.caption.weight(.semibold))
                                .tracking(0.8)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                            ForEach(events, id: \.listID) { EventRow(event: $0) }
                        }
                    }
                }

                if groups.isEmpty {
                    emptyState
                } else {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 6) {
                            if !(section == .today && groups.count == 1 && group.title == "Heute") {
                                Text(group.title.uppercased())
                                    .font(.caption.weight(.semibold))
                                    .tracking(0.8)
                                    .foregroundStyle(group.isOverdue ? Theme.color(for: .high) : Color.secondary)
                                    .padding(.leading, 4)
                            }
                            VStack(spacing: 2) {
                                ForEach(group.items) { item in
                                    TodoRow(item: item, showDate: group.isOverdue)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 48)
            .padding(.vertical, 36)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .textBackgroundColor))
        .toolbar {
            ToolbarItem {
                Toggle(isOn: $showDone) {
                    Label("Erledigte zeigen", systemImage: "checkmark.circle")
                }
                .help("Erledigte Aufgaben ein- oder ausblenden")
            }
        }
        .navigationTitle("")
        .animation(.snappy, value: visible.map(\.id))
        .onAppear { newDate = section.defaultDueDate }
        .onChange(of: section) { newDate = section.defaultDueDate }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(section == .today ? Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)) : subtitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(section.color)
            Text(section.rawValue)
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text(openCount == 0 ? "Alles erledigt" : "\(openCount) offen")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var subtitle: String {
        switch section {
        case .week: "KW \(Calendar.current.component(.weekOfYear, from: .now))"
        case .month: Date.now.formatted(.dateTime.month(.wide).year())
        default: "Überblick"
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.tertiary)
            Text("Nichts zu tun")
                .font(.title3.weight(.medium))
            Text("Tippe oben eine Aufgabe ein und drücke Enter.")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        context.insert(TodoItem(title: title, dueDate: newDate))
        newTitle = ""
        addFocused = true
    }
}

struct QuickAddField: View {
    @Binding var text: String
    @Binding var date: Date?
    var focused: FocusState<Bool>.Binding
    let onSubmit: () -> Void
    @State private var pickingDate = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "plus")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.tint)
            TextField("Neue Aufgabe", text: $text)
                .textFieldStyle(.plain)
                .font(.body)
                .focused(focused)
                .onSubmit(onSubmit)

            Button { pickingDate = true } label: {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                    Text(date.map(Self.label) ?? "Kein Datum")
                }
                .font(.callout)
                .foregroundStyle(date == nil ? Color.secondary : Theme.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(date == nil ? Color.primary.opacity(0.06) : Theme.accent.opacity(0.14)))
            }
            .buttonStyle(.plain)
            .help("Datum für die neue Aufgabe")
            .popover(isPresented: $pickingDate, arrowEdge: .bottom) {
                DateChooser(date: $date) { pickingDate = false }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    static func label(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "Heute" }
        if cal.isDateInTomorrow(d) { return "Morgen" }
        return d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
}

/// Graphical date picker with quick choices.
struct DateChooser: View {
    @Binding var date: Date?
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                quick("Heute", 0)
                quick("Morgen", 1)
                quick("In 1 Woche", 7)
                Button("Kein Datum") { date = nil; done() }
                    .buttonStyle(.bordered).controlSize(.small)
            }
            DatePicker("", selection: Binding(
                get: { date ?? .now },
                set: { date = Calendar.current.startOfDay(for: $0) }
            ), displayedComponents: .date)
            .datePickerStyle(.graphical)
            .labelsHidden()
            HStack {
                Spacer()
                Button("Fertig", action: done).keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
    }

    private func quick(_ title: String, _ days: Int) -> some View {
        Button(title) {
            let today = Calendar.current.startOfDay(for: .now)
            date = Calendar.current.date(byAdding: .day, value: days, to: today)
            done()
        }
        .buttonStyle(.bordered).controlSize(.small)
    }
}
