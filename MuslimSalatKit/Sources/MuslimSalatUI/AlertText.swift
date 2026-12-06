import Foundation
import MuslimSalatKit

/// What a notification says.
public struct AlertText: Equatable, Sendable {
    public var title: String
    public var body: String

    public init(_ alert: PlannedAlert, place: String, clock: Clock) {
        let time = clock.time(alert.eventTime)
        let fajr = clock.time(alert.fajr)
        switch alert.kind {
        case .prayer(let prayer):
            let name = Words.prayer(prayer, jumuah: alert.isJumuah)
            title = alert.isIftar ? String(localized: "Iftar: \(name) · \(time)") : "\(name) · \(time)"
            if prayer == .sunrise {
                body = String(localized: "The time for Fajr has ended.")
            } else if alert.playsAdhan {
                body = String(localized: "\(place). Tap to hear the full adhan.")
            } else {
                body = place
            }
        case .preReminder(let prayer, let minutes):
            let name = Words.prayer(prayer, jumuah: alert.isJumuah, iftar: alert.isIftar)
            title = String(localized: "\(name) in \(minutes) minutes")
            body = "\(time) · \(place)"
        case .suhoor(let minutes):
            title = String(localized: "Suhoor reminder")
            if let imsak = alert.imsak {
                body = String(localized: "Imsak in \(minutes) minutes (\(clock.time(imsak))). Fajr \(fajr).")
            } else {
                body = String(localized: "Fajr in \(minutes) minutes (\(fajr)). Suhoor ends at Fajr.")
            }
        case .imsak:
            title = String(localized: "Imsak: stop eating soon")
            body = String(localized: "Fajr ends suhoor at \(fajr).")
        case .topUp:
            title = String(localized: "Keep your adhan coming")
            body = String(localized: "Open MuslimSalat to schedule the next days.")
        }
    }
}
