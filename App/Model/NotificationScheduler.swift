import Foundation
import UserNotifications
import MuslimSalatKit
import MuslimSalatUI

/// Hands the planned alerts to iOS. Everything is local: nothing needs the network at prayer time.
struct NotificationScheduler {
    static let adhanCategory = "ms.adhan"
    static let playAction = "ms.play"
    static let stopAction = "ms.stop"
    static let testIdentifier = "ms.test"

    /// iOS plays at most 30 seconds of a notification sound, so these are short cuts.
    static let clip = "adhan-notify.caf"
    static let fajrClip = "adhan-fajr-notify.caf"

    var center: UNUserNotificationCenter { .current() }

    func registerCategories() {
        // Any tap or swipe on the notification ends its sound; "Stop" says so.
        let stop = UNNotificationAction(identifier: Self.stopAction, title: String(localized: "Stop"), options: [], icon: .init(systemImageName: "stop.fill"))
        let play = UNNotificationAction(identifier: Self.playAction, title: String(localized: "Play full adhan"), options: [.foreground], icon: .init(systemImageName: "play.fill"))
        let adhan = UNNotificationCategory(identifier: Self.adhanCategory, actions: [play, stop], intentIdentifiers: [], options: [.customDismissAction])
        center.setNotificationCategories([adhan])
    }

    func status() async -> UNAuthorizationStatus { await center.notificationSettings().authorizationStatus }

    @discardableResult
    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func sound(for alert: PlannedAlert) -> UNNotificationSound? {
        switch alert.mode {
        case .adhan where alert.playsAdhan:
            var name = clip
            if alert.prayer == .fajr, Bundle.main.url(forResource: fajrClip, withExtension: nil) != nil { name = fajrClip }
            return UNNotificationSound(named: UNNotificationSoundName(name))
        case .adhan, .chime: return UNNotificationSound(named: UNNotificationSoundName("chime.caf"))
        // A silent file: the phone vibrates and nothing is heard.
        case .vibrate: return UNNotificationSound(named: UNNotificationSoundName("silent.caf"))
        case .silent, .off: return nil
        }
    }

    static func content(for alert: PlannedAlert, place: String, clock: Clock) -> UNMutableNotificationContent {
        let text = AlertText(alert, place: place, clock: clock)
        let content = UNMutableNotificationContent()
        content.title = text.title
        content.body = text.body
        content.sound = sound(for: alert)
        content.threadIdentifier = "ms.prayer"
        // Time Sensitive lets the user allow prayers through a Focus. Gentle notices stay ordinary.
        switch alert.kind {
        case .prayer where alert.mode != .silent, .suhoor, .imsak: content.interruptionLevel = .timeSensitive
        default: content.interruptionLevel = .active
        }
        if alert.playsAdhan { content.categoryIdentifier = adhanCategory }
        content.userInfo = [
            "adhan": alert.playsAdhan,
            "prayer": alert.prayer?.rawValue ?? "",
            "time": alert.eventTime.timeIntervalSince1970,
            "iftar": alert.isIftar,
            "jumuah": alert.isJumuah,
        ]
        return content
    }

    /// Replaces everything pending with the plan.
    func apply(_ plan: SchedulePlan, place: String, clock: Clock) async {
        let wanted = Set(plan.alerts.map(\.id))
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        let stale = pending.filter { $0.hasPrefix("ms.") && $0 != Self.testIdentifier && !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        for alert in plan.alerts {
            var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: alert.fireDate)
            parts.calendar = calendar
            parts.timeZone = calendar.timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: alert.id, content: Self.content(for: alert, place: place, clock: clock), trigger: trigger))
        }
    }

    func removeAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// A sample of the chosen alert, a few seconds from now.
    func sendTest(_ prayer: Prayer, mode: AlertMode, place: String, clock: Clock, now: Date) async {
        let when = now.addingTimeInterval(5)
        let alert = PlannedAlert(id: Self.testIdentifier, fireDate: when, kind: .prayer(prayer), mode: mode,
                                 day: LocalDay(when, in: clock.timeZone), eventTime: when, imsak: nil, fajr: when)
        let content = Self.content(for: alert, place: place, clock: clock)
        try? await center.add(UNNotificationRequest(identifier: Self.testIdentifier, content: content,
                                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }
}
