import Foundation

/// A calendar date with no time or zone: "the 6th of December at the place".
public struct LocalDay: Hashable, Codable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// Reads the API's "2026-12-6" (month and day may be unpadded).
    public init?(_ text: String) {
        let parts = text.split(separator: "-").map { Int($0) }
        guard parts.count == 3, let y = parts[0], let m = parts[1], let d = parts[2],
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(year: y, month: m, day: d)
    }

    /// The date it is at `timeZone` at the instant `date`.
    public init(_ date: Date, in timeZone: TimeZone) {
        let c = Self.calendar(timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    /// "2026-12-06"
    public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }

    public static func calendar(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    private static let utc = calendar(TimeZone(identifier: "UTC")!)

    /// Noon UTC of this date: safe for date arithmetic.
    public var noonUTC: Date {
        Self.utc.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    public func adding(days: Int) -> LocalDay {
        LocalDay(Self.utc.date(byAdding: .day, value: days, to: noonUTC)!, in: Self.utc.timeZone)
    }

    public var firstOfMonth: LocalDay { LocalDay(year: year, month: month, day: 1) }

    public var firstOfNextMonth: LocalDay {
        month == 12 ? LocalDay(year: year + 1, month: 1, day: 1) : LocalDay(year: year, month: month + 1, day: 1)
    }

    public var daysLeftInMonth: Int {
        Self.utc.range(of: .day, in: .month, for: noonUTC)!.count - day
    }

    /// 1 = Sunday ... 6 = Friday.
    public var weekday: Int { Self.utc.component(.weekday, from: noonUTC) }
    public var isFriday: Bool { weekday == 6 }

    /// The instant of a wall-clock time on this date in `timeZone`.
    public func date(at time: ClockTime, in timeZone: TimeZone) -> Date? {
        Self.calendar(timeZone).date(from: DateComponents(year: year, month: month, day: day, hour: time.hour, minute: time.minute))
    }

    public static func < (a: LocalDay, b: LocalDay) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}

/// A wall-clock time as the API writes it: "6:05 am", "12:12 pm".
public struct ClockTime: Equatable, Sendable {
    public let hour: Int
    public let minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    public init?(_ text: String) {
        let parts = text.trimmingCharacters(in: .whitespaces).lowercased().split(separator: " ")
        guard let clock = parts.first else { return nil }
        let numbers = clock.split(separator: ":").map { Int($0) }
        guard numbers.count == 2, var h = numbers[0], let m = numbers[1], (0...59).contains(m) else { return nil }
        if parts.count == 2 {
            guard (1...12).contains(h), parts[1] == "am" || parts[1] == "pm" else { return nil }
            h %= 12
            if parts[1] == "pm" { h += 12 }
        } else {
            guard parts.count == 1, (0...23).contains(h) else { return nil }
        }
        self.init(hour: h, minute: m)
    }

    public var minutesFromMidnight: Int { hour * 60 + minute }
}
