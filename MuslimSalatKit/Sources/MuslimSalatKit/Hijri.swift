import Foundation

/// A Hijri date as the API writes it: "1448-06-26".
public struct HijriDate: Equatable, Codable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init?(_ text: String) {
        let parts = text.split(separator: "-").map { Int($0) }
        guard parts.count == 3, let y = parts[0], let m = parts[1], let d = parts[2],
              (1...12).contains(m), (1...30).contains(d) else { return nil }
        self.init(year: y, month: m, day: d)
    }

    public var isRamadan: Bool { month == 9 }

    /// Moves by whole days on the Umm al-Qura calendar; only used when the server's neighbouring day is not saved.
    func shifted(by days: Int) -> HijriDate {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)),
              let moved = calendar.date(byAdding: .day, value: days, to: date) else { return self }
        let c = calendar.dateComponents([.year, .month, .day], from: moved)
        return HijriDate(year: c.year!, month: c.month!, day: c.day!)
    }
}

public enum Ramadan {
    /// The Hijri date shown for `day`, moved by the user's adjustment (-2...2).
    ///
    /// An adjustment of +1 means the local moon sighting is one day ahead of the calculation,
    /// so the day reads as the server reads tomorrow.
    public static func hijri(for day: LocalDay, adjustment: Int, serverHijri: (LocalDay) -> HijriDate?) -> HijriDate? {
        let adjustment = max(-2, min(2, adjustment))
        if let exact = serverHijri(day.adding(days: adjustment)) { return exact }
        return serverHijri(day)?.shifted(by: adjustment)
    }
}
