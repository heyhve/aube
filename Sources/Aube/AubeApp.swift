import SwiftUI
import AppKit
import Combine

@main
struct AubeApp: App {
    @StateObject private var clock = LocalClock()
    @AppStorage("showTimeInMenu") private var showTime = false
    @AppStorage("showHorizonIcon") private var showIcon = true

    var body: some Scene {
        MenuBarExtra {
            CalendarPopover(now: clock.now)
        } label: {
            HStack(spacing: 5) {
                if showIcon {
                    Image("Horizon").renderingMode(.template)
                }
                Text(clock.now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                if showTime {
                    Text(clock.now.formatted(date: .omitted, time: .shortened))
                }
            }
            .accessibilityLabel("Aube, \(clock.now.formatted(date: .complete, time: .shortened))")
        }
        .menuBarExtraStyle(.window)

        Settings {
            AubeSettings()
        }
    }
}

final class LocalClock: ObservableObject {
    @Published private(set) var now = Date()
    private var timer: AnyCancellable?
    private var notifications: [AnyCancellable] = []

    init() {
        // Refresh at the next minute boundary, then align again.
        schedule()
        let center = NotificationCenter.default
        notifications.append(center.publisher(for: .NSSystemClockDidChange)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
        notifications.append(center.publisher(for: .NSSystemTimeZoneDidChange)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
        notifications.append(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() })
    }

    private func schedule() {
        let interval = max(0.1, 60 - Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 60))
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect().prefix(1).sink { [weak self] _ in self?.refresh() }
    }

    private func refresh() {
        now = Date()
        schedule()
    }
}
