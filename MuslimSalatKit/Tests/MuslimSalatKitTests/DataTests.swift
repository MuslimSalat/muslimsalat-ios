import XCTest
@testable import MuslimSalatKit

/// What is sent to the server, what is saved, and when it is fetched again.
final class RequestTests: XCTestCase {
    func testNoMethodOrAsrUnlessTheUserChoseOne() {
        var settings = AppSettings()
        settings.deviceFix = DeviceFix(coordinate: Coordinate(latitude: 51.507412345, longitude: -0.127798765))
        let url = settings.request!.url(.month(LocalDay("2026-12-17")!), base: base).absoluteString
        XCTAssertEqual(url, "https://muslimsalat.com/51.5074,-0.1278/monthly.json?ramadan=1&date=2026-12-01")
    }

    func testChosenMethodAndAsrAreSent() {
        var settings = AppSettings()
        settings.choose(Place(query: "new york", name: "New York", region: "NY, USA", latitude: 40.7, longitude: -74))
        settings.methodID = "mwl"
        settings.asr = .hanafi
        let url = settings.request!.url(.ramadan, base: base).absoluteString
        XCTAssertEqual(url, "https://muslimsalat.com/new%20york/ramadan.json?ramadan=1&method=mwl&asr=hanafi")
        settings.asr = .standard
        XCTAssertTrue(settings.request!.url(.ramadan, base: base).query!.hasSuffix("asr=shafi"))
    }

    func testASearchCannotEscapeItsPlaceInTheAddress() {
        let url = TimesRequest(place: "a/b?key=x#").url(.ramadan, base: base)
        XCTAssertEqual(url.query, "ramadan=1")
        XCTAssertTrue(url.absoluteString.contains("/a%2Fb%3Fkey=x%23/ramadan.json"))
    }

    func testNoPlaceMeansNoRequest() {
        XCTAssertNil(AppSettings().request)
    }

    func testTheKeyGoesInTheHeader() async throws {
        let fetcher = FakeFetcher { _ in (200, response(daysFrom("2026-12-1", 31)), [:]) }
        _ = try await APIClient(base: base, key: "k1", fetcher: fetcher).times(TimesRequest(place: "london"), span: .month(LocalDay("2026-12-6")!))
        XCTAssertEqual(fetcher.requests[0].value(forHTTPHeaderField: "X-API-Key"), "k1")
        XCTAssertFalse(fetcher.requests[0].url!.absoluteString.contains("k1"))
    }

    func testPlaceNotFound() {
        let data = Data(#"{"title":null,"status_valid":0,"status_code":0,"status_error":{"invalid_query":"Could not find"}}"#.utf8)
        XCTAssertThrowsError(try TimesResponse.decode(data)) { XCTAssertEqual($0 as? APIError, .placeNotFound("Could not find")) }
        XCTAssertThrowsError(try TimesResponse.decode(Data("<html>".utf8))) { XCTAssertEqual($0 as? APIError, .badResponse) }
    }

    func testDecoding() throws {
        let decoded = try TimesResponse.decode(response(daysFrom("2026-12-1", 2)))
        XCTAssertEqual(decoded.info.methodName, "Regent's Park Mosque (London Central Mosque)")
        XCTAssertEqual(decoded.info.qibla, 118.99)
        XCTAssertEqual(decoded.days.count, 2)
    }

    func testSettingsSurviveMissingAndUnknownFields() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboarded":true,"asr":"something new","extra":1}"#.utf8))
        XCTAssertTrue(old.onboarded)
        XCTAssertEqual(old.asr, .automatic)
        XCTAssertEqual(old.suhoorMinutes, 30)
        var settings = AppSettings()
        settings.setAll(.chime)
        settings.methodID = "mwl"
        XCTAssertEqual(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)), settings)
    }
}

final class RefreshTests: XCTestCase {
    let request = TimesRequest(place: "london")
    let now = at("2026-12-06 10:00")

