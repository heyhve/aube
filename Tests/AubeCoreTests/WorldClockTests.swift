import XCTest
@testable import AubeCore

final class WorldClockTests: XCTestCase {
    private func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }

    func testCalendarFilterDistinguishesAllFromNone() {
        XCTAssertEqual(CalendarFilter(storage: ""), .all)
        XCTAssertTrue(CalendarFilter.all.includes("new-calendar"))
        XCTAssertEqual(CalendarFilter(storage: "[]"), .selected([]))
        XCTAssertFalse(CalendarFilter(storage: "[]").includes("any-calendar"))
        let filter = CalendarFilter.selected(["work", "personal"])
        XCTAssertTrue(filter.includes("work"))
        XCTAssertFalse(filter.includes("holidays"))
        XCTAssertEqual(CalendarFilter(storage: filter.storage), filter)
        XCTAssertEqual(CalendarFilter(storage: "invalid"), .selected([]))
    }

    func testOffsetsFollowSeasonalRules() {
        let clock = WorldClock(id: "America/Toronto")
        let paris = TimeZone(identifier: "Europe/Paris")!
        XCTAssertEqual(clock.difference(at: date("2027-01-01T12:00:00Z"), relativeTo: paris), "−6h")
        // North America has moved to summer time, Europe has not yet.
        XCTAssertEqual(clock.difference(at: date("2027-03-20T12:00:00Z"), relativeTo: paris), "−5h")
        XCTAssertEqual(clock.difference(at: date("2027-07-01T12:00:00Z"), relativeTo: paris), "−6h")
    }

    func testFractionalOffsetAndCivilDateRollover() {
        let india = WorldClock(id: "Asia/Kolkata")
        let utc = TimeZone(secondsFromGMT: 0)!
        let instant = date("2027-01-01T22:00:00Z")
        XCTAssertEqual(india.difference(at: instant, relativeTo: utc), "+5h30m")
        XCTAssertEqual(india.dayLabel(at: instant, relativeTo: utc), "+1d")
        let toronto = WorldClock(id: "America/Toronto")
        XCTAssertEqual(toronto.dayLabel(at: date("2027-01-01T01:00:00Z"), relativeTo: utc), "−1d")
        XCTAssertNil(india.dayLabel(at: date("2027-01-01T12:00:00Z"), relativeTo: utc))
        XCTAssertEqual(WorldClock(id: "Pacific/Kiritimati").dayDifference(
            at: date("2027-01-01T10:30:00Z"), relativeTo: TimeZone(secondsFromGMT: -12 * 3600)!), 2)
    }

    func testClockPersistenceAndFormat() {
        let clocks = [WorldClock(id: "America/Toronto", label: "Home"), WorldClock(id: "Europe/Paris")]
        XCTAssertEqual(WorldClock.decode(WorldClock.encode(clocks)), clocks)
        XCTAssertEqual(WorldClock.decode(WorldClock.encode(clocks + [clocks[0], WorldClock(id: "invalid")])), clocks)
        XCTAssertEqual(clocks[0].displayName, "Home")
        let instant = date("2027-01-01T18:05:00Z")
        XCTAssertEqual(clocks[0].time(at: instant, format: .twentyFourHour, locale: Locale(identifier: "en_US_POSIX")), "13:05")
        XCTAssertEqual(clocks[0].time(at: instant, format: .twelveHour, locale: Locale(identifier: "en_US_POSIX")), "1:05 PM")
        XCTAssertTrue(WorldClock.matches("New York", excluding: []).contains("America/New_York"))
        XCTAssertFalse(WorldClock.matches("Toronto", excluding: ["America/Toronto"]).contains("America/Toronto"))
    }

    func testSearchAcceptsFullIANAIDAndWhitespace() {
        XCTAssertTrue(WorldClock.matches("  America/New_York  ", excluding: []).contains("America/New_York"))
        XCTAssertTrue(WorldClock.matches("tOrOnTo", excluding: []).contains("America/Toronto"))
        XCTAssertTrue(WorldClock.matches("UTC", excluding: []).contains("UTC"))
        XCTAssertTrue(WorldClock.matches(" ", excluding: []).isEmpty)
        XCTAssertEqual(WorldClock.decode("not JSON"), [])
        XCTAssertEqual(WorldClock(id: "Asia/Tokyo", label: "   ").displayName, "Tokyo")
    }

    func testQuarterHourAndLocalOffset() {
        let instant = date("2027-01-01T12:00:00Z")
        let utc = TimeZone(secondsFromGMT: 0)!
        XCTAssertEqual(WorldClock(id: "Asia/Kathmandu").difference(at: instant, relativeTo: utc), "+5h45m")
        XCTAssertEqual(WorldClock(id: "UTC").difference(at: instant, relativeTo: utc), "Local")
        XCTAssertEqual(WorldClock(id: "invalid").time(at: instant, format: .system), "—")
    }
}
