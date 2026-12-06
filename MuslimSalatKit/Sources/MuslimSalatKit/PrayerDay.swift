import Foundation

/// One day's times as real instants, read in the place's own time zone.
public struct PrayerDay: Equatable, Sendable {
    public let day: LocalDay
    public let times: [Prayer: Date]
    /// The precautionary stop time before Fajr. Often equal to Fajr.
    public let imsak: Date?
    public let hijri: HijriDate?

    public init(day: LocalDay, times: [Prayer: Date], imsak: Date?, hijri: HijriDate?) {
        self.day = day
        self.times = times
        self.imsak = imsak
        self.hijri = hijri
    }

    public subscript(prayer: Prayer) -> Date { times[prayer]! }
    public var fajr: Date { self[.fajr] }
    public var isha: Date { self[.isha] }

    /// Imsak only when it is really before Fajr; where the two are equal there is nothing separate to say.
    public var separateImsak: Date? {
        guard let imsak, imsak < fajr else { return nil }
        return imsak
    }

    public init?(_ raw: RawDay, timeZone: TimeZone) {
        guard let day = LocalDay(raw.date_for),
              let fajr = ClockTime(raw.fajr), let sunrise = ClockTime(raw.shurooq), let dhuhr = ClockTime(raw.dhuhr),
              let asr = ClockTime(raw.asr), let maghrib = ClockTime(raw.maghrib), let isha = ClockTime(raw.isha) else { return nil }

        // A morning time written in the evening belongs to the night before (high latitudes).
        let noon = dhuhr.minutesFromMidnight
        func morning(_ t: ClockTime) -> LocalDay {
            t.minutesFromMidnight > noon && t.hour >= 12 ? day.adding(days: -1) : day
        }
        var times: [Prayer: Date] = [:]
        times[.fajr] = morning(fajr).date(at: fajr, in: timeZone)
        times[.sunrise] = day.date(at: sunrise, in: timeZone)
        times[.dhuhr] = day.date(at: dhuhr, in: timeZone)
        // The rest of the day runs forward; an earlier clock time means it has passed midnight.
        var previous = dhuhr.minutesFromMidnight
        var offset = 0
        for (prayer, time) in [(Prayer.asr, asr), (.maghrib, maghrib), (.isha, isha)] {
            if time.minutesFromMidnight < previous { offset = 1 }
            previous = time.minutesFromMidnight
            times[prayer] = day.adding(days: offset).date(at: time, in: timeZone)
        }
        guard times.count == Prayer.allCases.count else { return nil }

        let imsak = raw.imsak.flatMap { ClockTime($0) }.flatMap { morning($0).date(at: $0, in: timeZone) }
        self.init(day: day, times: times, imsak: imsak, hijri: raw.hijri_date.flatMap { HijriDate($0) })
    }
}

/// The saved days of one place.
public struct Timetable: Sendable {
    public let info: PlaceInfo
    private let byDay: [LocalDay: PrayerDay]

    public init(info: PlaceInfo, days: [RawDay]) {
        self.info = info
        var map: [LocalDay: PrayerDay] = [:]
        for raw in days {
            if let day = PrayerDay(raw, timeZone: info.timeZone) { map[day.day] = day }
        }
        byDay = map
    }

    public var timeZone: TimeZone { info.timeZone }
    public subscript(day: LocalDay) -> PrayerDay? { byDay[day] }
    public var isEmpty: Bool { byDay.isEmpty }
    public var lastDay: LocalDay? { byDay.keys.max() }

    /// The unbroken run of saved days from `first`.
    public func days(from first: LocalDay) -> [PrayerDay] {
        var result: [PrayerDay] = []
        var day = first
        while let found = byDay[day] {
            result.append(found)
            day = day.adding(days: 1)
        }
        return result
    }

    /// The Hijri date of `day` with the user's adjustment.
    public func hijri(for day: LocalDay, adjustment: Int) -> HijriDate? {
        Ramadan.hijri(for: day, adjustment: adjustment) { byDay[$0]?.hijri }
    }

    public func isRamadan(_ day: LocalDay, adjustment: Int) -> Bool {
        hijri(for: day, adjustment: adjustment)?.isRamadan ?? false
    }

    /// The first saved day of Ramadan on or after `day`.
    public func nextRamadanStart(after day: LocalDay, adjustment: Int) -> LocalDay? {
        byDay.keys.filter { $0 >= day }.sorted().first { isRamadan($0, adjustment: adjustment) }
    }
}
