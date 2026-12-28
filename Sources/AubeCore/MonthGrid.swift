import Foundation

/// Calendar math lives outside SwiftUI so month navigation can be tested independently.
public struct MonthGrid {
    public let calendar: Calendar

    public init(calendar: Calendar = .autoupdatingCurrent) {
        self.calendar = calendar
    }

    public func start(of month: Date) -> Date {
        calendar.dateInterval(of: .month, for: month)?.start ?? calendar.startOfDay(for: month)
    }

    public func moving(_ date: Date, months: Int) -> Date {
        calendar.date(byAdding: .month, value: months, to: start(of: date)) ?? date
    }

    public func dates(in month: Date) -> [Date?] {
        let start = start(of: month)
        guard let days = calendar.range(of: .day, in: .month, for: start) else { return [] }
        let weekday = calendar.component(.weekday, from: start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        var result = Array<Date?>(repeating: nil, count: leading)
        result += (0..<days.count).map { calendar.date(byAdding: .day, value: $0, to: start) }
        let trailing = (7 - result.count % 7) % 7
        result += Array<Date?>(repeating: nil, count: trailing)
        return result
    }

    public var weekdays: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return (0..<7).map { symbols[($0 + first) % 7] }
    }
}
