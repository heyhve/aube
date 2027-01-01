import SwiftUI
import AppKit

enum PopoverLayout: String, CaseIterable {
    case standard
    case compact

    var title: String {
        switch self {
        case .standard: return "Standard"
        case .compact: return "Compact"
        }
    }
}

struct CalendarPopover: View {
    let now: Date
    @AppStorage("popoverLayout") private var layout: PopoverLayout = .standard
    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()
    private var grid: MonthGrid { MonthGrid() }
    private var calendar: Calendar { grid.calendar }
    private var isCompact: Bool { layout == .compact }
    private var dayHeight: CGFloat { isCompact ? 20 : 32 }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 4 : 12) {
            header
            Divider()
            monthNavigation
            calendarGrid
            if !isCompact {
                Divider()
                HStack {
                    settingsButton
                    Spacer()
                    Button("Open Calendar", action: openCalendar)
                        .buttonStyle(.borderless)
                        .font(.caption)
                }
            }
        }
        .padding(isCompact ? 8 : 16)
        .frame(width: isCompact ? 310 : 336)
        .onAppear(perform: selectToday)
    }

    @ViewBuilder
    private var header: some View {
        if isCompact {
            HStack(spacing: 4) {
                Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .help(now.formatted(date: .complete, time: .omitted))
                Spacer(minLength: 4)
                Text(now.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .fixedSize()
                settingsButton
            }
        } else {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(now.formatted(date: .complete, time: .omitted))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(now.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 27, weight: .semibold))
                        .monospacedDigit()
                }
                Spacer()
                Button("Today", action: selectToday)
                    .controlSize(.small)
            }
        }
    }

    private var monthNavigation: some View {
        HStack(spacing: isCompact ? 4 : 8) {
            Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                .font(isCompact ? .system(size: 12, weight: .medium) : .headline)
                .lineLimit(1)
            Spacer(minLength: 4)
            if isCompact {
                Button(action: openCalendar) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Open Calendar")
                .help("Open Calendar")

                Button("Today", action: selectToday)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .buttonStyle(.plain)
                    .padding(.horizontal, 2)
                    .frame(minHeight: 20)
            }
            monthButton(-1)
            monthButton(1)
        }
    }

    private func monthButton(_ direction: Int) -> some View {
        Button {
            move(direction)
        } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: isCompact ? 11 : 13))
                .frame(minWidth: isCompact ? 20 : 22, minHeight: isCompact ? 20 : 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel(direction < 0 ? "Previous month" : "Next month")
        .help(direction < 0 ? "Previous month" : "Next month")
    }

    private var calendarGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: isCompact ? 0 : 4), count: 7),
            spacing: isCompact ? 0 : 4
        ) {
            ForEach(Array(grid.weekdays.enumerated()), id: \.offset) { _, weekday in
                Text(weekday)
                    .font(isCompact ? .system(size: 10) : .caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: isCompact ? 16 : 20)
            }
            ForEach(Array(grid.dates(in: displayedMonth).enumerated()), id: \.offset) { _, date in
                if let date {
                    dateCell(date)
                } else {
                    Color.clear.frame(height: dayHeight).accessibilityHidden(true)
                }
            }
        }
    }

    private func dateCell(_ date: Date) -> some View {
        let selected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDate(date, inSameDayAs: now)
        return Button {
            selectedDate = date
        } label: {
            Text(date.formatted(.dateTime.day()))
                .font(.system(size: isCompact ? 11 : 13, weight: selected || isToday ? .semibold : .regular))
                .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : (isToday ? Color.accentColor : Color.primary))
                .frame(maxWidth: .infinity)
                .frame(height: dayHeight)
                .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: isCompact ? 4 : 7))
                .padding(.horizontal, isCompact ? 5 : 0)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var settingsButton: some View {
        Button {
            Task { @MainActor in
                SettingsWindow.shared.show()
            }
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: isCompact ? 12 : 14))
                .frame(minWidth: 20, minHeight: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel("Settings")
        .help("Settings")
    }

    private func selectToday() {
        displayedMonth = grid.start(of: now)
        selectedDate = now
    }

    private func move(_ months: Int) {
        displayedMonth = grid.moving(displayedMonth, months: months)
        selectedDate = displayedMonth
    }

    private func openCalendar() {
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: "/System/Applications/Calendar.app"),
            configuration: NSWorkspace.OpenConfiguration(),
            completionHandler: nil
        )
    }
}

struct AubeSettings: View {
    @AppStorage("popoverLayout") private var layout: PopoverLayout = .standard
    @AppStorage("showTimeInMenu") private var showTime = false
    @AppStorage("showHorizonIcon") private var showIcon = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Popover layout")
                    .font(.subheadline.weight(.medium))
                Picker("Popover layout", selection: $layout) {
                    ForEach(PopoverLayout.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text("Both layouts offer the same features. Compact uses less space.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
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
            newWindow.setContentSize(NSSize(width: 360, height: 270))
            newWindow.center()
            window = newWindow
            settingsWindow = newWindow
        }

        // LSUIElement apps can activate without adding a Dock icon.
        NSApp.activate()
        settingsWindow.makeKeyAndOrderFront(nil)
    }
}
