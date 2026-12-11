import SwiftUI
import EventKit

/// Row for an event in the day list.
struct EventRow: View {
    let event: EKEvent

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(event.color)
                .frame(width: 4, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(event.title ?? "Termin")
                    .lineLimit(1)
                Text(timeRange)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let name = event.calendar?.title {
                Text(name)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(event.color.opacity(0.08)))
    }

    private var timeRange: String {
        if event.isAllDay { return "ganztägig" }
        let s = event.startDate.formatted(date: .omitted, time: .shortened)
        let e = event.endDate.formatted(date: .omitted, time: .shortened)
        return "\(s) – \(e)"
    }
}

/// Compact event pill for week and month views.
struct EventChip: View {
    let event: EKEvent
    var compact = false

    var body: some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(event.color)
                .frame(width: 3)
            if !event.isAllDay && !compact {
                Text(event.timeText)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(event.title ?? "Termin")
                .font(compact ? .caption2 : .caption)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(height: compact ? 14 : 18)
        .padding(.horizontal, 4)
        .padding(.vertical, compact ? 1 : 3)
        .background(RoundedRectangle(cornerRadius: 4).fill(event.color.opacity(0.12)))
        .help("\(event.title ?? "Termin") · \(event.timeText)")
    }
}

/// Shown when calendar access hasn't been granted yet.
struct CalendarConnectBanner: View {
    @State private var calendars = CalendarStore.shared

    var body: some View {
        switch calendars.access {
        case .granted:
            EmptyView()
        case .unknown:
            banner(text: "Verbinde deinen Kalender, um Termine neben deinen Aufgaben zu sehen.",
                   button: "Kalender verbinden") {
                Task { await calendars.requestAccess() }
            }
        case .denied:
            banner(text: "Kein Kalenderzugriff. Erlaube ihn in den Systemeinstellungen unter Datenschutz → Kalender.",
                   button: "Einstellungen öffnen") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }

    private func banner(text: String, button: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.title3)
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
            Button(button, action: action)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.accent.opacity(0.08)))
    }
}