    func cache(version: String? = "v1", months: Set<String> = ["2026-12"], zone: String = "Europe/London", at fetched: Date? = nil) -> TimesCache {
        TimesCache(request: request, info: info(), days: daysFrom("2026-12-1", 31), months: months, hasRamadan: false,
                   fetchedAt: fetched ?? now, dataVersion: version, deviceTimeZone: zone)
    }

    func plan(_ cache: TimesCache?, request: TimesRequest? = nil, now: Date? = nil, zone: String = "Europe/London", version: String? = "v1") -> RefreshPlan? {
        RefreshPlan.make(cache: cache, request: request ?? self.request, now: now ?? self.now, deviceTimeZone: zone, dataVersion: version)
    }

    func testAGoodCacheIsLeftAlone() {
        XCTAssertNil(plan(cache()))
        XCTAssertNil(plan(cache(), version: nil), "a failed update check changes nothing")
    }

    func testReasonsToFetch() {
        XCTAssertEqual(plan(nil)?.reason, .nothingSaved)
        XCTAssertEqual(plan(cache(), request: TimesRequest(place: "london", asr: .hanafi))?.reason, .placeOrMethodChanged)
        XCTAssertEqual(plan(cache(), request: TimesRequest(place: "london", methodID: "mwl"))?.reason, .placeOrMethodChanged)
        XCTAssertEqual(plan(cache(), version: "v2")?.reason, .dataVersionChanged)
        XCTAssertEqual(plan(cache(), zone: "Asia/Riyadh")?.reason, .timeZoneChanged)
        XCTAssertEqual(plan(cache(), now: at("2027-01-02 10:00"))?.reason, .newMonth)
        XCTAssertEqual(plan(cache(at: at("2026-12-20 10:00")), now: at("2026-12-20 10:00"))?.reason, .nextMonthDue)
        XCTAssertEqual(plan(cache(at: now.addingTimeInterval(-8 * 86400)))?.reason, .stale)
    }

    func testNextMonthNearTheEnd() {
        XCTAssertEqual(RefreshPlan.months(for: LocalDay("2026-12-6")!), [LocalDay("2026-12-1")!])
        XCTAssertEqual(RefreshPlan.months(for: LocalDay("2026-12-20")!), [LocalDay("2026-12-1")!, LocalDay("2027-1-1")!])
    }

    func testRamadanNear() {
        XCTAssertTrue(RefreshPlan.ramadanNear(HijriDate(year: 1448, month: 8, day: 1)))
        XCTAssertFalse(RefreshPlan.ramadanNear(HijriDate(year: 1448, month: 7, day: 30)))
    }

    func testNewDataVersionRefetchesAndReschedules() async throws {
        let later = daysFrom("2026-12-1", 31).map { day in var d = day; d.maghrib = "4:01 pm"; return d }
        let fetcher = FakeFetcher { _ in (200, response(later), [:]) }
        let old = cache(version: "v1")
        let plan = plan(old, version: "v2")!
        let new = try await Refresher.run(plan, request: request, old: old, client: APIClient(base: base, key: "k", fetcher: fetcher),
                                          now: now, deviceTimeZone: "Europe/London", dataVersion: "v2")
        XCTAssertEqual(new.dataVersion, "v2")
        XCTAssertNil(self.plan(new, version: "v2"))
        let alerts = Scheduler.plan(timetable: new.timetable, settings: AppSettings(), now: now).alerts
        XCTAssertEqual(alerts.first { $0.id == "ms.2026-12-06.maghrib" }?.fireDate, at("2026-12-06 16:01"))
    }

    func testAFailedRefetchThrowsAndTheOldCacheStands() async {
        let fetcher = FakeFetcher { _ in throw URLError(.notConnectedToInternet) }
        let old = cache()
        do {
            _ = try await Refresher.run(plan(old, version: "v2")!, request: request, old: old, client: APIClient(base: base, key: "k", fetcher: fetcher),
                                        now: now, deviceTimeZone: "Europe/London", dataVersion: "v2")
            XCTFail("should throw")
        } catch {}
        XCTAssertFalse(Scheduler.plan(timetable: old.timetable, settings: AppSettings(), now: now).alerts.isEmpty, "alerts need no network")
    }

