import XCTest
@testable import MuslimSalatKit

final class AstrolabeTests: XCTestCase {
    func testDialPutsNoonAtTheTopAndTurnsClockwise() {
        XCTAssertEqual(AstrolabeModel.angle(hour: 12), 0)
        XCTAssertEqual(AstrolabeModel.angle(hour: 18), 90)
        XCTAssertEqual(AstrolabeModel.angle(hour: 6), -90)
    }

    func testRulePointsAtNowAndTheNextBeadIsMarked() throws {
        let zone = TimeZone(identifier: "Europe/London")!
        let today = LocalDay(year: 2026, month: 12, day: 7)
        let days = (-1...1).map { offset in
            RawDay(date_for: today.adding(days: offset).description, fajr: "6:05 am", shurooq: "7:47 am", dhuhr: "11:57 am",
                   asr: "1:37 pm", maghrib: "3:55 pm", isha: "5:33 pm", hijri_date: nil, imsak: nil, iftar: nil)
        }
        let info = PlaceInfo(city: "London", state: "", country: "UK", countryCode: "GB", timeZoneID: zone.identifier,
                             latitude: 51.5, longitude: -0.12, qibla: 119, methodName: "")
        let now = try XCTUnwrap(today.date(at: ClockTime(hour: 13, minute: 0), in: zone))
        let model = try XCTUnwrap(DayModel(timetable: Timetable(info: info, days: days), settings: AppSettings(), now: now))
        let dial = try XCTUnwrap(AstrolabeModel(model, in: zone))
        XCTAssertEqual(dial.ruleAngle, 15, accuracy: 0.01)
        XCTAssertTrue(dial.isDay)
        XCTAssertEqual(dial.beads.first(where: \.isNext)?.prayer, .asr)
        XCTAssertEqual(dial.beads.count, 6)
    }
}
