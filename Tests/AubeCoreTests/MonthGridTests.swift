import XCTest
@testable import AubeCore

final class MonthGridTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        c.firstWeekday = 2
        return c
    }

    private func date(_ year: Int, _ month: Int, _ day: Int = 1) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    func testLeapFebruaryContains29Days() {
        let dates = MonthGrid(calendar: calendar).dates(in: date(2024, 2))
        XCTAssertEqual(dates.compactMap { $0 }.count, 29)
        XCTAssertEqual(dates.count % 7, 0)
    }

    func testDecemberNavigationCrossesYearBoundary() {
        let next = MonthGrid(calendar: calendar).moving(date(2026, 12, 31), months: 1)
        XCTAssertEqual(next, date(2027, 1))
    }

    func testMondayFirstWeekday() {
        let dates = MonthGrid(calendar: calendar).dates(in: date(2026, 12))
        XCTAssertNil(dates[0])
        XCTAssertEqual(dates[1], date(2026, 12))
    }

    func testSixWeekMonth() {
        let dates = MonthGrid(calendar: calendar).dates(in: date(2026, 8))
        XCTAssertEqual(dates.count, 42)
    }
}
