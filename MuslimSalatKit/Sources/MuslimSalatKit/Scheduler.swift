import Foundation

/// One notification to hand to the system.
public struct PlannedAlert: Equatable, Sendable, Identifiable {
    public enum Kind: Equatable, Sendable {
        case prayer(Prayer)
        case preReminder(Prayer, minutes: Int)
        case suhoor(minutes: Int)
        case imsak
        /// The last slot: ask the user to open the app so more days can be scheduled.
        case topUp
    }

    public var id: String
    public var fireDate: Date
    public var kind: Kind
    public var mode: AlertMode
    /// The date at the place that this alert belongs to.
    public var day: LocalDay
    /// The time being announced (the prayer, or Imsak for a Suhoor reminder).
    public var eventTime: Date
    public var imsak: Date?
    public var fajr: Date
    public var isIftar = false
    public var isJumuah = false

    public init(id: String, fireDate: Date, kind: Kind, mode: AlertMode, day: LocalDay, eventTime: Date, imsak: Date?, fajr: Date,
                isIftar: Bool = false, isJumuah: Bool = false) {
        self.id = id
        self.fireDate = fireDate
        self.kind = kind
        self.mode = mode
        self.day = day
        self.eventTime = eventTime
        self.imsak = imsak
        self.fajr = fajr
        self.isIftar = isIftar
        self.isJumuah = isJumuah
    }

    /// Only the five prayers can ever play the adhan.
    public var playsAdhan: Bool {
        if case .prayer(let p) = kind { return p.isPrayer && mode == .adhan }
        return false
    }

    public var prayer: Prayer? {
        switch kind {
        case .prayer(let p), .preReminder(let p, _): p
        default: nil
        }
    }
}

public struct SchedulePlan: Equatable, Sendable {
    public var alerts: [PlannedAlert]
    /// The last real alert scheduled; nil when nothing is.
    public var through: Date?
    /// How many of the place's days still have alerts scheduled, counting today.
    public var days: Int
    /// The saved times ran out before iOS's limit did.
    public var dataRanOut: Bool
}

public enum Scheduler {
    /// iOS keeps at most 64 pending local notifications.
    public static let limit = 64

    public static func identifier(_ day: LocalDay, _ name: String) -> String { "ms.\(day).\(name)" }
    public static let topUpIdentifier = "ms.topup"

    public static func plan(timetable: Timetable, settings: AppSettings, now: Date, limit: Int = Scheduler.limit) -> SchedulePlan {
        let today = LocalDay(now, in: timetable.timeZone)
        // Start at yesterday: its Isha may still be ahead.
        var days = timetable.days(from: today.adding(days: -1))
        if days.isEmpty { days = timetable.days(from: today) }
        var all: [PlannedAlert] = []
        for day in days {
            all += alerts(for: day, ramadan: timetable.isRamadan(day.day, adjustment: settings.hijriAdjustment), settings: settings)
            // Far more than the limit is never needed.
            if all.count > limit * 3 { break }
        }
        all = deduplicated(all.filter { $0.fireDate > now })
        guard !all.isEmpty else { return SchedulePlan(alerts: [], through: nil, days: 0, dataRanOut: true) }

        let room = limit - 1
        var chosen = Array(all.prefix(room))
        let ranOut = all.count <= room
        let last = chosen.last!
        // The reminder takes the first slot we could not fill: the next alert, or the morning after the data ends.
        let fire = ranOut ? last.fireDate.addingTimeInterval(12 * 3600) : max(all[room].fireDate, last.fireDate.addingTimeInterval(60))
        chosen.append(PlannedAlert(id: topUpIdentifier, fireDate: fire, kind: .topUp, mode: .chime, day: last.day,
                                   eventTime: fire, imsak: nil, fajr: last.fajr))
        let scheduledDays = Set(chosen.dropLast().map(\.day)).filter { $0 >= today }.count
        return SchedulePlan(alerts: chosen, through: last.fireDate, days: scheduledDays, dataRanOut: ranOut)
    }

    static func alerts(for day: PrayerDay, ramadan: Bool, settings: AppSettings) -> [PlannedAlert] {
        var result: [PlannedAlert] = []
        func add(_ name: String, _ fire: Date, _ kind: PlannedAlert.Kind, _ mode: AlertMode, event: Date, iftar: Bool = false, jumuah: Bool = false) {
            result.append(PlannedAlert(id: identifier(day.day, name), fireDate: fire, kind: kind, mode: mode, day: day.day,
                                       eventTime: event, imsak: day.separateImsak, fajr: day.fajr, isIftar: iftar, isJumuah: jumuah))
        }
        if ramadan {
            let base = day.separateImsak ?? day.fajr
            if settings.suhoorMinutes > 0 {
                add("suhoor", base.addingTimeInterval(Double(-settings.suhoorMinutes * 60)), .suhoor(minutes: settings.suhoorMinutes), .chime, event: base)
            }
            if settings.imsakAlert, let imsak = day.separateImsak {
                add("imsak", imsak, .imsak, .chime, event: imsak)
            }
        }
        for prayer in Prayer.allCases {
            let mode = settings.mode(prayer)
            guard mode != .off else { continue }
            // Iftar is Maghrib: the one Maghrib alert is relabelled, never doubled.
            let iftar = ramadan && prayer == .maghrib
            let jumuah = prayer == .dhuhr && day.day.isFriday
            add(prayer.rawValue, day[prayer], .prayer(prayer), mode, event: day[prayer], iftar: iftar, jumuah: jumuah)
            let minutes = settings.preReminder(prayer)
            if minutes > 0 {
                add(prayer.rawValue + ".pre", day[prayer].addingTimeInterval(Double(-minutes * 60)),
                    .preReminder(prayer, minutes: minutes), .chime, event: day[prayer], iftar: iftar, jumuah: jumuah)
            }
        }
        return result
    }

    /// Sorted; where two prayer alerts land on the same minute (Isha meeting the next Fajr), one is kept: Fajr.
    static func deduplicated(_ alerts: [PlannedAlert]) -> [PlannedAlert] {
        func rank(_ a: PlannedAlert) -> Int {
            if case .prayer(let p) = a.kind { return p == .fajr ? 0 : 1 }
            return 2
        }
        let sorted = alerts.sorted { ($0.fireDate, rank($0), $0.id) < ($1.fireDate, rank($1), $1.id) }
        var result: [PlannedAlert] = []
        var prayerMinutes = Set<Int>()
        var ids = Set<String>()
        for alert in sorted {
            guard ids.insert(alert.id).inserted else { continue }
            if case .prayer = alert.kind {
                guard prayerMinutes.insert(Int(alert.fireDate.timeIntervalSince1970 / 60)).inserted else { continue }
            }
            result.append(alert)
        }
        return result
    }
}
