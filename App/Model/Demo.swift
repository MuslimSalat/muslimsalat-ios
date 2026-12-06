#if DEBUG
import Foundation
import UserNotifications
import MuslimSalatKit

/// Sample data for UI tests: no network, no notifications, a clock that can be set.
///
/// MS_DEMO=today|fresh|ramadan|offline|shared  MS_NOW=2026-12-06T12:40:00Z  MS_NOTIF=denied  MS_UPDATE=1.1.0  MS_MINIMUM=1.1.0
enum Demo {
    struct Sample {
        var query: String
        var city: String
        var country: String
        var zone: String
        var lat: Double
        var lng: Double
        var qibla: Double
        var method: String
        var times: [String]
        var imsakGap: Int
    }

    static let london = Sample(query: "london", city: "London", country: "UK", zone: "Europe/London", lat: 51.508129, lng: -0.128005,
                               qibla: 118.99, method: "Regent's Park Mosque (London Central Mosque)",
                               times: ["6:05 am", "7:47 am", "11:57 am", "1:37 pm", "3:55 pm", "5:33 pm"], imsakGap: 0)
    static let kualaLumpur = Sample(query: "kuala lumpur", city: "Kuala Lumpur", country: "Malaysia", zone: "Asia/Kuala_Lumpur",
                                    lat: 3.1390, lng: 101.6869, qibla: 292.5, method: "JAKIM Malaysia (18° with 2 min ihtiyat)",
                                    times: ["6:18 am", "7:26 am", "1:29 pm", "4:49 pm", "7:30 pm", "8:41 pm"], imsakGap: 10)

    static func environment(scene: String, values: [String: String]) -> AppEnvironment {
        let ramadan = scene == "ramadan"
        let sample = ramadan ? kualaLumpur : london
        let defaultNow = ramadan ? "2027-02-10T06:00:00+08:00" : "2026-12-06T12:40:00Z"
        let now = ISO8601DateFormatter().date(from: values["MS_NOW"] ?? defaultNow) ?? Date()

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ms-demo", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        UserDefaults.standard.removeObject(forKey: "ms.lastAdhan")
        // MS_DEMO=shared writes London into the App Group, so widgets can be added and looked at.
        let shared = scene == "shared"
        let store = shared ? SharedStore.standard() : SharedStore(files: FileStore(folder: folder))

        var settings = AppSettings()
        if scene != "fresh" {
            settings.onboarded = true
            settings.choose(Place(query: sample.query, name: sample.city, region: sample.country, latitude: sample.lat, longitude: sample.lng))
        }
        store.save(settings)
        if shared, let request = settings.request {
            let days = Self.days(sample, around: now)
            store.save(TimesCache(request: request, info: Self.info(sample), days: days, months: [], hasRamadan: false,
                                  fetchedAt: now, dataVersion: nil, deviceTimeZone: TimeZone.current.identifier))
        }
        if scene == "offline", let request = settings.request {
            // Times saved some days ago; the network is gone.
            let days = Self.days(sample, around: now)
            let info = Self.info(sample)
            store.save(TimesCache(request: request, info: info, days: days, months: [], hasRamadan: false,
                                  fetchedAt: now.addingTimeInterval(-5 * 86400), dataVersion: nil, deviceTimeZone: TimeZone.current.identifier))
        }

        let fetcher = DemoFetcher(now: now, offline: scene == "offline" || scene == "firstOffline",
                                  latest: values["MS_UPDATE"], minimum: values["MS_MINIMUM"])
        var environment = AppEnvironment(store: store, client: APIClient(base: Config.apiBase, key: Config.apiKey, fetcher: fetcher))
        environment.isDemo = true
        environment.clockOffset = now.timeIntervalSinceNow
        environment.demoPermission = values["MS_NOTIF"] == "denied" ? .denied : .authorized
        environment.installedVersion = "1.0.0"
        return environment
    }

    static func info(_ s: Sample) -> PlaceInfo {
        PlaceInfo(city: s.city, state: "", country: s.country, countryCode: "", timeZoneID: s.zone,
                  latitude: s.lat, longitude: s.lng, qibla: s.qibla, methodName: s.method)
    }

