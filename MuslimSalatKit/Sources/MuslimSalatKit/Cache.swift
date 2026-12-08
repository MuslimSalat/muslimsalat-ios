import Foundation

/// The saved times of one request. Alerts are scheduled only from this, never from the network.
public struct TimesCache: Codable, Equatable, Sendable {
    public var request: TimesRequest
    public var info: PlaceInfo
    /// Keyed "2026-12-06".
    public var days: [String: RawDay]
    /// Months fetched whole, keyed "2026-12".
    public var months: Set<String>
    public var hasRamadan: Bool
    public var fetchedAt: Date
    /// `data_version` from /api/apps.json when these were fetched.
    public var dataVersion: String?
    public var deviceTimeZone: String

    public init(request: TimesRequest, info: PlaceInfo, days: [RawDay], months: Set<String>, hasRamadan: Bool,
                fetchedAt: Date, dataVersion: String?, deviceTimeZone: String) {
        self.request = request
        self.info = info
        self.days = Self.keyed(days)
        self.months = months
        self.hasRamadan = hasRamadan
        self.fetchedAt = fetchedAt
        self.dataVersion = dataVersion
        self.deviceTimeZone = deviceTimeZone
    }

    static func keyed(_ days: [RawDay]) -> [String: RawDay] {
        var map: [String: RawDay] = [:]
        for day in days {
            if let key = LocalDay(day.date_for)?.description { map[key] = day }
        }
        return map
    }

    public var timetable: Timetable { Timetable(info: info, days: Array(days.values)) }

    public static func monthKey(_ day: LocalDay) -> String { String(day.description.prefix(7)) }
}

/// What a refresh has to fetch, worked out without touching the network.
public struct RefreshPlan: Equatable, Sendable {
    public enum Reason: Equatable, Sendable {
        case nothingSaved, placeOrMethodChanged, dataVersionChanged, timeZoneChanged, newMonth, nextMonthDue, ramadanNear, stale, asked
    }
    public var reason: Reason
    public var months: [LocalDay]
    public var ramadan: Bool

    /// Next month is fetched once fewer than this many days of this month remain.
    public static let monthEndDays = 14
    public static let staleAfter: TimeInterval = 7 * 24 * 3600

    public static func months(for today: LocalDay) -> [LocalDay] {
        var months = [today.firstOfMonth]
        if today.daysLeftInMonth < monthEndDays { months.append(today.firstOfNextMonth) }
        return months
    }

    /// Ramadan is near from the start of Shaban, and fetched whole through Ramadan.
    public static func ramadanNear(_ hijri: HijriDate?) -> Bool {
        guard let hijri else { return false }
        return hijri.month == 8 || hijri.month == 9
    }

    public static func make(cache: TimesCache?, request: TimesRequest, now: Date, deviceTimeZone: String,
                            dataVersion: String?, force: Bool = false) -> RefreshPlan? {
        guard let cache else {
            let today = LocalDay(now, in: .current)
            return RefreshPlan(reason: .nothingSaved, months: months(for: today), ramadan: false)
        }
        let table = cache.timetable
        let today = LocalDay(now, in: table.timeZone)
        let wanted = months(for: today)
        let near = ramadanNear(table[today]?.hijri)
        func plan(_ reason: Reason) -> RefreshPlan { RefreshPlan(reason: reason, months: wanted, ramadan: near) }

        if cache.request != request { return plan(.placeOrMethodChanged) }
        if let dataVersion, cache.dataVersion != dataVersion { return plan(.dataVersionChanged) }
        if cache.deviceTimeZone != deviceTimeZone { return plan(.timeZoneChanged) }
        if !cache.months.contains(TimesCache.monthKey(today)) || table[today] == nil { return plan(.newMonth) }
        if wanted.contains(where: { !cache.months.contains(TimesCache.monthKey($0)) }) { return plan(.nextMonthDue) }
        if near && !cache.hasRamadan { return plan(.ramadanNear) }
        if now.timeIntervalSince(cache.fetchedAt) > staleAfter { return plan(.stale) }
        return force ? plan(.asked) : nil
    }
}

