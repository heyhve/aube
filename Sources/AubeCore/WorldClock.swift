import Foundation

/// Empty storage means all calendars; an explicit empty array means no calendars.
public enum CalendarFilter: Equatable {
    case all
    case selected(Set<String>)

    public init(storage: String) {
        if storage.isEmpty {
            self = .all
        } else if let ids = try? JSONDecoder().decode([String].self, from: Data(storage.utf8)) {
            self = .selected(Set(ids))
        } else {
            // Fail closed rather than exposing events from unselected calendars.
            self = .selected([])
        }
    }

    public var storage: String {
        switch self {
        case .all: return ""
        case .selected(let ids):
            return (try? String(decoding: JSONEncoder().encode(ids.sorted()), as: UTF8.self)) ?? "[]"
        }
    }

    public func includes(_ id: String) -> Bool {
        switch self {
        case .all: return true
        case .selected(let ids): return ids.contains(id)
        }
    }
}

public enum WorldClockFormat: String, CaseIterable {
    case system, twelveHour, twentyFourHour

    public var title: String {
        switch self {
        case .system: return "System"
        case .twelveHour: return "12-hour"
        case .twentyFourHour: return "24-hour"
        }
    }
}

public struct WorldClock: Codable, Equatable, Identifiable {
    public let id: String
    public var label: String

    public init(id: String, label: String = "") {
        self.id = id
        self.label = label
    }

    public var city: String {
        id.split(separator: "/").last.map(String.init)?.replacingOccurrences(of: "_", with: " ") ?? id
    }

    public var displayName: String {
        let custom = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? city : custom
    }

    public var timeZone: TimeZone? { TimeZone(identifier: id) }

    public static var availableIDs: [String] {
        Array(Set(TimeZone.knownTimeZoneIdentifiers + ["UTC", TimeZone.autoupdatingCurrent.identifier])).sorted()
    }

    public static func matches(_ query: String, excluding: Set<String>) -> [String] {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "_", with: " ")
        guard !search.isEmpty else { return [] }
        return availableIDs.filter { id in
            !excluding.contains(id) && id.replacingOccurrences(of: "_", with: " ")
                .range(of: search, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }.sorted { a, b in
            let aCity = WorldClock(id: a).city
            let bCity = WorldClock(id: b).city
            let aExact = aCity.compare(search, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            let bExact = bCity.compare(search, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            if aExact != bExact { return aExact }
            return aCity.localizedStandardCompare(bCity) == .orderedAscending
        }
    }

    public static func decode(_ value: String) -> [WorldClock] {
        let decoded = (try? JSONDecoder().decode([WorldClock].self, from: Data(value.utf8))) ?? []
        var seen = Set<String>()
        return decoded.filter { $0.timeZone != nil && seen.insert($0.id).inserted }
    }

    public static func encode(_ clocks: [WorldClock]) -> String {
        (try? String(decoding: JSONEncoder().encode(clocks), as: UTF8.self)) ?? "[]"
    }

    public func time(at date: Date, format: WorldClockFormat, locale: Locale = .autoupdatingCurrent) -> String {
        guard let timeZone else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        switch format {
        case .system: formatter.timeStyle = .short
        case .twelveHour: formatter.dateFormat = "h:mm a"
        case .twentyFourHour: formatter.dateFormat = "HH:mm"
        }
        return formatter.string(from: date)
    }

    public func difference(at date: Date, relativeTo localZone: TimeZone = .autoupdatingCurrent) -> String {
        guard let timeZone else { return "—" }
        let seconds = timeZone.secondsFromGMT(for: date) - localZone.secondsFromGMT(for: date)
        guard seconds != 0 else { return "Local" }
        let minutes = abs(seconds) / 60
        let hours = minutes / 60
        let remainder = minutes % 60
        let sign = seconds > 0 ? "+" : "−"
        if remainder == 0 { return "\(sign)\(hours)h" }
        if hours == 0 { return "\(sign)\(remainder)m" }
        return "\(sign)\(hours)h\(remainder)m"
    }

    /// Compare civil dates, not elapsed 24-hour periods (which fail across DST).
    public func dayDifference(at date: Date, relativeTo localZone: TimeZone = .autoupdatingCurrent) -> Int {
        guard let timeZone else { return 0 }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = TimeZone(secondsFromGMT: 0)!
        var local = gregorian
        local.timeZone = localZone
        var remote = gregorian
        remote.timeZone = timeZone
        let fields: Set<Calendar.Component> = [.year, .month, .day]
        guard let l = gregorian.date(from: local.dateComponents(fields, from: date)),
              let r = gregorian.date(from: remote.dateComponents(fields, from: date)) else { return 0 }
        return gregorian.dateComponents([.day], from: l, to: r).day ?? 0
    }

    public func dayLabel(at date: Date, relativeTo localZone: TimeZone = .autoupdatingCurrent) -> String? {
        let delta = dayDifference(at: date, relativeTo: localZone)
        guard delta != 0 else { return nil }
        return delta > 0 ? "+\(delta)d" : "−\(abs(delta))d"
    }
}
