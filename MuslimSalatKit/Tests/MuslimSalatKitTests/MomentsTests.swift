import Foundation
import XCTest
@testable import MuslimSalatKit

final class MomentsTests: XCTestCase {
    func testWidgetsRedrawAtEveryPrayerAndAtMidnight() {
        let table = Timetable(info: info(), days: daysFrom("2026-12-05", 6))
        let now = at("2026-12-06 12:40")
        let moments = Moments.upcoming(timetable: table, settings: AppSettings(), from: now)
        XCTAssertEqual(moments.first, now)
        XCTAssertEqual(moments, moments.sorted())
        XCTAssertEqual(Set(moments).count, moments.count)
        for expected in ["2026-12-06 13:37", "2026-12-06 15:55", "2026-12-06 17:33", "2026-12-07 00:00", "2026-12-07 06:05", "2026-12-07 07:47"] {
            XCTAssertTrue(moments.contains(at(expected)), expected)
        }
        XCTAssertLessThanOrEqual(moments.last!, now.addingTimeInterval(36 * 3600))
        // Nothing for Ramadan outside it.
        XCTAssertFalse(moments.contains(at("2026-12-07 05:35")))
    }

    func testRamadanAddsImsakAndSuhoor() {
        let table = Timetable(info: info(), days: daysFrom("2027-02-09", 4, hijri: HijriDate(year: 1448, month: 9, day: 2), imsak: "5:55 am"))
        let moments = Moments.upcoming(timetable: table, settings: AppSettings(), from: at("2027-02-09 20:00"))
        XCTAssertTrue(moments.contains(at("2027-02-10 05:25")), "suhoor reminder, 30 minutes before Imsak")
        XCTAssertTrue(moments.contains(at("2027-02-10 05:55")), "Imsak")
    }

    func testStopsWhereTheSavedTimesStop() {
        let table = Timetable(info: info(), days: daysFrom("2026-12-06", 1))
        let moments = Moments.upcoming(timetable: table, settings: AppSettings(), from: at("2026-12-06 17:00"), hours: 6, every: 3600)
        XCTAssertTrue(moments.contains(at("2026-12-06 17:33")))
        XCTAssertNil(DayModel(timetable: table, settings: AppSettings(), now: at("2026-12-06 17:34")))
    }
}
