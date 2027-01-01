import XCTest
@testable import AubeCore

final class PreferencesTests: XCTestCase {
    private func isolatedDefaults(_ body: (UserDefaults) -> Void) {
        let suite = "AubeTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        body(defaults)
    }

    func testFreshPreferencesAndLegacyMigration() {
        isolatedDefaults { defaults in
            let fresh = SettingsDraft.load(defaults: defaults, openAtLogin: false)
            XCTAssertFalse(fresh.compact)
            XCTAssertEqual(fresh.menuFormat, .dateOnly)
            XCTAssertTrue(fresh.showIcon)
            XCTAssertFalse(fresh.showAgenda)
            XCTAssertFalse(fresh.showWorldClocks)
            XCTAssertEqual(fresh.calendarFilter, .all)
            XCTAssertEqual(fresh.worldClockLayout, .list)
            XCTAssertEqual(fresh.worldClockFormat, .system)

            defaults.set(true, forKey: "showTimeInMenu")
            defaults.set("automatic", forKey: "worldClockLayout")
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: false).menuFormat, .systemTime)
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: false).worldClockLayout, .list)
            defaults.set("cards", forKey: "worldClockLayout")
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: false).worldClockLayout, .cards)
            defaults.set("unknown", forKey: "worldClockLayout")
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: false).worldClockLayout, .list)
            XCTAssertEqual(Set(WorldClockLayout.allCases), Set([.cards, .list]))
        }
    }

    func testDraftEditsDoNotPersistUntilSaveAndRoundTrip() {
        isolatedDefaults { defaults in
            let saved = SettingsDraft.load(defaults: defaults, openAtLogin: false)
            var draft = saved
            draft.compact = true
            draft.menuFormat = .custom
            draft.customFormat = "EEE HH:mm:ss"
            draft.showIcon = false
            draft.showAgenda = true
            draft.calendarFilter = .selected(["work"])
            draft.showWorldClocks = true
            draft.worldClocks = [WorldClock(id: "Asia/Tokyo"), WorldClock(id: "America/Toronto", label: "Home")]
            draft.worldClockFormat = .twentyFourHour
            draft.worldClockLayout = .cards
            draft.openAtLogin = true
            // Cancel = discard the value draft, not persisted in the suite.
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: false), saved)

            draft.persist(defaults: defaults)
            XCTAssertEqual(SettingsDraft.load(defaults: defaults, openAtLogin: true), draft)
            // Startup status must always come from the OS, not a stored preference.
            XCTAssertNil(defaults.object(forKey: "openAtLogin"))
            XCTAssertFalse(SettingsDraft.load(defaults: defaults, openAtLogin: false).openAtLogin)
            XCTAssertTrue(defaults.bool(forKey: "showTimeInMenu"))
        }
    }

    func testHidingModulesPreservesSavedChoicesAndOrder() {
        isolatedDefaults { defaults in
            var draft = SettingsDraft.load(defaults: defaults, openAtLogin: false)
            draft.showAgenda = true
            draft.calendarFilter = .selected([])
            draft.showWorldClocks = true
            draft.worldClocks = [WorldClock(id: "Europe/Paris"), WorldClock(id: "Asia/Tokyo", label: "Office")]
            draft.worldClocks.swapAt(0, 1)
            draft.worldClockLayout = .cards
            draft.persist(defaults: defaults)
            draft.showAgenda = false
            draft.showWorldClocks = false
            draft.compact = true
            draft.persist(defaults: defaults)
            let reloaded = SettingsDraft.load(defaults: defaults, openAtLogin: false)
            XCTAssertEqual(reloaded, draft)
            XCTAssertEqual(reloaded.calendarFilter, .selected([]))
            XCTAssertEqual(reloaded.worldClockLayout, .cards)
            XCTAssertEqual(reloaded.worldClocks.first?.displayName, "Office")
        }
    }
}

final class MenuBarFormatTests: XCTestCase {
    private let locale = Locale(identifier: "en_US_POSIX")
    private let zone = TimeZone(secondsFromGMT: 0)!
    private let instant = ISO8601DateFormatter().date(from: "2027-01-01T18:05:07Z")!

    private func label(_ format: MenuBarFormat, pattern: String = "") -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return format.label(for: instant, customPattern: pattern, locale: locale, calendar: calendar, timeZone: zone)
    }

    func testFormatPresetsAndCustomPatterns() {
        XCTAssertTrue(label(.time24).hasSuffix("18:05"))
        XCTAssertTrue(label(.time12).hasSuffix("6:05 PM"))
        XCTAssertTrue(label(.seconds24).hasSuffix("18:05:07"))
        XCTAssertTrue(label(.seconds12).hasSuffix("6:05:07 PM"))
        XCTAssertEqual(label(.custom, pattern: "yyyy-MM-dd HH:mm:ss"), "2027-01-01 18:05:07")
        XCTAssertFalse(label(.dateOnly).contains("18:05"))
        XCTAssertEqual(label(.custom, pattern: "'unbalanced"), label(.dateOnly))
        XCTAssertEqual(MenuBarFormat.resolved("", legacyShowTime: true), .systemTime)
        XCTAssertEqual(MenuBarFormat.resolved("unknown", legacyShowTime: false), .dateOnly)
    }

    func testSecondRefreshAndInvalidPatterns() {
        XCTAssertTrue(MenuBarFormat.seconds12.requiresSecondUpdates(customPattern: ""))
        XCTAssertTrue(MenuBarFormat.seconds24.requiresSecondUpdates(customPattern: ""))
        XCTAssertFalse(MenuBarFormat.time24.requiresSecondUpdates(customPattern: "ss"))
        XCTAssertTrue(MenuBarFormat.custom.requiresSecondUpdates(customPattern: "HH:mm:ss"))
        XCTAssertTrue(MenuBarFormat.custom.requiresSecondUpdates(customPattern: "HH:mm:ss.SSS"))
        XCTAssertTrue(MenuBarFormat.custom.requiresSecondUpdates(customPattern: "A"))
        XCTAssertFalse(MenuBarFormat.custom.requiresSecondUpdates(customPattern: "HH:mm 'seconds'"))
        for invalid in ["", "  ", "'unbalanced", "HH:mm\nss", String(repeating: "s", count: 101)] {
            XCTAssertFalse(MenuBarFormat.isValidCustomPattern(invalid))
        }
        XCTAssertTrue(MenuBarFormat.isValidCustomPattern("EEE, MMM d HH:mm"))
    }
}
