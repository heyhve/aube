import SwiftUI
import AppKit
import Combine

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
