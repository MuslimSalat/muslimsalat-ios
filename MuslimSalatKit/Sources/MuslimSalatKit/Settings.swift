import Foundation

/// A place the user chose from search. `query` is exactly what is sent to the server.
public struct Place: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var query: String
    public var name: String
    public var region: String
    public var latitude: Double
    public var longitude: Double

    public init(query: String, name: String, region: String, latitude: Double, longitude: Double) {
        self.query = query
        self.name = name
        self.region = region
        self.latitude = latitude
        self.longitude = longitude
    }

    public var id: String { query.lowercased() }
    public var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
}

/// The device's last known position, used while Location is Automatic.
public struct DeviceFix: Codable, Equatable, Sendable {
    public var coordinate: Coordinate
    /// The city name from the device's geocoder, to notice a move into another city.
    public var locality: String?

    public init(coordinate: Coordinate, locality: String? = nil) {
        self.coordinate = coordinate
        self.locality = locality
    }

    public static let moveDistance = 5_000.0

    /// True when `new` is far enough from `old` that the local mosque may differ.
    public static func hasMoved(from old: DeviceFix?, to new: DeviceFix) -> Bool {
        guard let old else { return true }
        if old.coordinate.distance(to: new.coordinate) > moveDistance { return true }
        if let a = old.locality, let b = new.locality, a != b { return true }
        return false
    }
}

public enum ThemeChoice: String, Codable, CaseIterable, Sendable, Identifiable {
    case system, light, dark
    public var id: String { rawValue }
}

/// Everything the user chose. Shared with widgets through the App Group; a watch app can read the same shape.
public struct AppSettings: Codable, Equatable, Sendable {
    public var onboarded = false
    public var automaticLocation = true
    public var chosenPlace: Place?
    public var deviceFix: DeviceFix?
    public var savedPlaces: [Place] = []
    public var recentPlaces: [Place] = []
    /// nil = "Automatic: my local mosque": no `method` is sent.
    public var methodID: String?
    public var methodName: String?
    /// The local mosque's name the server last answered with on Automatic, to say what a choice replaces.
    public var automaticMethodName: String?
    public var asr: AsrChoice = .automatic
    public var modes: [String: AlertMode] = [:]
    public var preReminders: [String: Int] = [:]
    /// Minutes before Imsak; 0 = off.
    public var suhoorMinutes = 30
    public var imsakAlert = true
    public var hijriAdjustment = 0
    /// nil follows the device's region.
    public var use24Hour: Bool?
    public var theme: ThemeChoice = .system
    public var adhanVolume = 0.8
    public var playOnSilent = false
    public var liveActivity = true
    public var updateWhileTravelling = false

    public init() {}

    public static let preReminderChoices = [0, 5, 10, 15, 20, 30]
    public static let suhoorChoices = [0, 15, 30, 45, 60]

    public func mode(_ prayer: Prayer) -> AlertMode {
        let stored = modes[prayer.rawValue] ?? (prayer == .sunrise ? .off : .adhan)
        if AlertMode.allowed(for: prayer).contains(stored) { return stored }
        return .silent
    }

    public mutating func setMode(_ mode: AlertMode, for prayer: Prayer) {
        guard AlertMode.allowed(for: prayer).contains(mode) else { return }
        modes[prayer.rawValue] = mode
    }

    /// "Set all": the five prayers; sunrise keeps its own choice.
    public mutating func setAll(_ mode: AlertMode) {
        for prayer in Prayer.five { setMode(mode, for: prayer) }
    }

    /// The mode all five share, if they do.
    public var commonMode: AlertMode? {
        let set = Set(Prayer.five.map { mode($0) })
        return set.count == 1 ? set.first : nil
    }

    public func preReminder(_ prayer: Prayer) -> Int { prayer.isPrayer ? preReminders[prayer.rawValue] ?? 0 : 0 }

    public mutating func setPreReminder(_ minutes: Int, for prayer: Prayer) {
        guard prayer.isPrayer else { return }
        preReminders[prayer.rawValue] = minutes
    }

    public var commonPreReminder: Int? {
        let set = Set(Prayer.five.map { preReminder($0) })
        return set.count == 1 ? set.first : nil
    }

    /// What to ask the server for. nil until a place is known.
    public var request: TimesRequest? {
        let place: String
        if automaticLocation {
            guard let fix = deviceFix else { return nil }
            place = fix.coordinate.query
        } else {
            guard let chosen = chosenPlace else { return nil }
            place = chosen.query
        }
        return TimesRequest(place: place, methodID: methodID, asr: asr)
    }

    public mutating func choose(_ place: Place) {
        automaticLocation = false
        chosenPlace = place
        remember(place)
    }

    public mutating func remember(_ place: Place) {
        savedPlaces.removeAll { $0.id == place.id }
        savedPlaces.insert(place, at: 0)
        recentPlaces.removeAll { $0.id == place.id }
        recentPlaces.insert(place, at: 0)
        recentPlaces = Array(recentPlaces.prefix(5))
    }

    /// Reads settings saved by any version: a missing or unreadable field keeps its default.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ value: inout T) {
            if let found = try? c.decodeIfPresent(T.self, forKey: key) { value = found }
        }
        read(.onboarded, &onboarded)
        read(.automaticLocation, &automaticLocation)
        chosenPlace = try? c.decodeIfPresent(Place.self, forKey: .chosenPlace)
        deviceFix = try? c.decodeIfPresent(DeviceFix.self, forKey: .deviceFix)
        read(.savedPlaces, &savedPlaces)
        read(.recentPlaces, &recentPlaces)
        methodID = try? c.decodeIfPresent(String.self, forKey: .methodID)
        methodName = try? c.decodeIfPresent(String.self, forKey: .methodName)
        automaticMethodName = try? c.decodeIfPresent(String.self, forKey: .automaticMethodName)
        read(.asr, &asr)
        read(.modes, &modes)
        read(.preReminders, &preReminders)
        read(.suhoorMinutes, &suhoorMinutes)
        read(.imsakAlert, &imsakAlert)
        read(.hijriAdjustment, &hijriAdjustment)
        use24Hour = try? c.decodeIfPresent(Bool.self, forKey: .use24Hour)
        read(.theme, &theme)
        read(.adhanVolume, &adhanVolume)
        read(.playOnSilent, &playOnSilent)
        read(.liveActivity, &liveActivity)
        read(.updateWhileTravelling, &updateWhileTravelling)
    }
}
