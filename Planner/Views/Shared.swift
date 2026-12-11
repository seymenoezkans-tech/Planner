import SwiftUI

struct PageHeader<Trailing: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let color: Color
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(eyebrow)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            trailing()
        }
    }
}

extension PageHeader where Trailing == EmptyView {
    init(eyebrow: String, title: String, subtitle: String, color: Color) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle, color: color) { EmptyView() }
    }
}

/// Previous / today / next navigation.
struct PeriodNavigator: View {
    @Binding var offset: Int

    var body: some View {
        HStack(spacing: 4) {
            Button { offset -= 1 } label: { Image(systemName: "chevron.left") }
            Button("Heute") { offset = 0 }.disabled(offset == 0)
            Button { offset += 1 } label: { Image(systemName: "chevron.right") }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}

extension Array where Element == TodoItem {
    func plannerSorted() -> [TodoItem] {
        sorted {
            if $0.isDone != $1.isDone { return !$0.isDone }
            if $0.priorityRaw != $1.priorityRaw { return $0.priorityRaw > $1.priorityRaw }
            return $0.createdAt < $1.createdAt
        }
    }
}

func openCountText(_ n: Int) -> String { n == 0 ? "Alles erledigt" : "\(n) offen" }
