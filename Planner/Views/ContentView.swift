import SwiftUI
import SwiftData
import WidgetKit

struct ContentView: View {
    @State private var section: PlannerSection = .today
    @Query private var items: [TodoItem]
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { section }, set: { if let s = $0 { section = s } })) {
                ForEach(PlannerSection.allCases) { item in
                    SidebarRow(section: item,
                               count: items.filter { !$0.isDone && item.contains($0) }.count)
                        .tag(item)
                        .dropDestination(for: String.self) { ids, _ in
                            ids.map { moveTask($0, to: item.defaultDueDate, in: context) }.contains(true)
                        }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            switch section {
            case .week: WeekBoardView()
            case .month: MonthGridView()
            default: TodoListView(section: section)
            }
        }
        .task { ensureUniqueIDs() }
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            WidgetCenter.shared.reloadAllTimelines()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) { AppearanceMenu() }
        }
    }
}

extension ContentView {
    /// Items created before `uuid` existed may share the migrated default value.
    func ensureUniqueIDs() {
        var seen = Set<UUID>()
        for item in items {
            if seen.contains(item.uuid) { item.uuid = UUID() }
            seen.insert(item.uuid)
        }
    }
}

struct SidebarRow: View {
    let section: PlannerSection
    let count: Int

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: section.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(section.color.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            Text(section.rawValue)
            Spacer()
            if count > 0 {
                Text("\(count)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
    }
}