public enum Refresher {
    /// Fetches what the plan says and returns a new cache. Throws, leaving the old cache as it was, if any part fails.
    public static func run(_ plan: RefreshPlan, request: TimesRequest, old: TimesCache?, client: APIClient, now: Date,
                           deviceTimeZone: String, dataVersion: String?) async throws -> TimesCache {
        var days: [RawDay] = []
        var info: PlaceInfo?
        var fetched = Set<String>()
        var months = plan.months
        var index = 0
        while index < months.count {
            let month = months[index]
            let response = try await client.times(request, span: .month(month))
            info = response.info
            days += response.days
            fetched.insert(TimesCache.monthKey(month))
            if index == 0 {
                // The first guess used the device's date; at the place it may already be another month.
                let today = LocalDay(now, in: response.info.timeZone)
                for extra in RefreshPlan.months(for: today) where !months.contains(extra) { months.append(extra) }
            }
            index += 1
        }
        guard var found = info else { throw APIError.badResponse }
        let today = LocalDay(now, in: found.timeZone)
        let todaysHijri = days.first { LocalDay($0.date_for) == today }?.hijri_date.flatMap { HijriDate($0) }
        var hasRamadan = false
        if plan.ramadan || RefreshPlan.ramadanNear(todaysHijri) {
            let response = try await client.times(request, span: .ramadan)
            days += response.days
            found = response.info
            hasRamadan = true
        }
        var cache = TimesCache(request: request, info: found, days: days, months: fetched, hasRamadan: hasRamadan,
                               fetchedAt: now, dataVersion: dataVersion, deviceTimeZone: deviceTimeZone)
        // Keep the days just behind us (yesterday's Isha, the Hijri adjustment) if they were computed the same way.
        if let old, old.request == request, old.dataVersion == dataVersion {
            for offset in -3...(-1) {
                let key = today.adding(days: offset).description
                if cache.days[key] == nil { cache.days[key] = old.days[key] }
            }
        }
        // At the start of a month the previous days are not in this month's list: ask for them.
        if today.day <= 2 && cache.days[today.adding(days: -2).description] == nil {
            if let response = try? await client.times(request, span: .month(today.adding(days: -3))) {
                for (key, value) in TimesCache.keyed(response.days) where cache.days[key] == nil { cache.days[key] = value }
            }
        }
        return cache
    }
}

/// JSON files in a folder (the App Group container, so widgets can read them).
public struct FileStore: Sendable {
    public let folder: URL

    public init(folder: URL) { self.folder = folder }

    public func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    public func save<T: Encodable>(_ value: T, _ name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: folder.appendingPathComponent(name), options: [.atomic])
        // Widgets and background refresh read these while the phone is locked.
        #if os(iOS) || os(watchOS)
        try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                               ofItemAtPath: folder.appendingPathComponent(name).path)
        #endif
    }

    public func remove(_ name: String) {
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }
}

/// The one place settings and times are kept.
public struct SharedStore: Sendable {
    public static let appGroup = "group.com.muslimsalat.app"
    public let files: FileStore

    public init(files: FileStore) { self.files = files }

    /// The App Group container; the app's own folder if the group is unavailable.
    public static func standard() -> SharedStore {
        let own = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MuslimSalat", isDirectory: true)
        guard let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else {
            return SharedStore(files: FileStore(folder: own))
        }
        let shared = group.appendingPathComponent("MuslimSalat", isDirectory: true)
        adopt(own, into: shared)
        return SharedStore(files: FileStore(folder: shared))
    }

    /// TestFlight builds 1 to 4 were signed without the App Group and saved in the
    /// app's own folder. Copy that over once, so the place and settings stay.
    static func adopt(_ old: URL, into folder: URL) {
        guard !FileManager.default.fileExists(atPath: folder.path) else { return }
        try? FileManager.default.copyItem(at: old, to: folder)
    }

    public var settings: AppSettings {
        files.load(AppSettings.self, "settings.json") ?? AppSettings()
    }
    public func save(_ settings: AppSettings) { files.save(settings, "settings.json") }

    public var cache: TimesCache? { files.load(TimesCache.self, "times.json") }
    public func save(_ cache: TimesCache) { files.save(cache, "times.json") }
    public func removeCache() { files.remove("times.json") }

    public var methods: [CalculationMethod]? { files.load([CalculationMethod].self, "methods.json") }
    public func save(methods: [CalculationMethod]) { files.save(methods, "methods.json") }
    public func removeMethods() { files.remove("methods.json") }

    public var updates: UpdateMemory { files.load(UpdateMemory.self, "updates.json") ?? UpdateMemory() }
    public func save(_ memory: UpdateMemory) { files.save(memory, "updates.json") }
}
