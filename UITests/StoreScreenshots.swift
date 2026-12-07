import XCTest

/// Writes the App Store screenshots from sample data. It does nothing unless a folder is given:
/// TEST_RUNNER_MS_SHOTS_DIR=/some/folder xcodebuild test -only-testing:MuslimSalatUITests/StoreScreenshots …
final class StoreScreenshots: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ scene: String = "today", _ extra: [String: String] = [:]) throws -> (XCUIApplication, URL) {
        guard let folder = ProcessInfo.processInfo.environment["MS_SHOTS_DIR"] else { throw XCTSkip("MS_SHOTS_DIR is not set") }
        let app = XCUIApplication()
        app.launchEnvironment["MS_DEMO"] = scene
        app.launchEnvironment["MS_NOW"] = "2026-12-06T12:40:00Z"
        for (key, value) in extra { app.launchEnvironment[key] = value }
        app.launch()
        // XCTest screenshots come out sideways in landscape, so everything but the landscape test is upright.
        XCUIDevice.shared.orientation = .portrait
        return (app, URL(fileURLWithPath: folder))
    }

    private func save(_ app: XCUIApplication, _ folder: URL, _ name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("\(name).png"))
    }

    /// A tab bar on iPhone; a row of buttons at the top on iPad.
    private func openTab(_ app: XCUIApplication, _ name: String) {
        let bar = app.tabBars.buttons[name]
        if bar.waitForExistence(timeout: 5) { bar.tap() } else { app.buttons[name].firstMatch.tap() }
    }

    func testToday() throws {
        let (app, folder) = try launch()
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "01-today")
    }

    func testQibla() throws {
        let (app, folder) = try launch("today", ["MS_HEADING": "119"])
        openTab(app, "Qibla")
        XCTAssertTrue(app.staticTexts["qibla-status"].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "02-qibla")
    }

    func testRamadan() throws {
        let (app, folder) = try launch("ramadan", ["MS_NOW": "2027-02-10T06:00:00+08:00", "TZ": "Asia/Kuala_Lumpur"])
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "03-ramadan")
    }

    func testAlertsAndSettings() throws {
        let (app, folder) = try launch()
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["Alerts"].waitForExistence(timeout: 20))
        sleep(1)
        try save(app, folder, "05-settings")
        app.staticTexts["Alerts"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["set-all"].waitForExistence(timeout: 20))
        sleep(1)
        try save(app, folder, "04-alerts")
        app.swipeUp()
        sleep(1)
        try save(app, folder, "04-alerts-scrolled")
    }

    /// The month table, plain and in Ramadan.
    func testMonth() throws {
        let (app, folder) = try launch()
        XCTAssertTrue(app.buttons["month"].waitForExistence(timeout: 20))
        app.buttons["month"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["month-2026-12-06"].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "08-month")
    }

    func testMonthInRamadan() throws {
        let (app, folder) = try launch("ramadan", ["MS_NOW": "2027-02-10T06:00:00+08:00", "TZ": "Asia/Kuala_Lumpur"])
        XCTAssertTrue(app.buttons["month"].waitForExistence(timeout: 20))
        app.buttons["month"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["month-2027-02-10"].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "09-month-ramadan")
    }

    /// The widgets at their real sizes (debug builds: MS_GALLERY).
    func testWidgetGallery() throws {
        let (app, folder) = try launch("today", ["MS_GALLERY": "1"])
        sleep(6)
        try save(app, folder, "10-widgets")
        app.swipeUp()
        sleep(1)
        try save(app, folder, "10-widgets-scrolled")
    }

    func testWidgetGalleryInRamadan() throws {
        let (app, folder) = try launch("ramadan", ["MS_NOW": "2027-02-10T06:00:00+08:00", "TZ": "Asia/Kuala_Lumpur", "MS_GALLERY": "1"])
        sleep(6)
        try save(app, folder, "11-widgets-ramadan")
        app.swipeUp()
        sleep(1)
        try save(app, folder, "11-widgets-ramadan-scrolled")
    }

    /// The tip screen, for the review screenshot of the in-app purchases. The tips only show with the StoreKit test file.
    func testSupport() throws {
        let (app, folder) = try launch("today", ["MS_TIPS_PREVIEW": "1"])
        openTab(app, "Settings")
        XCTAssertTrue(app.staticTexts["General"].waitForExistence(timeout: 20))
        app.staticTexts["General"].tap()
        XCTAssertTrue(app.staticTexts["About MuslimSalat"].waitForExistence(timeout: 20))
        app.staticTexts["About MuslimSalat"].tap()
        let support = app.descendants(matching: .any)["support"]
        XCTAssertTrue(support.waitForExistence(timeout: 20))
        support.tap()
        XCTAssertTrue(app.staticTexts["Your support is entirely optional. Every feature stays free whether or not you contribute."].waitForExistence(timeout: 20))
        sleep(2)
        try save(app, folder, "07-support")
    }

    /// iPad only. A screenshot from XCTest comes out sideways in landscape, so this only turns the iPad and waits;
    /// the picture is taken from outside with `simctl io screenshot` once the file "landscape-ready" appears.
    func testTodayLandscapeOnIPad() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad only") }
        let (app, folder) = try launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 20))
        sleep(4)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appendingPathComponent("landscape-ready"))
        sleep(25)
    }
}
