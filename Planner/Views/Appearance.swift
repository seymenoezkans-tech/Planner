import SwiftUI
import AppKit

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "Automatisch (System)"
        case .light: "Hell"
        case .dark: "Dunkel"
        }
    }

    var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    @MainActor
    func apply() {
        switch self {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

/// Toolbar menu to switch between light, dark and system appearance.
struct AppearanceMenu: View {
    @AppStorage("appearance") private var appearance: AppAppearance = .system

    var body: some View {
        Menu {
            Picker("Darstellung", selection: $appearance) {
                ForEach(AppAppearance.allCases) { a in
                    Label(a.label, systemImage: a.symbol).tag(a)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label("Darstellung", systemImage: appearance.symbol)
        }
        .help("Hell- oder Dunkelmodus")
        .onAppear { appearance.apply() }
        .onChange(of: appearance) { appearance.apply() }
    }
}
