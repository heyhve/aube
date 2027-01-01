import SwiftUI
import AppKit
import Combine
import EventKit
import ServiceManagement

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

@MainActor
struct CalendarPopover: View {
    let now: Date
    @AppStorage("popoverLayout") private var layout: PopoverLayout = .standard
    @AppStorage("showCalendarEvents") private var showAgenda = false
    @ObservedObject private var eventStore = CalendarEventStore.shared
    @State private var monthEvents: [AgendaEvent] = []
    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()
    private var grid: MonthGrid { MonthGrid() }
    private var calendar: Calendar { grid.calendar }
    private var isCompact: Bool { layout == .compact }
    private var dayHeight: CGFloat { isCompact ? 20 : 32 }
    private var popoverWidth: CGFloat { isCompact ? (showAgenda ? 256 : 200) : 336 }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 4 : 12) {
            header
            Divider()
            monthNavigation
            calendarGrid
            if showAgenda {
                Divider()
                agendaSection
            }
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
        .frame(width: popoverWidth)
        .onAppear {
            selectToday()
            refreshMonthEvents()
        }
        .onChange(of: displayedMonth) { _, _ in refreshMonthEvents() }
        .onChange(of: showAgenda) { _, _ in refreshMonthEvents() }
        .onChange(of: eventStore.authorization) { _, _ in refreshMonthEvents() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            refreshMonthEvents()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshMonthEvents()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            refreshMonthEvents()
        }
    }

    @ViewBuilder
    private var header: some View {
        if isCompact {
            HStack(spacing: 4) {
                Text(now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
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
            Text(isCompact ? displayedMonth.formatted(.dateTime.month(.abbreviated).year()) : displayedMonth.formatted(.dateTime.month(.wide).year()))
                .font(isCompact ? .system(size: 12, weight: .medium) : .headline)
                .lineLimit(1)
            Spacer(minLength: 4)
            if isCompact {
                if !showAgenda { calendarButton }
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
        let count = events(on: date).count
        return Button {
            selectedDate = date
        } label: {
            HStack(spacing: 2) {
                Text(date.formatted(.dateTime.day()))
                    .font(.system(size: isCompact ? 11 : 13, weight: selected || isToday ? .semibold : .regular))
                if isCompact && count > 0 {
                    Circle().fill(selected ? Color(nsColor: .alternateSelectedControlTextColor) : Color.accentColor)
                        .frame(width: 3, height: 3)
                }
            }
            .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : (isToday ? Color.accentColor : Color.primary))
            .frame(maxWidth: .infinity)
            .frame(height: dayHeight)
            .overlay(alignment: .bottom) {
                if !isCompact && count > 0 {
                    Circle().fill(selected ? Color(nsColor: .alternateSelectedControlTextColor) : Color.accentColor)
                        .frame(width: 3, height: 3)
                        .padding(.bottom, 2)
                }
            }
            .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: isCompact ? 4 : 7))
            .padding(.horizontal, isCompact ? 2 : 0)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(Text(count > 0 ? "\(count) events" : ""))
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

    private var calendarButton: some View {
        Button(action: openCalendar) {
            Image(systemName: "calendar")
                .font(.system(size: 11))
                .frame(width: 18, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel("Open Calendar")
        .help("Open Calendar")
    }

    private func refreshMonthEvents() {
        eventStore.refreshAuthorization()
        guard showAgenda, eventStore.hasAccess,
              let month = calendar.dateInterval(of: .month, for: displayedMonth) else {
            monthEvents = []
            return
        }
        monthEvents = eventStore.events(in: month)
    }

    private func events(on date: Date) -> [AgendaEvent] {
        guard showAgenda, eventStore.hasAccess,
              let day = calendar.dateInterval(of: .day, for: date) else { return [] }
        return monthEvents.filter { $0.overlaps(day) }
            .sorted {
                if $0.allDay != $1.allDay { return $0.allDay }
                return $0.start < $1.start
            }
    }

    private var agendaSection: some View {
        let items = events(on: selectedDate)
        return VStack(alignment: .leading, spacing: isCompact ? 4 : 8) {
            HStack(spacing: 4) {
                Text(selectedDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    .font(.system(size: isCompact ? 10 : 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if eventStore.hasAccess {
                    Text(items.count == 1 ? "1 event" : "\(items.count) events")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                if isCompact { calendarButton }
            }
            if !eventStore.hasAccess {
                Text(eventStore.accessMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if items.isEmpty {
                Text("No events scheduled")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if items.count > 4 {
                ScrollView {
                    agendaRows(items)
                }
                .frame(height: isCompact ? 100 : 170)
            } else {
                agendaRows(items)
            }
        }
    }

    private func agendaRows(_ items: [AgendaEvent]) -> some View {
        VStack(alignment: .leading, spacing: isCompact ? 3 : 7) {
            ForEach(items) { event in
                if isCompact {
                    HStack(spacing: 4) {
                        Circle().fill(event.color).frame(width: 5, height: 5)
                        Text(event.timeLabel(on: selectedDate, calendar: calendar))
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: 82, alignment: .leading)
                        Text(event.title)
                            .font(.system(size: 11))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(event.calendarName)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: 48, alignment: .trailing)
                    }
                    .help(event.title + " · " + event.calendarName + " · " + event.timeLabel(on: selectedDate, calendar: calendar))
                    .accessibilityElement(children: .combine)
                } else {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2).fill(event.color)
                            .frame(width: 3, height: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                            Text(event.calendarName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Text(event.timeLabel(on: selectedDate, calendar: calendar))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .help(event.title + " · " + event.calendarName)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func openCalendar() {
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: "/System/Applications/Calendar.app"),
            configuration: NSWorkspace.OpenConfiguration(),
            completionHandler: nil
        )
    }
}

/// Snapshot of event fields only; nothing is written back to EventKit or saved to disk.
struct AgendaEvent: Identifiable {
    let id = UUID()
    let title: String
    let calendarName: String
    let color: Color
    let start: Date
    let end: Date
    let allDay: Bool

    func overlaps(_ interval: DateInterval) -> Bool {
        if start == end {
            return start >= interval.start && start < interval.end
        }
        return start < interval.end && end > interval.start
    }

    func timeLabel(on date: Date, calendar: Calendar) -> String {
        if allDay { return "All day" }
        guard let day = calendar.dateInterval(of: .day, for: date) else { return "" }
        let begins = start < day.start ? "←" : start.formatted(date: .omitted, time: .shortened)
        let ends = end > day.end ? "→" : end.formatted(date: .omitted, time: .shortened)
        return begins + "–" + ends
    }
}

@MainActor
final class CalendarEventStore: ObservableObject {
    static let shared = CalendarEventStore()
    private lazy var store = EKEventStore()
    @Published private(set) var authorization = EKEventStore.authorizationStatus(for: .event)

    private init() {}

    var hasAccess: Bool { authorization == .fullAccess }
    var canRequestAccess: Bool { authorization == .notDetermined || authorization == .writeOnly }

    var accessMessage: String {
        if hasAccess { return "Calendar connected" }
        if canRequestAccess { return "Enable Calendar events and Save to connect." }
        return "Allow full Calendar access in System Settings → Privacy & Security → Calendars."
    }

    func refreshAuthorization() {
        let status = EKEventStore.authorizationStatus(for: .event)
        if authorization != status { authorization = status }
    }

    func requestAccess() async throws {
        refreshAuthorization()
        guard canRequestAccess else { return }
        defer { refreshAuthorization() }
        _ = try await store.requestFullAccessToEvents()
    }

    func events(in interval: DateInterval) -> [AgendaEvent] {
        guard hasAccess, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: nil)
        return store.events(matching: predicate).compactMap { event in
            let start: Date? = event.startDate
            let end: Date? = event.endDate
            guard let start, let end else { return nil }
            let cgColor: CGColor? = event.calendar.cgColor
            let title: String? = event.title
            return AgendaEvent(
                title: title.flatMap { $0.isEmpty ? nil : $0 } ?? "Untitled event",
                calendarName: event.calendar.title,
                color: cgColor.map { Color(cgColor: $0) } ?? .accentColor,
                start: start,
                end: end,
                allDay: event.isAllDay
            )
        }
    }
}

/// Read the real macOS login-item status, rather than storing a separate flag.
private enum LoginItemManager {
    static var status: SMAppService.Status { SMAppService.mainApp.status }

    static func isRegistered(_ status: SMAppService.Status) -> Bool {
        status == .enabled || status == .requiresApproval
    }

    static func apply(_ enabled: Bool) throws -> SMAppService.Status {
        let service = SMAppService.mainApp
        if enabled != isRegistered(service.status) {
            do {
                if enabled {
                    try service.register()
                } else {
                    try service.unregister()
                }
            } catch {
                // A service awaiting approval is registered, but will not launch yet.
                // If macOS did not reach the requested registration state, surface its error.
                if enabled != isRegistered(service.status) { throw error }
            }
        }
        let result = service.status
        guard enabled == isRegistered(result) else {
            throw LoginItemError.stateNotConfirmed
        }
        return result
    }

    private enum LoginItemError: LocalizedError {
        case stateNotConfirmed

        var errorDescription: String? {
            "macOS did not confirm the requested login item registration."
        }
    }
}

private struct SettingsDraft: Equatable {
    var compact: Bool
    var menuFormat: MenuBarFormat
    var customFormat: String
    var showIcon: Bool
    var showAgenda: Bool
    var openAtLogin: Bool

    static var current: SettingsDraft {
        let defaults = UserDefaults.standard
        return SettingsDraft(
            compact: defaults.string(forKey: "popoverLayout") == PopoverLayout.compact.rawValue,
            menuFormat: MenuBarFormat.resolved(defaults.string(forKey: "menuBarFormat") ?? "", legacyShowTime: defaults.bool(forKey: "showTimeInMenu")),
            customFormat: defaults.string(forKey: "customMenuBarFormat") ?? MenuBarFormat.defaultCustomPattern,
            showIcon: defaults.object(forKey: "showHorizonIcon") as? Bool ?? true,
            showAgenda: defaults.object(forKey: "showCalendarEvents") as? Bool ?? false,
            openAtLogin: LoginItemManager.isRegistered(LoginItemManager.status)
        )
    }

    func persist() {
        let defaults = UserDefaults.standard
        defaults.set(compact ? PopoverLayout.compact.rawValue : PopoverLayout.standard.rawValue, forKey: "popoverLayout")
        defaults.set(menuFormat.rawValue, forKey: "menuBarFormat")
        defaults.set(customFormat, forKey: "customMenuBarFormat")
        defaults.set(menuFormat != .dateOnly, forKey: "showTimeInMenu")
        defaults.set(showIcon, forKey: "showHorizonIcon")
        defaults.set(showAgenda, forKey: "showCalendarEvents")
    }
}

private enum SettingsSection: String, CaseIterable {
    case general = "General"
    case display = "Display"
    case calendar = "Calendar"

    var icon: String {
        switch self {
        case .general: return "gearshape"
        case .display: return "slider.horizontal.3"
        case .calendar: return "calendar"
        }
    }
}

@MainActor
struct AubeSettings: View {
    @State private var draft = SettingsDraft.current
    @State private var saved = SettingsDraft.current
    @State private var saving = false
    @State private var message: String?
    @State private var section: SettingsSection = .display
    @State private var loginStatus = LoginItemManager.status
    @ObservedObject private var eventStore = CalendarEventStore.shared

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                sidebar
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(section.rawValue)
                            .font(.system(size: 19, weight: .semibold))
                        switch section {
                        case .general:
                            generalPreferences
                        case .display:
                            displayPreferences
                        case .calendar:
                            calendarPreferences
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            actions
        }
        .frame(width: 490, height: 400)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            eventStore.refreshAuthorization()
            refreshLoginStatus()
        }
        .onChange(of: draft) { _, _ in message = nil }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            eventStore.refreshAuthorization()
            refreshLoginStatus()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(SettingsSection.allCases, id: \.self) { item in
                Button {
                    section = item
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: item.icon)
                            .font(.system(size: 13))
                            .frame(width: 18)
                        Text(item.rawValue)
                            .font(.system(size: 12, weight: section == item ? .semibold : .regular))
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 8)
                    .foregroundStyle(section == item ? Color.accentColor : Color.primary)
                    .background {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(section == item ? Color.accentColor.opacity(0.13) : Color.clear)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(section == item ? [.isSelected] : [])
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(width: 130)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .underPageBackgroundColor).opacity(0.4))
    }

    private var generalPreferences: some View {
        preferenceGroup("Startup") {
            Toggle("Open at Login", isOn: $draft.openAtLogin)
                .toggleStyle(.switch)
                .disabled(saving)
            Text("Start Aube automatically when you sign in to your Mac.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: loginStatus == .enabled ? "checkmark.circle.fill" : "info.circle")
                    .foregroundStyle(loginStatus == .enabled ? Color.green : Color.secondary)
                VStack(alignment: .leading, spacing: 5) {
                    Text(loginStatusLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if loginStatus == .requiresApproval {
                        Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
                            .buttonStyle(.link)
                            .font(.caption)
                    }
                }
            }
        }
    }

    private var loginStatusLabel: String {
        switch loginStatus {
        case .enabled: return "Enabled in macOS Login Items."
        case .requiresApproval: return "Awaiting macOS approval. Enable Aube in Login Items."
        case .notRegistered: return "Not registered in macOS Login Items."
        case .notFound: return "macOS could not find this app’s login service. Use an installed app at a stable location."
        @unknown default: return "Login item status unavailable."
        }
    }

    private func refreshLoginStatus() {
        guard !saving else { return }
        let hadUnsavedLoginChange = draft.openAtLogin != saved.openAtLogin
        loginStatus = LoginItemManager.status
        let actual = LoginItemManager.isRegistered(loginStatus)
        saved.openAtLogin = actual
        if !hadUnsavedLoginChange { draft.openAtLogin = actual }
    }

    private var displayPreferences: some View {
        VStack(alignment: .leading, spacing: 16) {
            preferenceGroup("Popover") {
                VStack(alignment: .leading, spacing: 5) {
                    Toggle("Compact layout", isOn: $draft.compact)
                        .toggleStyle(.switch)
                        .disabled(saving)
                    Text("Use a smaller calendar and denser spacing.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            preferenceGroup("Menu bar") {
                Picker("Format", selection: $draft.menuFormat) {
                    ForEach(MenuBarFormat.allCases, id: \.self) { format in
                        Text(format.title).tag(format)
                    }
                }
                .pickerStyle(.menu)
                .disabled(saving)
                if draft.menuFormat == .custom {
                    TextField("Custom date and time format", text: $draft.customFormat)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                        .disabled(saving)
                    Text("EEE weekday · MMM month · d day · HH 24h · h 12h · mm minutes · ss seconds · a AM/PM")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !validFormat {
                        Text("Enter a non-empty format with balanced quotes (max. 100 characters).")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Divider()
                Toggle("Show Horizon icon", isOn: $draft.showIcon)
                    .toggleStyle(.switch)
                    .disabled(saving)
                Divider()
                menuBarPreview
            }
        }
    }

    private var validFormat: Bool {
        draft.menuFormat != .custom || MenuBarFormat.isValidCustomPattern(draft.customFormat)
    }

    private var menuBarPreview: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Preview")
                .font(.caption)
                .foregroundStyle(.secondary)
            TimelineView(.periodic(from: .now, by: draft.menuFormat.requiresSecondUpdates(customPattern: draft.customFormat) ? 1 : 60)) { context in
                HStack(spacing: 7) {
                    if draft.showIcon {
                        Image("Horizon").renderingMode(.template)
                    }
                    Text(validFormat ? draft.menuFormat.label(for: context.date, customPattern: draft.customFormat) : "—")
                        .font(.system(size: 12))
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
            }
        }
    }

    private var calendarPreferences: some View {
        preferenceGroup("Integration") {
            HStack(alignment: .center, spacing: 10) {
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 35, height: 35)
                        .accessibilityHidden(true)
                } else {
                    Image(systemName: "calendar")
                        .font(.system(size: 24))
                        .frame(width: 35, height: 35)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Apple Calendar")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Uses calendars configured on this Mac.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            Divider()
            Toggle("Show calendar events", isOn: $draft.showAgenda)
                .toggleStyle(.switch)
                .disabled(saving)

            if draft.showAgenda {
                Divider()
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: eventStore.hasAccess ? "checkmark.circle.fill" : "info.circle")
                        .foregroundStyle(eventStore.hasAccess ? Color.green : Color.secondary)
                    Text(eventStore.hasAccess ? "Calendar connected" : eventStore.accessMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func preferenceGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 9, content: content)
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                }
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Quit Aube") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .disabled(saving)
                Spacer()
                Button("Cancel") { SettingsWindow.shared.close() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(saving)
                Button(saving ? "Saving…" : "Save") {
                    Task { @MainActor in await save() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(saving || !validFormat || (draft == saved && !(draft.showAgenda && eventStore.canRequestAccess)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private func save() async {
        guard !saving, validFormat else { return }
        saving = true
        defer { saving = false }

        var selected = draft
        if selected.openAtLogin != saved.openAtLogin {
            do {
                loginStatus = try LoginItemManager.apply(selected.openAtLogin)
            } catch {
                loginStatus = LoginItemManager.status
                saved.openAtLogin = LoginItemManager.isRegistered(loginStatus)
                message = "Could not change Open at Login: " + error.localizedDescription
                return
            }
        } else {
            // Respect external changes in macOS; do not silently re-register an item.
            loginStatus = LoginItemManager.status
        }
        selected.openAtLogin = LoginItemManager.isRegistered(loginStatus)
        let loginNeedsApproval = selected.openAtLogin && loginStatus == .requiresApproval
        selected.persist()
        saved = selected
        draft = selected
        if selected.showAgenda {
            do {
                try await eventStore.requestAccess()
                message = loginNeedsApproval ? "Settings saved. Open at Login awaits macOS approval." : (eventStore.hasAccess ? "Settings saved. Calendar connected." : "Settings saved. Calendar access is not enabled.")
            } catch {
                message = "Settings saved, but Calendar could not be connected. Try again."
            }
        } else {
            message = loginNeedsApproval ? "Settings saved. Open at Login awaits macOS approval." : "Settings saved."
        }
    }
}

/// A menu bar-only app has no ordinary SwiftUI window to bring forward.
/// Keep one explicitly owned settings window and reuse it on every click.
@MainActor
final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    private init() {}

    func close() { window?.close() }

    func show() {
        let settingsWindow: NSWindow
        if let window {
            if !window.isVisible {
                window.contentViewController = NSHostingController(rootView: AubeSettings())
                window.setContentSize(NSSize(width: 490, height: 400))
            }
            settingsWindow = window
        } else {
            let hosting = NSHostingController(rootView: AubeSettings())
            let newWindow = NSWindow(contentViewController: hosting)
            newWindow.title = "Aube Settings"
            newWindow.styleMask = [.titled, .closable]
            newWindow.isReleasedWhenClosed = false
            newWindow.hidesOnDeactivate = false
            newWindow.collectionBehavior = [.moveToActiveSpace]
            newWindow.setContentSize(NSSize(width: 490, height: 400))
            newWindow.center()
            window = newWindow
            settingsWindow = newWindow
        }

        // LSUIElement apps can activate without adding a Dock icon.
        NSApp.activate()
        settingsWindow.makeKeyAndOrderFront(nil)
    }
}
