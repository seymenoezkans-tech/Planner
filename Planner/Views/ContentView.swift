import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var section: PlannerSection = .today
    @Query private var items: [TodoItem]

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(get: { section }, set: { if let s = $0 { section = s } })) {
                ForEach(PlannerSection.allCases) { item in
                    SidebarRow(section: item,
                               count: items.filter { !$0.isDone && item.contains($0) }.count)
                        .tag(item)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            TodoListView(section: section)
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
