import Foundation

/// One day exactly as the server sent it. Kept as text so the cache never depends on how we read it.
public struct RawDay: Codable, Equatable, Sendable {
    public var date_for: String
    public var fajr: String
    public var shurooq: String
    public var dhuhr: String
    public var asr: String
    public var maghrib: String
    public var isha: String
    public var hijri_date: String?
    public var imsak: String?
    public var iftar: String?

    public init(date_for: String, fajr: String, shurooq: String, dhuhr: String, asr: String, maghrib: String, isha: String,
                hijri_date: String? = nil, imsak: String? = nil, iftar: String? = nil) {
        self.date_for = date_for
        self.fajr = fajr
        self.shurooq = shurooq
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
        self.hijri_date = hijri_date
        self.imsak = imsak
        self.iftar = iftar
    }
}

/// What the server says about the place it answered for.
public struct PlaceInfo: Codable, Equatable, Sendable {
    public var city: String
    public var state: String
    public var country: String
    public var countryCode: String
    public var timeZoneID: String
    public var latitude: Double
    public var longitude: Double
    /// Degrees from true north.
    public var qibla: Double
    /// Whose timetable these are, to show to the user. Never sent back to the server.
    public var methodName: String

    public init(city: String, state: String, country: String, countryCode: String, timeZoneID: String,
                latitude: Double, longitude: Double, qibla: Double, methodName: String) {
        self.city = city
        self.state = state
        self.country = country
        self.countryCode = countryCode
        self.timeZoneID = timeZoneID
        self.latitude = latitude
        self.longitude = longitude
        self.qibla = qibla
        self.methodName = methodName
    }

    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    /// "state, country" without repeating the city or each other.
    public var region: String {
        var parts: [String] = []
        for part in [state, country] where !part.isEmpty {
            if part.caseInsensitiveCompare(city) == .orderedSame { continue }
            if parts.contains(where: { $0.caseInsensitiveCompare(part) == .orderedSame }) { continue }
            parts.append(part)
        }
        return parts.joined(separator: ", ")
    }

    public var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
}

public struct TimesResponse: Sendable {
    public let info: PlaceInfo
    public let days: [RawDay]
}

public enum APIError: Error, Equatable {
    case placeNotFound(String)
    case badResponse
    case http(Int)
}

extension TimesResponse {
    private struct Wire: Decodable {
        var status_valid: Flexible?
        var status_error: [String: String]?
        var items: [RawDay]?
        var city: String?
        var state: String?
        var country: String?
        var country_code: String?
        var timezone_name: String?
        var latitude: Flexible?
        var longitude: Flexible?
        var qibla_direction: Flexible?
        var prayer_method_name: String?
        var query: String?
    }

    /// A number or text, as v3-style APIs mix them.
    struct Flexible: Decodable {
        let text: String
        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let s = try? container.decode(String.self) { text = s }
            else if let i = try? container.decode(Int.self) { text = String(i) }
            else if let d = try? container.decode(Double.self) { text = String(d) }
            else if let b = try? container.decode(Bool.self) { text = b ? "1" : "0" }
            else { text = "" }
        }
        var double: Double? { Double(text) }
    }

    public static func decode(_ data: Data) throws -> TimesResponse {
        let wire: Wire
        do { wire = try JSONDecoder().decode(Wire.self, from: data) } catch { throw APIError.badResponse }
        if wire.status_valid?.text != "1" {
            if let message = wire.status_error?["invalid_query"] { throw APIError.placeNotFound(message) }
            throw APIError.badResponse
        }
        guard let items = wire.items, !items.isEmpty,
              let zone = wire.timezone_name, TimeZone(identifier: zone) != nil,
              let lat = wire.latitude?.double, let lng = wire.longitude?.double else { throw APIError.badResponse }
        let city = wire.city.flatMap { $0.isEmpty ? nil : $0 } ?? wire.query ?? ""
        let info = PlaceInfo(city: city, state: wire.state ?? "", country: wire.country ?? "", countryCode: wire.country_code ?? "",
                             timeZoneID: zone, latitude: lat, longitude: lng,
                             qibla: wire.qibla_direction?.double ?? Qibla.bearing(from: Coordinate(latitude: lat, longitude: lng)),
                             methodName: wire.prayer_method_name ?? "")
        return TimesResponse(info: info, days: items)
    }
}

/// One entry of /api/methods.json.
public struct CalculationMethod: Codable, Equatable, Identifiable, Sendable {
    public struct Setting: Codable, Equatable, Sendable {
        public var label: String
        public var value: String
    }
    public var id: String
    public var name: String
    public var verified: Bool?
    public var settings: [Setting]?

    /// "Fajr 18° · Isha 17°" in one line.
    public var summary: String {
        (settings ?? []).filter { $0.label == "Fajr" || $0.label == "Isha" }
            .map { "\($0.label) \($0.value.replacingOccurrences(of: " below the horizon", with: ""))" }
            .joined(separator: ", ")
    }
}
