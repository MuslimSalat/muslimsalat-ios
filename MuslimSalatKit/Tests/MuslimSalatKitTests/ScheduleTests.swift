import XCTest
@testable import MuslimSalatKit

final class ScheduleTests: XCTestCase {
    func table(_ days: [RawDay]) -> Timetable { Timetable(info: info(), days: days) }

    func testDefaults() {
        let settings = AppSettings()
        for prayer in Prayer.five { XCTAssertEqual(settings.mode(prayer), .adhan) }
        XCTAssertEqual(settings.mode(.sunrise), .off)
        XCTAssertEqual(settings.suhoorMinutes, 30)
        XCTAssertEqual(settings.preReminder(.asr), 0)
        XCTAssertTrue(settings.imsakAlert)
    }

    func testStaysUnderTheSystemLimitAndEndsWithAReminder() {
        let plan = Scheduler.plan(timetable: table(daysFrom("2026-12-1", 31)), settings: AppSettings(), now: at("2026-12-06 14:20"))
        XCTAssertEqual(plan.alerts.count, 64)
        XCTAssertEqual(plan.alerts.last?.kind, .topUp)
        XCTAssertEqual(Set(plan.alerts.map(\.id)).count, 64)
        XCTAssertFalse(plan.dataRanOut)
        XCTAssertEqual(plan.alerts.first?.id, "ms.2026-12-06.maghrib")
        XCTAssertEqual(plan.through, plan.alerts[62].fireDate)
        XCTAssertGreaterThan(plan.alerts[63].fireDate, plan.through!)
        XCTAssertTrue(plan.alerts.allSatisfy { $0.fireDate > at("2026-12-06 14:20") })
        XCTAssertEqual(plan.alerts, plan.alerts.sorted { $0.fireDate < $1.fireDate })
        XCTAssertEqual(plan.days, 14, "today's last two, twelve whole days and the first of the next")
    }

    func testWhenSavedTimesRunOut() {
        let plan = Scheduler.plan(timetable: table(daysFrom("2026-12-6", 2)), settings: AppSettings(), now: at("2026-12-06 05:00"))
        XCTAssertEqual(plan.alerts.count, 11)
        XCTAssertTrue(plan.dataRanOut)
        XCTAssertEqual(plan.alerts.last?.kind, .topUp)
        XCTAssertEqual(plan.through, at("2026-12-07 17:33"))
    }

    func testOnlyThePrayersPlayTheAdhan() {
        var settings = AppSettings()
        settings.setMode(.adhan, for: .sunrise) // refused
        settings.modes["sunrise"] = .adhan      // even a bad saved value
        settings.setMode(.chime, for: .asr)
        settings.setMode(.off, for: .isha)
        settings.setPreReminder(15, for: .dhuhr)
        let plan = Scheduler.plan(timetable: table(daysFrom("2026-12-6", 1)), settings: settings, now: at("2026-12-06 00:00"))
        let byID = Dictionary(uniqueKeysWithValues: plan.alerts.map { ($0.id, $0) })
        XCTAssertTrue(byID["ms.2026-12-06.fajr"]!.playsAdhan)
        XCTAssertFalse(byID["ms.2026-12-06.sunrise"]!.playsAdhan)
        XCTAssertEqual(byID["ms.2026-12-06.sunrise"]!.mode, .silent)
        XCTAssertFalse(byID["ms.2026-12-06.asr"]!.playsAdhan)
        XCTAssertNil(byID["ms.2026-12-06.isha"])
        let pre = byID["ms.2026-12-06.dhuhr.pre"]!
        XCTAssertFalse(pre.playsAdhan)
        XCTAssertEqual(pre.fireDate, at("2026-12-06 11:42"))
    }

    func testSetAllLeavesSunriseAlone() {
        var settings = AppSettings()
        settings.setAll(.vibrate)
        XCTAssertEqual(settings.commonMode, .vibrate)
        XCTAssertEqual(settings.mode(.sunrise), .off)
        settings.setMode(.off, for: .fajr)
        XCTAssertNil(settings.commonMode)
    }