    func testRamadanIsFetchedWholeWhenNear() async throws {
        let shaban = daysFrom("2027-1-1", 31, hijri: HijriDate(year: 1448, month: 7, day: 22))
        let ramadan = daysFrom("2027-2-8", 29, hijri: HijriDate(year: 1448, month: 9, day: 1))
        let fetcher = FakeFetcher { request in
            (200, response(request.url!.path.hasSuffix("ramadan.json") ? ramadan : shaban), [:])
        }
        let now = at("2027-01-15 10:00")
        let new = try await Refresher.run(RefreshPlan(reason: .nothingSaved, months: RefreshPlan.months(for: LocalDay(now, in: london)), ramadan: false),
                                          request: request, old: nil, client: APIClient(base: base, key: "k", fetcher: fetcher),
                                          now: now, deviceTimeZone: "Europe/London", dataVersion: nil)
        XCTAssertTrue(new.hasRamadan)
        XCTAssertTrue(new.timetable.isRamadan(LocalDay("2027-3-8")!, adjustment: 0))
    }

    func testStore() {
        let store = SharedStore(files: FileStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))
        XCTAssertEqual(store.settings, AppSettings())
        XCTAssertNil(store.cache)
        store.save(cache())
        XCTAssertEqual(store.cache, cache())
        store.removeCache()
        XCTAssertNil(store.cache)
    }
}

final class UpdateTests: XCTestCase {
    func memory(latest: String = "1.0.0", minimum: String = "1.0.0", notice: AppsManifest.Notice? = nil, storeURL: String = "") -> UpdateMemory {
        var memory = UpdateMemory()
        memory.manifest = AppsManifest(data_revision: 1, data_version: "v1", notice: notice,
                                       platforms: ["ios": .init(latest: latest, minimum: minimum, store_url: storeURL, message: "")])
        return memory
    }

    func testVersionsCompareAsNumbers() {
        XCTAssertEqual(AppVersion.compare("1.10.0", "1.9.0"), .orderedDescending)
        XCTAssertEqual(AppVersion.compare("1.0", "1.0.0"), .orderedSame)
        XCTAssertEqual(AppVersion.compare("1.0.1", "1.1"), .orderedAscending)
        XCTAssertEqual(AppVersion.compare("2", "10"), .orderedAscending)
    }

    func testNoBannerWhenCurrentOrNeverChecked() {
        XCTAssertNil(UpdateState.evaluate(UpdateMemory(), installed: "1.0.0").banner)
        XCTAssertNil(UpdateState.evaluate(memory(), installed: "1.0.0").banner)
        XCTAssertNil(UpdateState.evaluate(memory(latest: "0.9"), installed: "1.0.0").banner)
    }

    func testUpdateAvailableOncePerVersion() {
        var m = memory(latest: "1.1.0")
        XCTAssertEqual(UpdateState.evaluate(m, installed: "1.0.0").banner, .available(version: "1.1.0", message: ""))
        m.dismissedVersion = "1.1.0"
        let after = UpdateState.evaluate(m, installed: "1.0.0")
        XCTAssertNil(after.banner)
        XCTAssertEqual(after.newVersion, "1.1.0", "still listed under About")
        m.manifest?.platforms?["ios"]?.latest = "1.2.0"
        XCTAssertEqual(UpdateState.evaluate(m, installed: "1.0.0").banner, .available(version: "1.2.0", message: ""))
    }

