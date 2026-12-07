import XCTest
@testable import MuslimSalatKit

final class ShareLinkTests: XCTestCase {
    private let day = LocalDay(year: 2026, month: 12, day: 7)

    func testTodayLinkForACoordinateKeepsTheCommaAndSendsNothingExtra() {
        let request = TimesRequest(place: "51.5081,-0.1280")
        XCTAssertEqual(ShareLinks.url(.today, request: request, day: day).absoluteString,
                       "https://muslimsalat.com/51.5081,-0.1280?d=2026-12-07")
    }

    func testMonthLinkHasTheCalendarViewAndTheFragment() {
        let request = TimesRequest(place: "51.5081,-0.1280")
        XCTAssertEqual(ShareLinks.url(.month, request: request, day: day).absoluteString,
                       "https://muslimsalat.com/51.5081,-0.1280?d=2026-12-07&view=calendar#month")
    }

    func testRamadanLinkUsesTheRamadanPath() {
        let request = TimesRequest(place: "Kuala Lumpur")
        XCTAssertEqual(ShareLinks.url(.ramadan, request: request, day: LocalDay(year: 2027, month: 2, day: 10)).absoluteString,
                       "https://muslimsalat.com/Kuala%20Lumpur/ramadan?d=2027-02-10")
    }

    func testMethodAndAsrAreSentOnlyWhenChosen() {
        let chosen = TimesRequest(place: "London", methodID: "3", asr: .hanafi)
        XCTAssertEqual(ShareLinks.url(.today, request: chosen, day: day).absoluteString,
                       "https://muslimsalat.com/London?d=2026-12-07&method=3&asr=hanafi")
        XCTAssertEqual(ShareLinks.url(.month, request: chosen, day: day).absoluteString,
                       "https://muslimsalat.com/London?d=2026-12-07&view=calendar&method=3&asr=hanafi#month")
        let standard = TimesRequest(place: "London", asr: .standard)
        XCTAssertEqual(ShareLinks.url(.today, request: standard, day: day).absoluteString,
                       "https://muslimsalat.com/London?d=2026-12-07&asr=shafi")
    }

    func testThePlaceIsEncodedLikeTheAPIPath() {
        let request = TimesRequest(place: " São Paulo/x?y ")
        XCTAssertEqual(request.pathPlace, "S%C3%A3o%20Paulo%2Fx%3Fy")
        XCTAssertEqual(ShareLinks.url(.today, request: request, day: day).host, "muslimsalat.com")
    }
}