    func testFridayDhuhrIsJumuah() {
        let plan = Scheduler.plan(timetable: table(daysFrom("2026-12-11", 2)), settings: AppSettings(), now: at("2026-12-11 00:00"))
        XCTAssertTrue(plan.alerts.first { $0.id == "ms.2026-12-11.dhuhr" }!.isJumuah)
        XCTAssertFalse(plan.alerts.first { $0.id == "ms.2026-12-12.dhuhr" }!.isJumuah)
    }

    func testIftarIsTheOneMaghribAlert() {
        let days = daysFrom("2027-2-10", 3, hijri: HijriDate(year: 1448, month: 9, day: 3), imsak: "5:55 am")
        let plan = Scheduler.plan(timetable: table(days), settings: AppSettings(), now: at("2027-02-10 00:00"))
        let maghrib = PrayerDay(days[0], timeZone: london)![.maghrib]
        let atSunset = plan.alerts.filter { $0.fireDate == maghrib }
        XCTAssertEqual(atSunset.count, 1, "Iftar and Maghrib must never both fire")
        XCTAssertEqual(atSunset[0].kind, .prayer(.maghrib))
        XCTAssertTrue(atSunset[0].isIftar)
        XCTAssertTrue(atSunset[0].playsAdhan)
        XCTAssertEqual(plan.alerts.filter { $0.isIftar }.count, 3)
    }

    func testSuhoorAndImsakNeverPlayTheAdhan() {
        let days = daysFrom("2027-2-10", 1, hijri: HijriDate(year: 1448, month: 9, day: 3), imsak: "5:55 am")
        var settings = AppSettings()
        settings.setAll(.adhan)
        let plan = Scheduler.plan(timetable: table(days), settings: settings, now: at("2027-02-10 00:00"))
        let suhoor = plan.alerts.first { $0.id == "ms.2027-02-10.suhoor" }!
        let imsak = plan.alerts.first { $0.id == "ms.2027-02-10.imsak" }!
        XCTAssertEqual(suhoor.fireDate, at("2027-02-10 05:25"), "30 minutes before Imsak")
        XCTAssertEqual(suhoor.mode, .chime)
        XCTAssertEqual(imsak.fireDate, at("2027-02-10 05:55"))
        XCTAssertFalse(suhoor.playsAdhan)
        XCTAssertFalse(imsak.playsAdhan)
    }

    func testImsakEqualToFajrGivesOneAlert() {
        let days = daysFrom("2027-2-10", 1, hijri: HijriDate(year: 1448, month: 9, day: 3), imsak: "6:05 am")
        let plan = Scheduler.plan(timetable: table(days), settings: AppSettings(), now: at("2027-02-10 00:00"))
        XCTAssertFalse(plan.alerts.contains { $0.kind == .imsak })
        XCTAssertEqual(plan.alerts.first { $0.kind == .suhoor(minutes: 30) }?.fireDate, at("2027-02-10 05:35"), "counted from Fajr")
        XCTAssertEqual(plan.alerts.filter { $0.fireDate == at("2027-02-10 06:05") }.count, 1)
    }

    func testSuhoorAndImsakCanBeTurnedOff() {
        let days = daysFrom("2027-2-10", 1, hijri: HijriDate(year: 1448, month: 9, day: 3), imsak: "5:55 am")
        var settings = AppSettings()
        settings.suhoorMinutes = 0
        settings.imsakAlert = false
        let plan = Scheduler.plan(timetable: table(days), settings: settings, now: at("2027-02-10 00:00"))
        XCTAssertFalse(plan.alerts.contains { $0.id.hasSuffix("suhoor") || $0.id.hasSuffix("imsak") })
    }

