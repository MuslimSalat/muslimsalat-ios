import ActivityKit
import Foundation
import MuslimSalatKit
import MuslimSalatUI

/// Keeps one Live Activity counting down to the next prayer.
/// iOS lets one start only while the app is open, and ends it after some hours.
@MainActor
enum LiveActivityController {
    /// A countdown further off than this is not started.
    static let horizon: TimeInterval = 8 * 3600

    static func state(_ model: DayModel, clock: Clock) -> PrayerActivityAttributes.ContentState? {
        guard let next = model.next else { return nil }
        let name = Words.prayer(next.prayer, jumuah: next.isJumuah, iftar: next.isIftar)
        let time = clock.time(next.time)
        let before = model.current.map { Words.prayer($0) }
        let startLabel = before.map { "\($0) \(clock.time(model.intervalStart, suffix: false))" } ?? clock.time(model.intervalStart, suffix: false)
        let then = model.following.map {
            String(localized: "Then \(Words.prayer($0.prayer, jumuah: $0.isJumuah, iftar: $0.isIftar)) \(clock.time($0.time))")
        } ?? ""
        return .init(name: name, time: time, start: model.intervalStart, end: next.time,
                     startLabel: startLabel, endLabel: "\(name) \(clock.time(next.time, suffix: false))", then: then)
    }

    static func sync(enabled: Bool, model: DayModel?, place: String, qibla: Double, clock: Clock) async {
        let running = Activity<PrayerActivityAttributes>.activities
        guard enabled, ActivityAuthorizationInfo().areActivitiesEnabled,
              let model, let state = state(model, clock: clock), state.end.timeIntervalSince(model.now) <= horizon else {
            for activity in running { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let content = ActivityContent(state: state, staleDate: state.end.addingTimeInterval(60))
        let attributes = PrayerActivityAttributes(place: place, qibla: Int(qibla.rounded()))
        if let activity = running.first(where: { $0.attributes.place == place && $0.activityState == .active }) {
            if activity.content.state != state { await activity.update(content) }
            for other in running where other.id != activity.id { await other.end(nil, dismissalPolicy: .immediate) }
        } else {
            for activity in running { await activity.end(nil, dismissalPolicy: .immediate) }
            _ = try? Activity.request(attributes: attributes, content: content)
        }
    }
}
