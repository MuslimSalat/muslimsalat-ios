#if os(iOS)
import ActivityKit
import Foundation

/// The countdown on the Lock Screen and in the Dynamic Island.
public struct PrayerActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var name: String
        public var time: String
        /// The previous prayer and this one: the countdown and its bar run between them.
        public var start: Date
        public var end: Date
        public var startLabel: String
        public var endLabel: String
        public var then: String

        public init(name: String, time: String, start: Date, end: Date, startLabel: String, endLabel: String, then: String) {
            self.name = name
            self.time = time
            self.start = start
            self.end = end
            self.startLabel = startLabel
            self.endLabel = endLabel
            self.then = then
        }
    }

    public var place: String
    public var qibla: Int

    public init(place: String, qibla: Int) {
        self.place = place
        self.qibla = qibla
    }
}
#endif