    /// Seventy days around `now`; 1 Ramadan 1448 on 8 February 2027.
    static func days(_ s: Sample, around now: Date) -> [RawDay] {
        let zone = TimeZone(identifier: s.zone)!
        let today = LocalDay(now, in: zone)
        let ramadanStart = LocalDay(year: 2027, month: 2, day: 8)
        return (-35...45).map { offset in
            let day = today.adding(days: offset)
            // 29 or 30 day months, close enough for samples.
            var hijri = HijriDate(year: 1448, month: 9, day: 1)
            var distance = Int((day.noonUTC.timeIntervalSince(ramadanStart.noonUTC) / 86400).rounded())
            var month = 9, year = 1448
            // Jumada al-Akhirah and Rajab of 30 days, Shaban of 29, as the server has them.
            func length(_ month: Int) -> Int { month == 8 ? 29 : month == 6 || month % 2 == 1 || month == 7 ? 30 : 29 }
            while distance < 0 {
                month -= 1
                if month == 0 { month = 12; year -= 1 }
                distance += length(month)
            }
            while distance >= length(month) {
                distance -= length(month)
                month += 1
                if month == 13 { month = 1; year += 1 }
            }
            hijri = HijriDate(year: year, month: month, day: distance + 1)
            let fajr = ClockTime(s.times[0])!
            let imsakMinutes = fajr.minutesFromMidnight - s.imsakGap
            let imsak = String(format: "%d:%02d am", imsakMinutes / 60, imsakMinutes % 60)
            return RawDay(date_for: "\(day.year)-\(day.month)-\(day.day)", fajr: s.times[0], shurooq: s.times[1], dhuhr: s.times[2],
                          asr: s.times[3], maghrib: s.times[4], isha: s.times[5],
                          hijri_date: String(format: "%04d-%02d-%02d", hijri.year, hijri.month, hijri.day), imsak: imsak, iftar: s.times[4])
        }
    }
}

struct DemoFetcher: Fetching {
    let now: Date
    let offline: Bool
    let latest: String?
    let minimum: String?

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        if offline { throw URLError(.notConnectedToInternet) }
        try? await Task.sleep(for: .milliseconds(300))
        let url = request.url!
        func reply(_ object: Any) -> (Data, HTTPURLResponse) {
            (try! JSONSerialization.data(withJSONObject: object), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: [:])!)
        }
        if url.path.hasSuffix("apps.json") {
            return reply(["data_revision": 1, "data_version": "demo", "platforms": ["ios": ["latest": latest ?? "1.0.0", "minimum": minimum ?? "1.0.0", "store_url": "", "message": ""]]])
        }
        if url.path.hasSuffix("methods.json") {
            return reply([
                ["id": "mwl", "name": "Muslim World League", "verified": false, "settings": [["label": "Fajr", "value": "18° below the horizon"], ["label": "Isha", "value": "17° below the horizon"]]],
                ["id": "birmingham", "name": "Birmingham Central Mosque", "verified": true, "settings": []],
                ["id": "makkah", "name": "Umm Al-Qura University, Makkah", "verified": true, "settings": []],
            ])
        }
        let place = url.pathComponents.dropFirst().first ?? ""
        let sample: Demo.Sample
        if place.lowercased().contains("london") { sample = Demo.london }
        else if place.lowercased().contains("kuala") { sample = Demo.kualaLumpur }
        else {
            return reply(["status_valid": 0, "status_error": ["invalid_query": "Could not find your searched location"]])
        }
        let days = Demo.days(sample, around: now)
        let items = try JSONSerialization.jsonObject(with: JSONEncoder().encode(days))
        return reply(["status_valid": 1, "city": sample.city, "state": "", "country": sample.country, "timezone_name": sample.zone,
                      "latitude": "\(sample.lat)", "longitude": "\(sample.lng)", "qibla_direction": "\(sample.qibla)",
                      "prayer_method_name": sample.method, "items": items])
    }
}
#endif
