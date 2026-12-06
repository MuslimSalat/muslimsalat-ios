import Foundation

/// When a widget's picture changes. Countdowns tick by themselves; these are the instants at which
/// the words or the arch have to be redrawn, all worked out from saved times.
public enum Moments {
    public static func upcoming(timetable: Timetable, settings: AppSettings, from now: Date,
                                hours: Double = 36, every step: TimeInterval = 20 * 60) -> [Date] {
        let end = now.addingTimeInterval(hours * 3600)
        let zone = timetable.timeZone
        let today = LocalDay(now, in: zone)
        var moments: [Date] = []
        // The arch moves along between prayers.
        var tick = now.addingTimeInterval(step)
        while tick <= end {
            moments.append(tick)
            tick = tick.addingTimeInterval(step)
        }
        for offset in -1...Int(hours / 24) + 2 {
            let date = today.adding(days: offset)
            if let midnight = date.date(at: ClockTime(hour: 0, minute: 0), in: zone) { moments.append(midnight) }
            guard let day = timetable[date] else { continue }
            moments += Prayer.allCases.map { day[$0] }
            if timetable.isRamadan(date, adjustment: settings.hijriAdjustment) {
                if let imsak = day.separateImsak { moments.append(imsak) }
                if settings.suhoorMinutes > 0 {
                    moments.append((day.separateImsak ?? day.fajr).addingTimeInterval(Double(-settings.suhoorMinutes * 60)))
                }
            }
        }
        return [now] + Set(moments.filter { $0 > now && $0 <= end }).sorted()
    }
}
