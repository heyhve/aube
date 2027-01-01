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

    func testEveryMonthAcrossMultipleYears() {
        for firstWeekday in 1...7 {
            var c = calendar
            c.firstWeekday = firstWeekday
            let grid = MonthGrid(calendar: c)
            for year in 2024...2030 {
                for month in 1...12 {
                    let start = date(year, month)
                    let cells = grid.dates(in: start)
                    let days = cells.compactMap { $0 }
                    let expectedCount = c.range(of: .day, in: .month, for: start)!.count
                    XCTAssertEqual(cells.count % 7, 0)
                    XCTAssertEqual(days.count, expectedCount)
                    XCTAssertEqual(days.map { c.component(.day, from: $0) }, Array(1...expectedCount))
                    XCTAssertEqual(cells.firstIndex(where: { $0 != nil }), (c.component(.weekday, from: start) - firstWeekday + 7) % 7)
                    XCTAssertEqual(grid.moving(grid.moving(start, months: 1), months: -1), start)
                }
            }
        }
    }

    func testMonthGridAcrossDaylightSavingTransitions() {
        var c = calendar
        c.timeZone = TimeZone(identifier: "America/Toronto")!
        let grid = MonthGrid(calendar: c)
        for month in [3, 11] {
            let start = c.date(from: DateComponents(year: 2027, month: month, day: 1))!
            let days = grid.dates(in: start).compactMap { $0 }
            XCTAssertEqual(days.count, c.range(of: .day, in: .month, for: start)!.count)
            XCTAssertTrue(days.allSatisfy { c.component(.hour, from: $0) == 0 })
        }
    }
}
