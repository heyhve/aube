import SwiftUI
import AppKit

struct CalendarPopover: View {
    let now: Date
    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()
    private var grid: MonthGrid { MonthGrid() }
    private var calendar: Calendar { grid.calendar }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(now.formatted(date: .complete, time: .omitted))
                        .font(.subheadline).foregroundStyle(.secondary)
                    Text(now.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 27, weight: .semibold)).monospacedDigit()
                }
                Spacer()
                Button("Today", action: selectToday)
                    .controlSize(.small)
            }
            Divider()
            HStack {
                Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.headline)
                Spacer()
                Button {
                    move(-1)
                } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Previous month")
                Button {
                    move(1)
                } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Next month")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(grid.weekdays.enumerated()), id: \.offset) { _, weekday in
                    Text(weekday).font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                ForEach(Array(grid.dates(in: displayedMonth).enumerated()), id: \.offset) { _, date in
                    if let date {
                        dateCell(date)
                    } else {
                        Color.clear.frame(height: 32).accessibilityHidden(true)
                    }
                }
            }
            Divider()
            HStack {
                Button {
                    Task { @MainActor in
                        SettingsWindow.shared.show()
                    }
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Settings")
                Spacer()
                Button("Open Calendar") {
                    NSWorkspace.shared.openApplication(
                        at: URL(fileURLWithPath: "/System/Applications/Calendar.app"),
                        configuration: NSWorkspace.OpenConfiguration(),
                        completionHandler: nil
                    )
                }
                    .buttonStyle(.borderless)
                    .font(.caption)
            }
        }
        .padding(16)
        .frame(width: 336)
        .onAppear(perform: selectToday)
    }

    private func dateCell(_ date: Date) -> some View {
        let selected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDate(date, inSameDayAs: now)
        return Button {
            selectedDate = date
        } label: {
            Text(date.formatted(.dateTime.day()))
                .font(.system(size: 13, weight: selected || isToday ? .semibold : .regular))
                .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : (isToday ? Color.accentColor : Color.primary))
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func selectToday() {
        displayedMonth = grid.start(of: now)
        selectedDate = now
    }

    private func move(_ months: Int) {
        displayedMonth = grid.moving(displayedMonth, months: months)
        selectedDate = displayedMonth
    }
}

struct AubeSettings: View {
    @AppStorage("showTimeInMenu") private var showTime = false
    @AppStorage("showHorizonIcon") private var showIcon = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Show time in menu bar", isOn: $showTime)
                .toggleStyle(.switch)
            Toggle("Show Horizon icon", isOn: $showIcon)
                .toggleStyle(.switch)
            Divider()
            HStack {
                Spacer()
                Button("Quit Aube") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(24)
        .frame(width: 360)
    }
}

/// A menu bar-only app has no ordinary SwiftUI window to bring forward.
/// Keep one explicitly owned settings window and reuse it on every click.
@MainActor
final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    private init() {}

    func show() {
        let settingsWindow: NSWindow
        if let window {
            settingsWindow = window
        } else {
            let hosting = NSHostingController(rootView: AubeSettings())
            let newWindow = NSWindow(contentViewController: hosting)
            newWindow.title = "Aube Settings"
            newWindow.styleMask = [.titled, .closable]
            newWindow.isReleasedWhenClosed = false
            newWindow.hidesOnDeactivate = false
            newWindow.collectionBehavior = [.moveToActiveSpace]
            newWindow.setContentSize(NSSize(width: 360, height: 180))
            newWindow.center()
            window = newWindow
            settingsWindow = newWindow
        }

        // LSUIElement apps can activate without adding a Dock icon.
        NSApp.activate()
        settingsWindow.makeKeyAndOrderFront(nil)
    }
}
