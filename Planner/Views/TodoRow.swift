import SwiftUI
import SwiftData

struct TodoRow: View {
    @Bindable var item: TodoItem
    var showDate: Bool = false
    @Environment(\.modelContext) private var context
    @State private var hovering = false

    private var priorityColor: Color { Theme.color(for: item.priority) }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy) { item.isDone.toggle() }
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(priorityColor, lineWidth: 1.6)
                        .background(Circle().fill(item.isDone ? priorityColor : .clear))
                    if item.isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 18, height: 18)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)

            Text(item.title)
                .strikethrough(item.isDone, color: .secondary)
                .foregroundStyle(item.isDone ? .secondary : .primary)
                .lineLimit(2)

            Spacer(minLength: 8)

            if showDate, let due = item.dueDate {
                Text(due, format: .dateTime.day().month(.abbreviated))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.color(for: .high))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.color(for: .high).opacity(0.12), in: Capsule())
            }

            Menu {
                Picker("Priorität", selection: $item.priority) {
                    ForEach(Priority.allCases.reversed()) { p in
                        Label(p.label, systemImage: "flag.fill").tag(p)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Image(systemName: "flag.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(priorityColor)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .opacity(hovering || item.priority == .high ? 1 : 0)
            .help("Priorität")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(hovering ? Color.primary.opacity(0.05) : .clear)
        )
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .contextMenu {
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
    }

    private func move(days: Int) {
        let today = Calendar.current.startOfDay(for: .now)
        item.dueDate = Calendar.current.date(byAdding: .day, value: days, to: today)
    }
}
