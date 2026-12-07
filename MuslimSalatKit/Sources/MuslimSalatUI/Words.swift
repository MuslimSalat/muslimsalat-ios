import Foundation
import MuslimSalatKit

/// Names, dates and times as shown. Strings are looked up in the host app's catalog.
public enum Words {
    public static func prayer(_ prayer: Prayer, jumuah: Bool = false, iftar: Bool = false) -> String {
        if iftar { return String(localized: "Iftar") }
        if jumuah { return String(localized: "Jumu'ah") }
        return switch prayer {
        case .fajr: String(localized: "Fajr")
        case .sunrise: String(localized: "Sunrise")
        case .dhuhr: String(localized: "Dhuhr")
        case .asr: String(localized: "Asr")
        case .maghrib: String(localized: "Maghrib")
        case .isha: String(localized: "Isha")
        }
    }

    public static func row(_ row: DayModel.Row) -> String {
        switch row.kind {
        case .suhoor: String(localized: "Suhoor reminder")
        case .imsak: String(localized: "Imsak")
        case .prayer(let p): prayer(p, jumuah: row.isJumuah, iftar: row.isIftar)
        }
    }

    /// The small grey words beside a row's name.
    public static func rowNote(_ row: DayModel.Row, ramadan: Bool) -> String? {
        if row.isIftar { return prayer(.maghrib) }
        if row.kind == .imsak { return String(localized: "stop soon") }
        if row.kind == .prayer(.fajr) && ramadan { return String(localized: "suhoor ends") }
        if row.isJumuah { return String(localized: "Friday") }
        return nil
    }

    public static func mode(_ mode: AlertMode) -> String {
        switch mode {
        case .adhan: String(localized: "Adhan")
        case .chime: String(localized: "Chime")
        case .vibrate: String(localized: "Vibrate only")
        case .silent: String(localized: "Silent notification")
        case .off: String(localized: "Off")
        }
    }

    public static func asr(_ choice: AsrChoice) -> String {
        switch choice {
        case .automatic: String(localized: "Automatic")
        case .standard: String(localized: "Standard")
        case .hanafi: String(localized: "Hanafi")
        }
    }

    public static func symbol(_ mode: AlertMode) -> String {
        switch mode {
        case .adhan: "speaker.wave.3"
        case .chime: "bell"
        case .vibrate: "iphone.radiowaves.left.and.right"
        case .silent: "text.bubble"
        case .off: "bell.slash"
        }
    }

    public static func hijriMonth(_ month: Int) -> String {
        switch month {
        case 1: String(localized: "Muharram")
        case 2: String(localized: "Safar")
        case 3: String(localized: "Rabi al-Awwal")
        case 4: String(localized: "Rabi al-Thani")
        case 5: String(localized: "Jumada al-Ula")
        case 6: String(localized: "Jumada al-Akhirah")
        case 7: String(localized: "Rajab")
        case 8: String(localized: "Shaban")
        case 9: String(localized: "Ramadan")
        case 10: String(localized: "Shawwal")
        case 11: String(localized: "Dhul Qadah")
        default: String(localized: "Dhul Hijjah")
        }
    }

    public static func hijri(_ date: HijriDate) -> String {
        "\(date.day) \(hijriMonth(date.month)) \(date.year)"
    }
}

/// Times and dates in the place's own zone.
public struct Clock: Sendable {
    public let timeZone: TimeZone
    public let use24Hour: Bool
    public var locale: Locale

    public init(timeZone: TimeZone, use24Hour: Bool?, locale: Locale = .autoupdatingCurrent) {
        self.timeZone = timeZone
        self.use24Hour = use24Hour ?? Self.deviceUses24Hour(locale)
        self.locale = locale
    }

    public static func deviceUses24Hour(_ locale: Locale = .autoupdatingCurrent) -> Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? "a").contains("a")
    }

    /// "1:37 pm" or "13:37".
    public func time(_ date: Date, suffix: Bool = true) -> String {
        let c = LocalDay.calendar(timeZone).dateComponents([.hour, .minute], from: date)
        let hour = c.hour!, minute = c.minute!
        if use24Hour { return String(format: "%02d:%02d", hour, minute) }
        let clock = String(format: "%d:%02d", hour % 12 == 0 ? 12 : hour % 12, minute)
        if !suffix { return clock }
        return hour < 12 ? String(localized: "\(clock) am") : String(localized: "\(clock) pm")
    }

    private func formatted(_ day: LocalDay, _ template: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: day.noonUTC)
    }

    /// "Sun 6 December"
    public func date(_ day: LocalDay) -> String { formatted(day, "EEEdMMMM") }
    public func weekday(_ day: LocalDay) -> String { formatted(day, "EEEE") }
    public func shortDay(_ day: LocalDay) -> String { formatted(day, "EEEd") }
    public func dayMonth(_ day: LocalDay) -> String { formatted(day, "dMMMM") }
    /// "Mon 7 Dec"
    public func shortDate(_ day: LocalDay) -> String { formatted(day, "EEEdMMM") }
    /// "December 2026"
    public func monthYear(_ day: LocalDay) -> String { formatted(day, "MMMMy") }

    /// "0:57:12"
    public static func countdown(from now: Date, to end: Date) -> String {
        let total = max(0, Int(end.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
    }

    /// "3 hours ahead of this iPhone", or nil when the clocks agree.
    public func offset(from device: TimeZone, at now: Date) -> (hours: Double, ahead: Bool)? {
        let seconds = timeZone.secondsFromGMT(for: now) - device.secondsFromGMT(for: now)
        return seconds == 0 ? nil : (abs(Double(seconds)) / 3600, seconds > 0)
    }
}
