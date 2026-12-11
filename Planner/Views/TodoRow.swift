import SwiftUI
import SwiftData

struct TodoRow: View {
    @Bindable var item: TodoItem
    var showDate: Bool = false
    @Environment(\.modelContext) private var context
    @State private var hovering = false
    @State private var editing = false

    var body: some View {
        HStack(spacing: 12) {
            CheckCircle(item: item)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .strikethrough(item.isDone, color: .secondary)
                    .foregroundStyle(item.isDone ? .secondary : .primary)
                    .lineLimit(2)
                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if showDate, let due = item.dueDate {
                Text(due, format: .dateTime.day().month(.abbreviated))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.color(for: .high))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.color(for: .high).opacity(0.12), in: Capsule())
            }

            Image(systemName: "ellipsis.circle")
                .foregroundStyle(.secondary)
                .opacity(hovering ? 1 : 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(hovering ? Color.primary.opacity(0.05) : .clear)
        )
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture { editing = true }
        .popover(isPresented: $editing, arrowEdge: .trailing) { TaskEditor(item: item) }
        .draggable(item.uuid.uuidString) {
            TaskChip(item: item).frame(width: 200)
        }
        .contextMenu { TaskContextMenu(item: item) }
    }
}

struct TaskContextMenu: View {
    let item: TodoItem
    @Environment(\.modelContext) private var context

    var body: some View {
        Menu("Priorität") {
            ForEach(Priority.allCases.reversed()) { p in
                Button(p.label) { item.priority = p }
            }
        }
        Menu("Verschieben auf") {
            Button("Heute") { move(days: 0) }
            Button("Morgen") { move(days: 1) }
            Button("Nächste Woche") { move(days: 7) }
            Divider()
            Button("Kein Datum") { item.dueDate = nil }
        }
        Divider()
        Button("Löschen", role: .destructive) { context.delete(item) }
    }

    private func move(days: Int) {
        let today = Calendar.current.startOfDay(for: .now)
        item.dueDate = Calendar.current.date(byAdding: .day, value: days, to: today)
    }
}

/// Compact card used in week and month views.
struct TaskChip: View {
    @Bindable var item: TodoItem
    var compact = false
    @State private var editing = false
    @State private var hovering = false

    var body: some View {
        HStack(spacing: compact ? 5 : 8) {
            CheckCircle(item: item, size: compact ? 11 : 14)
            Text(item.title)
                .font(compact ? .caption : .callout)
                .strikethrough(item.isDone, color: .secondary)
                .foregroundStyle(item.isDone ? .secondary : .primary)
                .lineLimit(compact ? 1 : 3)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 6 : 10)
        .padding(.vertical, compact ? 3 : 8)
        .background(
            RoundedRectangle(cornerRadius: compact ? 5 : 8, style: .continuous)
                .fill(Color.primary.opacity(hovering ? 0.09 : 0.05))
        )
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture { editing = true }
        .popover(isPresented: $editing, arrowEdge: .trailing) { TaskEditor(item: item) }
        .contextMenu { TaskContextMenu(item: item) }
    }
}