    func testBelowMinimumAsksEveryTimeButBlocksNothing() {
        var m = memory(latest: "1.2.0", minimum: "1.1.0")
        m.dismissedVersion = "1.2.0"
        XCTAssertEqual(UpdateState.evaluate(m, installed: "1.0.0").banner, .required(version: "1.2.0", message: ""))
        let table = Timetable(info: info(), days: daysFrom("2026-12-6", 3))
        XCTAssertFalse(Scheduler.plan(timetable: table, settings: AppSettings(), now: at("2026-12-06 10:00")).alerts.isEmpty)
        XCTAssertNotNil(DayModel(timetable: table, settings: AppSettings(), now: at("2026-12-06 10:00")))
    }

    func testNoticeOncePerID() {
        var m = memory(notice: .init(id: "n1", text: "Hello", url: "https://muslimsalat.com/x"))
        XCTAssertEqual(UpdateState.evaluate(m, installed: "1.0.0").banner, .notice(id: "n1", text: "Hello", url: URL(string: "https://muslimsalat.com/x")))
        m.seenNotices = ["n1"]
        XCTAssertNil(UpdateState.evaluate(m, installed: "1.0.0").banner)
    }

    func testOnlySafeLinksAreOpened() {
        let m = memory(notice: .init(id: "n", text: "t", url: "tel:123"), storeURL: "javascript:alert(1)")
        let state = UpdateState.evaluate(m, installed: "1.0.0")
        XCTAssertEqual(state.banner, .notice(id: "n", text: "t", url: nil))
        XCTAssertEqual(state.storeURL, UpdateState.defaultStoreURL)
    }

    func testCheckedAtMostHourlyAndWithTheETag() async {
        let body = Data(#"{"data_revision":1,"data_version":"abc","notice":null,"platforms":{"ios":{"latest":"1.0.0","minimum":"1.0.0","store_url":"","message":""}}}"#.utf8)
        let fetcher = FakeFetcher { request in
            request.value(forHTTPHeaderField: "If-None-Match") == "\"e1\"" ? (304, Data(), [:]) : (200, body, ["ETag": "\"e1\""])
        }
        let client = APIClient(base: base, key: "k", fetcher: fetcher)
        let start = at("2026-12-06 10:00")
        let first = await UpdateCheck.refresh(UpdateMemory(), client: client, now: start)
        XCTAssertEqual(first.manifest?.data_version, "abc")
        XCTAssertNil(fetcher.requests[0].value(forHTTPHeaderField: "X-API-Key"), "apps.json needs no key")
        _ = await UpdateCheck.refresh(first, client: client, now: start.addingTimeInterval(600))
        XCTAssertEqual(fetcher.requests.count, 1)
        let later = await UpdateCheck.refresh(first, client: client, now: start.addingTimeInterval(3700))
        XCTAssertEqual(fetcher.requests.count, 2)
        XCTAssertEqual(later.manifest, first.manifest)
    }

    func testAFailedCheckChangesNothing() async {
        let client = APIClient(base: base, key: "k", fetcher: FakeFetcher { _ in (404, Data("nope".utf8), [:]) })
        let before = memory(latest: "2.0")
        let after = await UpdateCheck.refresh(before, client: client, now: .now)
        XCTAssertEqual(after, before)
    }
}

final class StoreTests: XCTestCase {
    func testOldPrivateFolderMovesIntoTheSharedOneOnlyOnce() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let old = root.appendingPathComponent("own"), new = root.appendingPathComponent("group")

        SharedStore.adopt(old, into: new)
        XCTAssertFalse(FileManager.default.fileExists(atPath: new.path), "nothing to copy on a fresh install")

        var settings = AppSettings()
        settings.methodID = "mwl"
        SharedStore(files: FileStore(folder: old)).save(settings)
        SharedStore.adopt(old, into: new)
        let shared = SharedStore(files: FileStore(folder: new))
        XCTAssertEqual(shared.settings.methodID, "mwl")

        settings.methodID = "isna"
        shared.save(settings)
        SharedStore.adopt(old, into: new)
        XCTAssertEqual(shared.settings.methodID, "isna", "later changes are not overwritten")
    }
}
