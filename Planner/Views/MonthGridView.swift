import SwiftUI
import SwiftData

struct MonthGridView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.createdAt) private var items: [TodoItem]
    @State private var offset = 0
    @State private var newTitle = ""
    @State private var newDate: Date? = Calendar.current.startOfDay(for: .now)
    @FocusState private var addFocused: Bool

    private var cal: Calendar { .current }

    private var monthStart: Date {
        let ref = cal.date(byAdding: .month, value: offset, to: .now)!
        return cal.dateInterval(of: .month, for: ref)!.start
    }

    private var gridDays: [Date] {
        let month = cal.dateInterval(of: .month, for: monthStart)!
        let start = cal.dateInterval(of: .weekOfYear, for: month.start)!.start
        let lastDay = cal.date(byAdding: .day, value: -1, to: month.end)!
        let end = cal.dateInterval(of: .weekOfYear, for: lastDay)!.end
        var days: [Date] = []
        var d = start
        while d < end {
            days.append(d)
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        return days
    }

    private var weekdaySymbols: [String] {
        let symbols = cal.shortStandaloneWeekdaySymbols
        let first = cal.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private func tasks(on day: Date) -> [TodoItem] {
        items.filter { $0.dueDate.map { cal.isDate($0, inSameDayAs: day) } ?? false }.plannerSorted()
    }

    private var openInMonth: Int {
        items.filter { !$0.isDone && ($0.dueDate.map { cal.isDate($0, equalTo: monthStart, toGranularity: .month) } ?? false) }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(eyebrow: monthStart.formatted(.dateTime.year()),
                           title: monthStart.formatted(.dateTime.month(.wide)),
                           subtitle: openCountText(openInMonth),
                           color: PlannerSection.month.color) {
                    PeriodNavigator(offset: $offset)
                }

                QuickAddField(text: $newTitle, date: $newDate, focused: $addFocused, onSubmit: add)

                CalendarConnectBanner()

                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        ForEach(weekdaySymbols, id: \.self) { s in
                            Text(s.uppercased())
                                .font(.caption.weight(.semibold)).tracking(0.8)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(gridDays, id: \.self) { day in
                            MonthCell(day: day,
                                      inMonth: cal.isDate(day, equalTo: monthStart, toGranularity: .month),
                                      items: tasks(on: day))
                        }
                    }
                }
            }
            .padding(32)
        }
        .background(Color(nsColor: .textBackgroundColor))
        .navigationTitle("")
        .onChange(of: offset) { newDate = offset == 0 ? cal.startOfDay(for: .now) : monthStart }
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        context.insert(TodoItem(title: title, dueDate: newDate))
        newTitle = ""
        addFocused = true
    }
}

struct MonthCell: View {
    let day: Date
    let inMonth: Bool
    let items: [TodoItem]
    @Environment(\.modelContext) private var context
    @State private var targeted = false
    @State private var showAll = false
    @State private var calendars = CalendarStore.shared

    private let maxVisible = 3
    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Spacer()
                Text(day.formatted(.dateTime.day()))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isToday ? Color.white : (inMonth ? Color.primary : Color.secondary))
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(isToday ? Theme.accent : .clear))
            }
            let events = calendars.events(on: day)
            let eventSlots = min(events.count, 2)
            let taskSlots = max(maxVisible - eventSlots, 1)
            ForEach(events.prefix(eventSlots), id: \.listID) { EventChip(event: $0, compact: true) }
            ForEach(items.prefix(taskSlots)) { item in
                TaskChip(item: item, compact: true)
                    .draggable(item.uuid.uuidString) { TaskChip(item: item, compact: true).frame(width: 120) }
            }
            let hidden = (events.count - eventSlots) + max(items.count - taskSlots, 0)
            if hidden > 0 {
                Button("+\(hidden) weitere") { showAll = true }
                    .buttonStyle(.plain)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .popover(isPresented: $showAll) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                                .font(.headline)
                            ForEach(events, id: \.listID) { EventChip(event: $0) }
                            ForEach(items) { TaskChip(item: $0) }
                        }
                        .padding(14)
                        .frame(width: 260)
                    }
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .frame(minHeight: 96, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(targeted ? Theme.accent.opacity(0.14) : Color.primary.opacity(inMonth ? 0.035 : 0.01))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(targeted ? Theme.accent.opacity(0.6) : .clear, lineWidth: 1.5)
        )
        .opacity(inMonth ? 1 : 0.55)
        .dropDestination(for: String.self) { ids, _ in
            ids.map { moveTask($0, to: day, in: context) }.contains(true)
        } isTargeted: { targeted = $0 }
    }
}
