import XCTest
@testable import MuslimSalatKit

/// Reading the server's text and turning it into instants in the place's zone.
final class TimeTests: XCTestCase {
    func testClockTimes() {
        XCTAssertEqual(ClockTime("6:05 am"), ClockTime(hour: 6, minute: 5))
        XCTAssertEqual(ClockTime("12:12 pm"), ClockTime(hour: 12, minute: 12))
        XCTAssertEqual(ClockTime("12:05 am"), ClockTime(hour: 0, minute: 5))
        XCTAssertEqual(ClockTime("5:33 PM"), ClockTime(hour: 17, minute: 33))
        XCTAssertEqual(ClockTime("17:33"), ClockTime(hour: 17, minute: 33))
        XCTAssertNil(ClockTime("13:00 pm"))
        XCTAssertNil(ClockTime("6.05 am"))
        XCTAssertNil(ClockTime(""))
    }

    func testUnpaddedDates() {
        XCTAssertEqual(LocalDay("2026-12-6"), LocalDay(year: 2026, month: 12, day: 6))
        XCTAssertEqual(LocalDay("2026-12-6")?.description, "2026-12-06")
        XCTAssertNil(LocalDay("2026-13-1"))
        XCTAssertEqual(LocalDay("2026-12-31")?.adding(days: 1), LocalDay("2027-1-1"))
        XCTAssertEqual(LocalDay("2026-12-6")?.daysLeftInMonth, 25)
        XCTAssertTrue(LocalDay("2026-12-11")!.isFriday)
    }

    func testTimesAreReadInThePlacesZoneNotTheDevices() {
        let winter = PrayerDay(raw("2026-12-6"), timeZone: london)!
        XCTAssertEqual(winter.fajr, utc("2026-12-06 06:05"))
        let summer = PrayerDay(raw("2027-6-6"), timeZone: london)!
        XCTAssertEqual(summer.fajr, utc("2027-06-06 05:05"), "British Summer Time")
        let kl = PrayerDay(raw("2026-12-6"), timeZone: TimeZone(identifier: "Asia/Kuala_Lumpur")!)!
        XCTAssertEqual(kl.fajr, utc("2026-12-05 22:05"))
    }

    func testClockChangeDay() {
        let day = PrayerDay(raw("2027-3-28", fajr: "4:20 am", dhuhr: "1:06 pm", asr: "4:30 pm", maghrib: "7:30 pm", isha: "8:50 pm"), timeZone: london)!
        XCTAssertEqual(day.fajr, utc("2027-03-28 03:20"))
        XCTAssertEqual(day[.dhuhr], utc("2027-03-28 12:06"))
    }

    func testIshaAfterMidnightBelongsToTheNextDate() {
        let day = PrayerDay(raw("2027-6-21", fajr: "2:20 am", sunrise: "3:54 am", dhuhr: "1:20 pm", asr: "5:59 pm", maghrib: "10:44 pm", isha: "12:12 am", imsak: "2:20 am"), timeZone: london)!
        XCTAssertEqual(day.isha, at("2027-06-22 00:12"))
        XCTAssertLessThan(day[.maghrib], day.isha)
    }

    func testFajrBeforeMidnightBelongsToTheNightBefore() {
        let day = PrayerDay(raw("2027-6-21", fajr: "11:50 pm", dhuhr: "1:00 pm", imsak: "11:40 pm"), timeZone: london)!
        XCTAssertEqual(day.fajr, at("2027-06-20 23:50"))
        XCTAssertEqual(day.imsak, at("2027-06-20 23:40"))
    }

    func testImsakEqualToFajrIsNotASeparateTime() {
        XCTAssertNil(PrayerDay(raw("2027-2-10", imsak: "6:05 am"), timeZone: london)!.separateImsak)
        XCTAssertEqual(PrayerDay(raw("2027-2-10", imsak: "5:55 am"), timeZone: london)!.separateImsak, at("2027-02-10 05:55"))
    }

    func testAnUnreadableDayIsLeftOut() {
        XCTAssertNil(PrayerDay(raw("2026-12-6", asr: "-"), timeZone: london))
    }

    func testRegionDoesNotRepeatNames() {
        XCTAssertEqual(info(city: "Kuala Lumpur", state: "Kuala Lumpur", country: "Malaysia").region, "Malaysia")
        XCTAssertEqual(info(city: "New York", state: "NY", country: "USA").region, "NY, USA")
    }
}

final class QiblaTests: XCTestCase {
    func testLondon() {
        let here = Coordinate(latitude: 51.508129, longitude: -0.128005)
        XCTAssertEqual(Qibla.bearing(from: here), 118.99, accuracy: 0.2)
        XCTAssertEqual(Qibla.distanceKilometres(from: here), 4794, accuracy: 10)
    }

    func testTurning() {
        XCTAssertEqual(Qibla.turn(heading: 85, qibla: 119), 34, accuracy: 0.001)
        XCTAssertEqual(Qibla.turn(heading: 350, qibla: 10), 20, accuracy: 0.001)
        XCTAssertEqual(Qibla.turn(heading: 10, qibla: 350), -20, accuracy: 0.001)
    }

    func testMovingFarEnoughOrIntoAnotherCity() {
        let london = DeviceFix(coordinate: Coordinate(latitude: 51.5074, longitude: -0.1278), locality: "London")
        let near = DeviceFix(coordinate: Coordinate(latitude: 51.5174, longitude: -0.1278), locality: "London")
        let far = DeviceFix(coordinate: Coordinate(latitude: 51.5674, longitude: -0.1278), locality: "London")
        let other = DeviceFix(coordinate: Coordinate(latitude: 51.5080, longitude: -0.1278), locality: "Westminster")
        XCTAssertFalse(DeviceFix.hasMoved(from: london, to: near))
        XCTAssertTrue(DeviceFix.hasMoved(from: london, to: far))
        XCTAssertTrue(DeviceFix.hasMoved(from: london, to: other))
        XCTAssertTrue(DeviceFix.hasMoved(from: nil, to: london))
    }
}
