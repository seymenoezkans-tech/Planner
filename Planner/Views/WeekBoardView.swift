import SwiftUI
import SwiftData

struct WeekBoardView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoItem.createdAt) private var items: [TodoItem]
    @State private var offset = 0
    @State private var newTitle = ""
    @State private var newDate: Date? = Calendar.current.startOfDay(for: .now)
    @FocusState private var addFocused: Bool

    private var cal: Calendar { .current }

    private var weekStart: Date {
        let ref = cal.date(byAdding: .weekOfYear, value: offset, to: .now)!
        return cal.dateInterval(of: .weekOfYear, for: ref)!.start
    }

    private var days: [Date] { (0..<7).map { cal.date(byAdding: .day, value: $0, to: weekStart)! } }

    private var overdue: [TodoItem] {
        let today = cal.startOfDay(for: .now)
        return items.filter { !$0.isDone && ($0.dueDate.map { $0 < today } ?? false) }.plannerSorted()
    }

    private func tasks(on day: Date) -> [TodoItem] {
        items.filter { $0.dueDate.map { cal.isDate($0, inSameDayAs: day) } ?? false }.plannerSorted()
    }

    private var openInWeek: Int {
        days.reduce(0) { $0 + tasks(on: $1).filter { !$0.isDone }.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageHeader(eyebrow: "KW \(cal.component(.weekOfYear, from: weekStart))",
                       title: offset == 0 ? "Diese Woche" : weekRange,
                       subtitle: openCountText(openInWeek),
                       color: PlannerSection.week.color) {
                PeriodNavigator(offset: $offset)
            }
            .padding(.horizontal, 32)

            QuickAddField(text: $newTitle, date: $newDate, focused: $addFocused, onSubmit: add)
                .padding(.horizontal, 32)

            CalendarConnectBanner()
                .padding(.horizontal, 32)

            if offset == 0 && !overdue.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ÜBERFÄLLIG – ziehe Aufgaben auf einen Tag")
                        .font(.caption.weight(.semibold)).tracking(0.8)
                        .foregroundStyle(Theme.color(for: .high))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(overdue) { item in
                                TaskChip(item: item)
                                    .frame(width: 180)
                                    .draggable(item.uuid.uuidString) { TaskChip(item: item).frame(width: 180) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 32)
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(days, id: \.self) { day in
                            DayColumn(day: day, items: tasks(on: day))
                                .id(day)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 24)
                }
                .onAppear { scrollToToday(proxy, animated: false) }
                .onChange(of: offset) { scrollToToday(proxy, animated: true) }
            }
        }
        .padding(.top, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .textBackgroundColor))
        .navigationTitle("")
        .onChange(of: offset) { newDate = offset == 0 ? cal.startOfDay(for: .now) : weekStart }
    }

    /// Scrolls so today's column is visible; in other weeks back to Monday.
    private func scrollToToday(_ proxy: ScrollViewProxy, animated: Bool) {
        let target = days.first { cal.isDateInToday($0) } ?? days.first
        guard let target else { return }
        // Wait one runloop so the columns are laid out before scrolling.
        DispatchQueue.main.async {
            withAnimation(animated ? .snappy : nil) {
                proxy.scrollTo(target, anchor: .leading)
            }
        }
    }

    private var weekRange: String {
        let end = cal.date(byAdding: .day, value: 6, to: weekStart)!
        return "\(weekStart.formatted(.dateTime.day().month(.abbreviated))) – \(end.formatted(.dateTime.day().month(.abbreviated)))"
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        context.insert(TodoItem(title: title, dueDate: newDate))
        newTitle = ""
        addFocused = true
    }
}

struct DayColumn: View {
    let day: Date
    let items: [TodoItem]
    @Environment(\.modelContext) private var context
    @State private var targeted = false
    @State private var adding = false
    @State private var calendars = CalendarStore.shared
    @State private var newTitle = ""
    @FocusState private var fieldFocused: Bool

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                    .font(.caption.weight(.semibold)).tracking(0.8)
                    .foregroundStyle(isToday ? Theme.accent : Color.secondary)
                Text(day.formatted(.dateTime.day()))
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(isToday ? Color.white : Color.primary)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(isToday ? Theme.accent : .clear))
                Spacer()
                Button {
                    adding = true
                    fieldFocused = true
                } label: { Image(systemName: "plus") }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
            }
            .padding(.bottom, 4)

            ForEach(calendars.events(on: day), id: \.listID) { EventChip(event: $0) }

            ForEach(items) { item in
                TaskChip(item: item)
                    .draggable(item.uuid.uuidString) { TaskChip(item: item).frame(width: 160) }
            }

            if adding {
                TextField("Aufgabe", text: $newTitle)
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.accent.opacity(0.5)))
                    .focused($fieldFocused)
                    .onSubmit(add)
                    .onExitCommand { adding = false; newTitle = "" }
            }

            Spacer(minLength: 40)
        }
        .padding(10)
        .frame(width: 170)
        .frame(minHeight: 320, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(targeted ? Theme.accent.opacity(0.12) : Color.primary.opacity(isToday ? 0.04 : 0.02))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(targeted ? Theme.accent.opacity(0.6) : .clear, lineWidth: 1.5)
        )
        .dropDestination(for: String.self) { ids, _ in
            ids.map { moveTask($0, to: day, in: context) }.contains(true)
        } isTargeted: { targeted = $0 }
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        if !title.isEmpty {
            context.insert(TodoItem(title: title, dueDate: Calendar.current.startOfDay(for: day)))
        }
        newTitle = ""
        adding = false
    }
}
