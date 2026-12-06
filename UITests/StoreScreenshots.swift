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
        return (app, URL(fileURLWithPath: folder))
    }

    private func save(_ app: XCUIApplication, _ folder: URL, _ name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("\(name).png"))
    }

    func testQibla() throws {
        let (app, folder) = try launch("today", ["MS_HEADING": "119"])
        app.tabBars.buttons["Qibla"].tap()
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
        app.tabBars.buttons["Settings"].tap()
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
}