    func testNothingRamadanOutsideRamadan() {
        let plan = Scheduler.plan(timetable: table(daysFrom("2026-12-6", 3, imsak: "5:55 am")), settings: AppSettings(), now: at("2026-12-06 00:00"))
        XCTAssertFalse(plan.alerts.contains { $0.kind == .imsak || $0.id.hasSuffix("suhoor") || $0.isIftar })
    }

    func testIshaMeetingTheNextFajrIsOneAlert() {
        let days = [raw("2027-6-20", fajr: "2:00 am", dhuhr: "1:00 pm", asr: "6:00 pm", maghrib: "10:40 pm", isha: "1:00 am"),
                    raw("2027-6-21", fajr: "1:00 am", dhuhr: "1:00 pm", asr: "6:00 pm", maghrib: "10:40 pm", isha: "11:59 pm")]
        let plan = Scheduler.plan(timetable: table(days), settings: AppSettings(), now: at("2027-06-20 12:00"))
        let clash = plan.alerts.filter { $0.fireDate == at("2027-06-21 01:00") }
        XCTAssertEqual(clash.map(\.kind), [.prayer(.fajr)])
    }

    func testYesterdaysIshaAfterMidnightIsStillScheduled() {
        let days = [raw("2027-6-20", dhuhr: "1:00 pm", asr: "6:00 pm", maghrib: "10:40 pm", isha: "12:30 am"),
                    raw("2027-6-21", dhuhr: "1:00 pm", asr: "6:00 pm", maghrib: "10:40 pm", isha: "12:31 am")]
        let plan = Scheduler.plan(timetable: table(days), settings: AppSettings(), now: at("2027-06-21 00:10"))
        XCTAssertEqual(plan.alerts.first?.id, "ms.2027-06-20.isha")
    }
}

final class RamadanTests: XCTestCase {
    // 1448-08-29 on 6 Feb, 1448-09-01 on 8 Feb.
    let days = daysFrom("2027-2-5", 6, hijri: HijriDate(year: 1448, month: 8, day: 28), imsak: "5:55 am")
    func isRamadan(_ date: String, _ adjustment: Int) -> Bool {
        Timetable(info: info(), days: daysFrom("2027-2-5", 8, hijri: HijriDate(year: 1448, month: 8, day: 28))).isRamadan(LocalDay(date)!, adjustment: adjustment)
    }

    func testDetectedFromTheHijriMonth() {
        XCTAssertFalse(isRamadan("2027-2-7", 0))  // 30 Shaban
        XCTAssertTrue(isRamadan("2027-2-8", 0))   // 1 Ramadan
    }

    func testAdjustmentMovesTheStart() {
        XCTAssertTrue(isRamadan("2027-2-7", 1))
        XCTAssertTrue(isRamadan("2027-2-6", 2))
        XCTAssertFalse(isRamadan("2027-2-8", -1))
        XCTAssertTrue(isRamadan("2027-2-9", -1))
        XCTAssertFalse(isRamadan("2027-2-9", -2))
    }

    func testAdjustmentIsLimitedToTwoDays() {
        XCTAssertFalse(isRamadan("2027-2-5", 20))
    }

    func testAdjustmentBeyondTheSavedDaysStillAnswers() {
        let table = Timetable(info: info(), days: [raw("2027-2-8", hijri: "1448-09-01")])
        XCTAssertEqual(table.hijri(for: LocalDay("2027-2-8")!, adjustment: 1)?.day, 2)
        XCTAssertEqual(table.hijri(for: LocalDay("2027-2-8")!, adjustment: -1)?.month, 8)
    }

