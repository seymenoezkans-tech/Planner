import SwiftUI
import SwiftData

@main
struct PlannerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 860, minHeight: 560)
                .tint(Theme.accent)
        }
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .modelContainer(SharedStore.container)
    }
}
