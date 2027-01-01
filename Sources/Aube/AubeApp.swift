import SwiftUI
import AppKit
import Combine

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

    func label(for date: Date, customPattern: String) -> String {
        let day = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        switch self {
        case .dateOnly:
            return day
        case .systemTime:
            return day + " " + date.formatted(date: .omitted, time: .shortened)
        case .time24:
            return day + " " + Self.fixedTime(date, pattern: "HH:mm")
        case .time12:
            return day + " " + Self.fixedTime(date, pattern: "h:mm a")
        case .seconds24:
            return day + " " + Self.fixedTime(date, pattern: "HH:mm:ss")
        case .seconds12:
            return day + " " + Self.fixedTime(date, pattern: "h:mm:ss a")
        case .custom:
            guard Self.isValidCustomPattern(customPattern) else { return day }
            let result = Self.customLabel(date, pattern: customPattern)
            return result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? day : result
        }
    }

    private static func fixedTime(_ date: Date, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func customLabel(_ date: Date, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.calendar = .autoupdatingCurrent
        formatter.timeZone = .autoupdatingCurrent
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

@main
struct AubeApp: App {
    @StateObject private var clock = LocalClock()
    @AppStorage("showTimeInMenu") private var showTime = false
    @AppStorage("showHorizonIcon") private var showIcon = true
    @AppStorage("menuBarFormat") private var formatRaw = ""
    @AppStorage("customMenuBarFormat") private var customFormat = MenuBarFormat.defaultCustomPattern

    private var format: MenuBarFormat {
        MenuBarFormat.resolved(formatRaw, legacyShowTime: showTime)
    }

    var body: some Scene {
        MenuBarExtra {
            CalendarPopover(now: clock.now)
        } label: {
            HStack(spacing: 7) {
                if showIcon {
                    Image("Horizon").renderingMode(.template)
                }
                Text(format.label(for: clock.now, customPattern: customFormat))
                    .monospacedDigit()
            }
            .accessibilityLabel("Aube, \(clock.now.formatted(date: .complete, time: .shortened))")
        }
        .menuBarExtraStyle(.window)
    }
}

final class LocalClock: ObservableObject {
    @Published private(set) var now = Date()
    private var timer: AnyCancellable?
    private var notifications: [AnyCancellable] = []
    private var period: TimeInterval = 60

    init() {
        period = Self.preferredPeriod()
        schedule()
        let center = NotificationCenter.default
        notifications.append(center.publisher(for: .NSSystemClockDidChange)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
        notifications.append(center.publisher(for: .NSSystemTimeZoneDidChange)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
        notifications.append(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
        notifications.append(center.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in
                guard let self, self.period != Self.preferredPeriod() else { return }
                self.refresh()
            })
    }

    private static func preferredPeriod() -> TimeInterval {
        let defaults = UserDefaults.standard
        let format = MenuBarFormat.resolved(defaults.string(forKey: "menuBarFormat") ?? "",
                                           legacyShowTime: defaults.bool(forKey: "showTimeInMenu"))
        let pattern = defaults.string(forKey: "customMenuBarFormat") ?? MenuBarFormat.defaultCustomPattern
        return format.requiresSecondUpdates(customPattern: pattern) ? 1 : 60
    }

    private func schedule() {
        // Align to the next second or minute boundary, rather than drifting.
        let remainder = Date().timeIntervalSince1970.truncatingRemainder(dividingBy: period)
        let interval = max(0.01, period - remainder)
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect().prefix(1).sink { [weak self] _ in self?.refresh() }
    }

    private func refresh() {
        now = Date()
        period = Self.preferredPeriod()
        schedule()
    }
}
