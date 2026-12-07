import Foundation

/// The numbers behind the astrolabe clock (as in the Vision Pro app): a 24-hour dial, noon at the top, hours turning clockwise (15 degrees an hour).
/// The drawing (app and widgets) reads this and nothing else, so the picture and the tests cannot drift apart.
public struct AstrolabeModel: Equatable, Sendable {
    public struct Bead: Equatable, Sendable, Identifiable {
        public let prayer: Prayer
        /// Hours since midnight at the place; Isha after midnight is above 24.
        public let hour: Double
        public let angle: Double
        public let isNext: Bool
        public let isCurrent: Bool
        public let isPast: Bool
        public let isIftar: Bool
        public let isJumuah: Bool
        public var id: Prayer { prayer }
        /// Sunrise is drawn hollow: it is not a prayer.
        public var isHollow: Bool { prayer == .sunrise }
    }

    public let beads: [Bead]
    /// Where the brass rule points: now.
    public let ruleAngle: Double
    /// The sun by day, the crescent at night.
    public let isDay: Bool
    /// The day sector, sunrise to Maghrib, in dial degrees.
    public let daySector: ClosedRange<Double>
    /// The elapsed arc (blue), from the last prayer to now.
    public let elapsed: ClosedRange<Double>?
    /// The remaining arc (gold), from now to the next prayer.
    public let remaining: ClosedRange<Double>?
    public let ramadan: Bool
    /// The Ramadan day for the crown label, if any.
    public let ramadanDay: Int?
    public let nextPrayer: Prayer?
    public let nextTime: Date?
    public let nextIsIftar: Bool

    /// 0 degrees at the top (noon); 12:00 -> 0, 18:00 -> 90, 24:00 -> 180, 06:00 -> -90.
    public static func angle(hour: Double) -> Double { (hour - 12) * 15 }

    /// Hours since midnight of `day` at `zone` (above 24 after midnight).
    public static func hour(of date: Date, on day: LocalDay, in zone: TimeZone) -> Double {
        // Wall-clock hours, so a clock-change day still reads as the dial reads (not elapsed hours).
        let c = LocalDay.calendar(zone).dateComponents([.hour, .minute, .second], from: date)
        let wall = Double(c.hour!) + Double(c.minute!) / 60 + Double(c.second!) / 3600
        let there = LocalDay(date, in: zone)
        if there > day { return wall + 24 * Double(max(1, Int(there.noonUTC.timeIntervalSince(day.noonUTC) / 86400 + 0.5))) }
        if there < day { return wall - 24 }
        return wall
    }

    public init?(_ model: DayModel, in zone: TimeZone) {
        let day = model.shown.day
        func hr(_ date: Date) -> Double { Self.hour(of: date, on: day, in: zone) }
        let nextPrayer = model.next?.day == day ? model.next?.prayer : nil
        let rule = hr(model.now)
        var beads: [Bead] = []
        for prayer in Prayer.allCases {
            let time = model.shown[prayer]
            let hour = hr(time)
            beads.append(Bead(prayer: prayer, hour: hour, angle: Self.angle(hour: hour),
                              isNext: prayer == nextPrayer, isCurrent: model.current == prayer, isPast: time <= model.now,
                              isIftar: model.isRamadan && prayer == .maghrib,
                              isJumuah: prayer == .dhuhr && day.isFriday))
        }
        self.beads = beads
        self.ruleAngle = Self.angle(hour: rule)
        let sunrise = hr(model.shown[.sunrise]), maghrib = hr(model.shown[.maghrib])
        self.isDay = rule >= sunrise && rule < maghrib
        self.daySector = Self.angle(hour: sunrise)...Self.angle(hour: maghrib)
        let previous = beads.last { $0.hour <= rule && $0.prayer != .sunrise }
        let upcoming = beads.first { $0.hour > rule && $0.prayer != .sunrise }
        self.elapsed = previous.map { $0.angle...Self.angle(hour: rule) }
        self.remaining = upcoming.map { Self.angle(hour: rule)...$0.angle }
        self.ramadan = model.isRamadan
        self.ramadanDay = model.ramadanDay
        self.nextPrayer = model.next?.prayer
        self.nextTime = model.next?.time
        self.nextIsIftar = model.next?.isIftar ?? false
    }
}
