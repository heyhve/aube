import Foundation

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

/// The layout is independent of the overall popover size.
enum WorldClockLayout: String, CaseIterable {
    case cards, list

    var title: String {
        switch self {
        case .cards: return "Cards"
        case .list: return "List"
        }
    }

    /// Legacy Auto and missing preferences resolve to List.
    static func resolved(_ raw: String) -> Self {
        Self(rawValue: raw) ?? .list
    }
}

enum MenuBarFormat: String, CaseIterable {
    case dateOnly
    case systemTime
    case time24
    case time12
    case seconds24
    case seconds12
    case custom

    static let defaultCustomPattern = "EEE, MMM d h:mm:ss a"

    var title: String {
        switch self {
        case .dateOnly: return "Date only"
        case .systemTime: return "Date + time (system)"
        case .time24: return "Date + time (24-hour)"
        case .time12: return "Date + time (12-hour)"
        case .seconds24: return "Date + time + seconds (24-hour)"
        case .seconds12: return "Date + time + seconds (12-hour)"
        case .custom: return "Custom format"
        }
    }

    /// The empty format key migrates the original showTimeInMenu preference.
    static func resolved(_ raw: String, legacyShowTime: Bool) -> MenuBarFormat {
        MenuBarFormat(rawValue: raw) ?? (legacyShowTime ? .systemTime : .dateOnly)
    }

