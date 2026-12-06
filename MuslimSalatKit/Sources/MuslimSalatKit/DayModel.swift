import Foundation

/// What the home screen and widgets show at one instant.
public struct DayModel: Sendable {
    public enum RowKind: Equatable, Hashable, Sendable {
        case suhoor, imsak
        case prayer(Prayer)
    }
    public enum RowState: Equatable, Sendable { case past, now, next, later }

    public struct Row: Equatable, Sendable, Identifiable {
        public let kind: RowKind
        public let time: Date
        public let state: RowState
        public let isIftar: Bool
        public let isJumuah: Bool
        public var id: RowKind { kind }
    }

    public struct Upcoming: Equatable, Sendable {
        public let prayer: Prayer
        public let time: Date
        public let day: LocalDay
        public let isIftar: Bool
        public let isJumuah: Bool
    }

    /// The Ramadan line under the countdown.
    public enum Strip: Equatable, Sendable {
        case beforeImsak(imsak: Date)
        case stopEating(fajr: Date)
        case iftar
    }

    public let now: Date
    /// The date it is at the place now.
    public let today: LocalDay
    /// The day listed: tomorrow once today's Isha has passed.
    public let shown: PrayerDay
    public let hijri: HijriDate?
    public let ramadanDay: Int?
    public let rows: [Row]
    public let next: Upcoming?
    /// The one after `next`.
    public let following: Upcoming?
    public let current: Prayer?
    /// 0...1 along the day's arch, from Fajr to Isha.
    public let progress: Double
    /// Where the six moments sit on the arch.
    public let dots: [Double]
    /// How far we are from the previous prayer to the next.
    public let intervalStart: Date
    public let strip: Strip?
    /// Set when the list has rolled over: today's Isha, already past.
    public let passedIsha: Date?
    /// Imsak is the same as Fajr for this method.
    public let imsakEqualsFajr: Bool

    public var showsTomorrow: Bool { shown.day > today }
    public var isRamadan: Bool { ramadanDay != nil }

    public init?(timetable: Timetable, settings: AppSettings, now: Date) {
        let zone = timetable.timeZone
        let today = LocalDay(now, in: zone)
        // The first of yesterday, today, tomorrow whose Isha is still to come (Isha can fall after midnight).
        let candidates = [-1, 0, 1].compactMap { timetable[today.adding(days: $0)] }
        guard let shown = candidates.first(where: { $0.isha > now }) else { return nil }
        self.now = now
        self.today = today
        self.shown = shown

        let adjustment = settings.hijriAdjustment
        let hijri = timetable.hijri(for: shown.day, adjustment: adjustment)
        self.hijri = hijri
        self.ramadanDay = hijri?.isRamadan == true ? hijri?.day : nil

        // Every prayer from yesterday through the day after tomorrow, to find what is next and current.
        var events: [Upcoming] = []
        for offset in -2...2 {
            guard let day = timetable[shown.day.adding(days: offset)] else { continue }
            let ramadan = timetable.isRamadan(day.day, adjustment: adjustment)
            for prayer in Prayer.five {
                events.append(Upcoming(prayer: prayer, time: day[prayer], day: day.day,
                                       isIftar: ramadan && prayer == .maghrib,
                                       isJumuah: prayer == .dhuhr && day.day.isFriday))
            }
        }
        events.sort { $0.time < $1.time }
        let upcoming = events.filter { $0.time > now }
        let next = upcoming.first
        self.next = next
        self.following = upcoming.dropFirst().first
        let previous = events.last { $0.time <= now }

        var current: Prayer?
        if let previous, previous.day == shown.day {
            // Fajr ends at sunrise.
            if previous.prayer != .fajr || shown[.sunrise] > now { current = previous.prayer }
        }
        self.current = current
        self.intervalStart = previous?.time ?? (next.map { $0.time.addingTimeInterval(-6 * 3600) } ?? now)

        let ramadan = hijri?.isRamadan == true
        var rows: [Row] = []
        func state(_ time: Date, _ prayer: Prayer?) -> RowState {
            if let prayer {
                if let next, next.day == shown.day, next.prayer == prayer { return .next }
                if current == prayer { return .now }
            }
            return time <= now ? .past : .later
        }
        if ramadan {
            let base = shown.separateImsak ?? shown.fajr
            if settings.suhoorMinutes > 0 {
                let time = base.addingTimeInterval(Double(-settings.suhoorMinutes * 60))
                rows.append(Row(kind: .suhoor, time: time, state: state(time, nil), isIftar: false, isJumuah: false))
            }
            if let imsak = shown.separateImsak {
                rows.append(Row(kind: .imsak, time: imsak, state: state(imsak, nil), isIftar: false, isJumuah: false))
            }
        }
        for prayer in Prayer.allCases {
            rows.append(Row(kind: .prayer(prayer), time: shown[prayer], state: state(shown[prayer], prayer),
                            isIftar: ramadan && prayer == .maghrib, isJumuah: prayer == .dhuhr && shown.day.isFriday))
        }
        self.rows = rows
        self.imsakEqualsFajr = ramadan && shown.separateImsak == nil

        let start = shown.fajr, length = shown.isha.timeIntervalSince(start)
        func fraction(_ date: Date) -> Double { length > 0 ? min(1, max(0, date.timeIntervalSince(start) / length)) : 0 }
        self.progress = fraction(now)
        self.dots = Prayer.allCases.map { fraction(shown[$0]) }

        var strip: Strip?
        if ramadan, let next, next.day == shown.day {
            if next.prayer == .fajr, let imsak = shown.separateImsak {
                strip = now < imsak ? .beforeImsak(imsak: imsak) : .stopEating(fajr: shown.fajr)
            } else if next.isIftar {
                strip = .iftar
            }
        }
        self.strip = strip
        self.passedIsha = shown.day > today ? timetable[today]?.isha : nil
    }
}
