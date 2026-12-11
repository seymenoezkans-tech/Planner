import SwiftUI
import SwiftData

/// Popover to edit a task's title, notes, date and priority.
struct TaskEditor: View {
    @Bindable var item: TodoItem
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var calendars = CalendarStore.shared
    @State private var addedToCalendar = false

    private var hasDate: Binding<Bool> {
        Binding(
            get: { item.dueDate != nil },
            set: { item.dueDate = $0 ? Calendar.current.startOfDay(for: .now) : nil }
        )
    }

    private var date: Binding<Date> {
        Binding(
            get: { item.dueDate ?? .now },
            set: { item.dueDate = Calendar.current.startOfDay(for: $0) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("Titel", text: $item.title)
                .textFieldStyle(.plain)
                .font(.title3.weight(.semibold))

            TextField("Notizen", text: $item.notes, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(3...8)
                .foregroundStyle(.secondary)

            Divider()

            HStack {
                Toggle("Datum", isOn: hasDate)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Spacer()
                if item.dueDate != nil {
                    DatePicker("", selection: date, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.field)
                }
            }

            HStack(spacing: 8) {
                quickDate("Heute", days: 0)
                quickDate("Morgen", days: 1)
                quickDate("Nächste Woche", days: 7)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Priorität").font(.caption).foregroundStyle(.secondary)
                Picker("Priorität", selection: $item.priority) {
                    ForEach(Priority.allCases.reversed()) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            HStack {
                Button(role: .destructive) {
                    context.delete(item)
                    dismiss()
                } label: {
                    Label("Löschen", systemImage: "trash")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Theme.color(for: .high))
                Spacer()
                if calendars.access == .granted {
                    Button(addedToCalendar ? "Im Kalender ✓" : "In Kalender eintragen") {
                        addedToCalendar = calendars.addEvent(for: item)
                    }
                    .disabled(addedToCalendar)
                    .help("Als ganztägigen Termin in deinen Standardkalender eintragen")
                }
                Button("Fertig") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 320)
    }

    private func quickDate(_ title: String, days: Int) -> some View {
        Button(title) {
            let today = Calendar.current.startOfDay(for: .now)
            item.dueDate = Calendar.current.date(byAdding: .day, value: days, to: today)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}

/// Small checkbox circle colored by priority.
struct CheckCircle: View {
    @Bindable var item: TodoItem
    var size: CGFloat = 18

    var body: some View {
        let color = Theme.color(for: item.priority)
        Button {
            withAnimation(.snappy) { item.isDone.toggle() }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(color, lineWidth: 1.6)
                    .background(Circle().fill(item.isDone ? color : .clear))
                if item.isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.5, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

/// Moves the task with the given uuid string to `day`.
@MainActor
func moveTask(_ uuidString: String, to day: Date?, in context: ModelContext) -> Bool {
    guard let uuid = UUID(uuidString: uuidString) else { return false }
    let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.uuid == uuid })
    guard let item = try? context.fetch(descriptor).first else { return false }
    withAnimation(.snappy) {
        item.dueDate = day.map { Calendar.current.startOfDay(for: $0) }
    }
    return true
}
