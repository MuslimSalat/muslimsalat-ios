import Foundation
import XCTest
@testable import MuslimSalatKit

let london = TimeZone(identifier: "Europe/London")!

func info(zone: String = "Europe/London", city: String = "London", state: String = "", country: String = "UK") -> PlaceInfo {
    PlaceInfo(city: city, state: state, country: country, countryCode: "GB", timeZoneID: zone,
              latitude: 51.508129, longitude: -0.128005, qibla: 118.99, methodName: "Regent's Park Mosque (London Central Mosque)")
}

func raw(_ date: String, fajr: String = "6:05 am", sunrise: String = "7:47 am", dhuhr: String = "11:57 am", asr: String = "1:37 pm",
         maghrib: String = "3:55 pm", isha: String = "5:33 pm", hijri: String? = "1448-06-26", imsak: String? = "6:05 am") -> RawDay {
    RawDay(date_for: date, fajr: fajr, shurooq: sunrise, dhuhr: dhuhr, asr: asr, maghrib: maghrib, isha: isha, hijri_date: hijri, imsak: imsak, iftar: maghrib)
}

/// `count` days from `start`, with Hijri dates running on from `hijri` (30-day months, enough for tests).
func daysFrom(_ start: String, _ count: Int, hijri: HijriDate = HijriDate(year: 1448, month: 6, day: 26),
         imsak: String = "6:05 am", fajr: String = "6:05 am") -> [RawDay] {
    let first = LocalDay(start)!
    return (0..<count).map { i in
        let day = first.adding(days: i)
        var d = hijri.day + i, m = hijri.month, y = hijri.year
        while d > 30 { d -= 30; m += 1; if m > 12 { m = 1; y += 1 } }
        return raw("\(day.year)-\(day.month)-\(day.day)", fajr: fajr, hijri: String(format: "%04d-%02d-%02d", y, m, d), imsak: imsak)
    }
}

/// An instant at a wall-clock time in a zone: at("2026-12-06 14:20").
func at(_ text: String, _ zone: TimeZone = london) -> Date {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = zone
    f.dateFormat = "yyyy-MM-dd HH:mm"
    return f.date(from: text)!
}

func utc(_ text: String) -> Date { at(text, TimeZone(identifier: "UTC")!) }

/// The server's JSON for a month.
func response(_ days: [RawDay], city: String = "London", zone: String = "Europe/London", method: String = "Regent's Park Mosque (London Central Mosque)") -> Data {
    let items = String(data: try! JSONEncoder().encode(days), encoding: .utf8)!
    return Data("""
    {"title":"","query":"london","for":"monthly","method":5,"prayer_method_name":"\(method)","qibla_direction":"118.99",
     "latitude":"51.508129","longitude":"-0.128005","city":"\(city)","state":"","country":"UK","country_code":"GB",
     "status_valid":1,"status_code":1,"prayer_method_id":"regents-park","timezone_name":"\(zone)","hijri":"1448-06-26","items":\(items)}
    """.utf8)
}

final class FakeFetcher: Fetching, @unchecked Sendable {
    private let lock = NSLock()
    private var log: [URLRequest] = []
    private let answer: @Sendable (URLRequest) throws -> (Int, Data, [String: String])

    init(_ answer: @escaping @Sendable (URLRequest) throws -> (Int, Data, [String: String])) { self.answer = answer }

    var requests: [URLRequest] { lock.withLock { log } }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lock.withLock { log.append(request) }
        let (status, data, headers) = try answer(request)
        return (data, HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!)
    }
}

let base = URL(string: "https://muslimsalat.com")!