    func testDayCounterAndRows() {
        let table = Timetable(info: info(), days: daysFrom("2027-2-9", 3, hijri: HijriDate(year: 1448, month: 9, day: 2), imsak: "5:55 am"))
        let model = DayModel(timetable: table, settings: AppSettings(), now: at("2027-02-10 05:40"))!
        XCTAssertEqual(model.ramadanDay, 3)
        XCTAssertEqual(model.rows.map(\.kind), [.suhoor, .imsak, .prayer(.fajr), .prayer(.sunrise), .prayer(.dhuhr), .prayer(.asr), .prayer(.maghrib), .prayer(.isha)])
        XCTAssertEqual(model.rows.filter(\.isIftar).map(\.kind), [.prayer(.maghrib)])
        XCTAssertEqual(model.strip, .beforeImsak(imsak: at("2027-02-10 05:55")))
        let after = DayModel(timetable: table, settings: AppSettings(), now: at("2027-02-10 06:00"))!
        XCTAssertEqual(after.strip, .stopEating(fajr: at("2027-02-10 06:05")))
        let afternoon = DayModel(timetable: table, settings: AppSettings(), now: at("2027-02-10 14:00"))!
        XCTAssertEqual(afternoon.strip, .iftar)
        XCTAssertEqual(afternoon.next?.isIftar, true)
    }

    func testRowsWhenImsakEqualsFajr() {
        let table = Timetable(info: info(), days: daysFrom("2027-2-10", 2, hijri: HijriDate(year: 1448, month: 9, day: 3)))
        let model = DayModel(timetable: table, settings: AppSettings(), now: at("2027-02-10 04:00"))!
        XCTAssertFalse(model.rows.contains { $0.kind == .imsak })
        XCTAssertEqual(model.rows.first?.kind, .suhoor)
        XCTAssertTrue(model.imsakEqualsFajr)
        XCTAssertNil(model.strip)
    }
}

final class DayModelTests: XCTestCase {
    let table = Timetable(info: info(), days: daysFrom("2026-12-5", 4))
    func model(_ time: String) -> DayModel { DayModel(timetable: table, settings: AppSettings(), now: at(time))! }
    func state(_ m: DayModel, _ p: Prayer) -> DayModel.RowState { m.rows.first { $0.kind == .prayer(p) }!.state }

    func testAfternoon() {
        let m = model("2026-12-06 12:40")
        XCTAssertEqual(m.current, .dhuhr)
        XCTAssertEqual(m.next?.prayer, .asr)
        XCTAssertEqual(m.following?.prayer, .maghrib)
        XCTAssertEqual(state(m, .fajr), .past)
        XCTAssertEqual(state(m, .dhuhr), .now)
        XCTAssertEqual(state(m, .asr), .next)
        XCTAssertEqual(state(m, .isha), .later)
        XCTAssertFalse(m.showsTomorrow)
    }

    func testFajrEndsAtSunrise() {
        XCTAssertEqual(model("2026-12-06 07:00").current, .fajr)
        let m = model("2026-12-06 09:00")
        XCTAssertNil(m.current)
        XCTAssertEqual(m.next?.prayer, .dhuhr)
        XCTAssertEqual(state(m, .sunrise), .past)
    }

    func testBeforeDawn() {
        let m = model("2026-12-06 03:00")
        XCTAssertNil(m.current)
        XCTAssertEqual(m.next?.prayer, .fajr)
        XCTAssertEqual(m.progress, 0)
    }

    func testAfterIshaTheListRollsToTomorrow() {
        let m = model("2026-12-06 21:00")
        XCTAssertTrue(m.showsTomorrow)
        XCTAssertEqual(m.shown.day, LocalDay("2026-12-7"))
        XCTAssertEqual(m.next?.prayer, .fajr)
        XCTAssertEqual(m.passedIsha, at("2026-12-06 17:33"))
    }

    func testNoSavedDayMeansNoModel() {
        XCTAssertNil(DayModel(timetable: table, settings: AppSettings(), now: at("2027-03-01 10:00")))
    }

    func testTheArch() {
        let m = model("2026-12-06 11:49")
        XCTAssertEqual(m.dots.first, 0)
        XCTAssertEqual(m.dots.last, 1)
        XCTAssertEqual(m.progress, 0.5, accuracy: 0.01)
    }
}