    func label(for date: Date, customPattern: String,
               locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent,
               timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar, timeZone: timeZone)
        let day = date.formatted(style.weekday(.abbreviated).day().month(.abbreviated))
        switch self {
        case .dateOnly:
            return day
        case .systemTime:
            return day + " " + date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: timeZone))
        case .time24:
            return day + " " + Self.fixedTime(date, pattern: "HH:mm", timeZone: timeZone)
        case .time12:
            return day + " " + Self.fixedTime(date, pattern: "h:mm a", timeZone: timeZone)
        case .seconds24:
            return day + " " + Self.fixedTime(date, pattern: "HH:mm:ss", timeZone: timeZone)
        case .seconds12:
            return day + " " + Self.fixedTime(date, pattern: "h:mm:ss a", timeZone: timeZone)
        case .custom:
            guard Self.isValidCustomPattern(customPattern) else { return day }
            let result = Self.customLabel(date, pattern: customPattern, locale: locale, calendar: calendar, timeZone: timeZone)
            return result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? day : result
        }
    }

    private static func fixedTime(_ date: Date, pattern: String, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func customLabel(_ date: Date, pattern: String, locale: Locale = .autoupdatingCurrent,
                            calendar: Calendar = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func isValidCustomPattern(_ pattern: String) -> Bool {
        guard !pattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              pattern.count <= 100,
              !pattern.contains(where: { $0.isNewline }),
              pattern.filter({ $0 == "'" }).count % 2 == 0 else { return false }
        return !customLabel(Date(), pattern: pattern).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func requiresSecondUpdates(customPattern: String) -> Bool {
        switch self {
        case .seconds24, .seconds12: return true
        case .custom:
            // Ignore seconds tokens inside quoted literals (e.g. 's').
            var quoted = false
            for character in customPattern {
                if character == "'" { quoted.toggle() }
                else if !quoted && ["s", "S", "A"].contains(character) { return true }
            }
            return false
        default: return false
        }
    }
}

struct SettingsDraft: Equatable {
    var compact: Bool
    var menuFormat: MenuBarFormat
    var customFormat: String
    var showIcon: Bool
    var showAgenda: Bool
    var openAtLogin: Bool
    var calendarFilter: CalendarFilter
    var showWorldClocks: Bool
    var worldClocks: [WorldClock]
    var worldClockFormat: WorldClockFormat
    var worldClockLayout: WorldClockLayout

    static func load(defaults: UserDefaults, openAtLogin: Bool) -> SettingsDraft {
        return SettingsDraft(
            compact: defaults.string(forKey: "popoverLayout") == PopoverLayout.compact.rawValue,
            menuFormat: MenuBarFormat.resolved(defaults.string(forKey: "menuBarFormat") ?? "", legacyShowTime: defaults.bool(forKey: "showTimeInMenu")),
            customFormat: defaults.string(forKey: "customMenuBarFormat") ?? MenuBarFormat.defaultCustomPattern,
            showIcon: defaults.object(forKey: "showHorizonIcon") as? Bool ?? true,
            showAgenda: defaults.object(forKey: "showCalendarEvents") as? Bool ?? false,
            openAtLogin: openAtLogin,
            calendarFilter: CalendarFilter(storage: defaults.string(forKey: "calendarFilter") ?? ""),
            showWorldClocks: defaults.bool(forKey: "showWorldClocks"),
            worldClocks: WorldClock.decode(defaults.string(forKey: "worldClocks") ?? "[]"),
            worldClockFormat: WorldClockFormat(rawValue: defaults.string(forKey: "worldClockFormat") ?? "") ?? .system,
            worldClockLayout: WorldClockLayout.resolved(defaults.string(forKey: "worldClockLayout") ?? "")
        )
    }

    /// Only persisted on Save; login registration is maintained by macOS, never UserDefaults.
    func persist(defaults: UserDefaults = .standard) {
        defaults.set(compact ? PopoverLayout.compact.rawValue : PopoverLayout.standard.rawValue, forKey: "popoverLayout")
        defaults.set(menuFormat.rawValue, forKey: "menuBarFormat")
        defaults.set(customFormat, forKey: "customMenuBarFormat")
        defaults.set(menuFormat != .dateOnly, forKey: "showTimeInMenu")
        defaults.set(showIcon, forKey: "showHorizonIcon")
        defaults.set(showAgenda, forKey: "showCalendarEvents")
        defaults.set(calendarFilter.storage, forKey: "calendarFilter")
        defaults.set(WorldClock.encode(worldClocks), forKey: "worldClocks")
        defaults.set(worldClockFormat.rawValue, forKey: "worldClockFormat")
        defaults.set(worldClockLayout.rawValue, forKey: "worldClockLayout")
        defaults.set(showWorldClocks, forKey: "showWorldClocks")
    }
}

/// Shared by month markers and the selected-day agenda. Calendar intervals are half-open:
/// an event ending at midnight does not appear on the next day.
enum AgendaTiming {
    static func overlaps(start: Date, end: Date, interval: DateInterval) -> Bool {
        if start == end {
            return start >= interval.start && start < interval.end
        }
        return start < interval.end && end > interval.start
    }

    static func label(start: Date, end: Date, allDay: Bool, on date: Date, calendar: Calendar) -> String {
        if allDay { return "All day" }
        guard let day = calendar.dateInterval(of: .day, for: date) else { return "" }
        let style = Date.FormatStyle(date: .omitted, time: .shortened,
                                     locale: calendar.locale ?? .autoupdatingCurrent,
                                     calendar: calendar, timeZone: calendar.timeZone)
        let begins = start < day.start ? "←" : start.formatted(style)
        let ends = end > day.end ? "→" : end.formatted(style)
        return begins + "–" + ends
    }
}

/// Isolate the transition from ServiceManagement so tests can run without changing Login Items.
enum LoginRegistration {
    static func apply<Status>(enabled: Bool, status: () -> Status,
                              isRegistered: (Status) -> Bool,
                              register: () throws -> Void, unregister: () throws -> Void) throws -> Status {
        if enabled != isRegistered(status()) {
            do {
                if enabled { try register() } else { try unregister() }
            } catch {
                if enabled != isRegistered(status()) { throw error }
            }
        }
        let result = status()
        guard enabled == isRegistered(result) else { throw RegistrationError.stateNotConfirmed }
        return result
    }

    private enum RegistrationError: LocalizedError {
        case stateNotConfirmed
        var errorDescription: String? { "macOS did not confirm the requested login item registration." }
    }
}
