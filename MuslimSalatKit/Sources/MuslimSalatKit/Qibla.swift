import Foundation

public struct Coordinate: Codable, Equatable, Sendable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    /// "51.5074,-0.1278": how a device position is sent to the server.
    public var query: String {
        String(format: "%.4f,%.4f", locale: Locale(identifier: "en_US_POSIX"), latitude, longitude)
    }

    /// Great-circle distance in metres.
    public func distance(to other: Coordinate) -> Double {
        let r = 6_371_008.8
        let p1 = latitude * .pi / 180, p2 = other.latitude * .pi / 180
        let dp = p2 - p1, dl = (other.longitude - longitude) * .pi / 180
        let a = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }
}

public enum Qibla {
    public static let kaaba = Coordinate(latitude: 21.4225, longitude: 39.8262)
    /// Within this many degrees the wearer is facing the Qibla.
    public static let tolerance = 3.0

    /// Initial great-circle bearing to the Kaaba, degrees from true north.
    public static func bearing(from here: Coordinate) -> Double {
        let p1 = here.latitude * .pi / 180, p2 = kaaba.latitude * .pi / 180
        let dl = (kaaba.longitude - here.longitude) * .pi / 180
        let y = sin(dl) * cos(p2)
        let x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl)
        return normalised(atan2(y, x) * 180 / .pi)
    }

    public static func distanceKilometres(from here: Coordinate) -> Double {
        here.distance(to: kaaba) / 1000
    }

    public static func normalised(_ degrees: Double) -> Double {
        let d = degrees.truncatingRemainder(dividingBy: 360)
        return d < 0 ? d + 360 : d
    }

    /// How far to turn from `heading` to face `qibla`: positive is right, in -180...180.
    public static func turn(heading: Double, qibla: Double) -> Double {
        let d = normalised(qibla - heading)
        return d > 180 ? d - 360 : d
    }
}
