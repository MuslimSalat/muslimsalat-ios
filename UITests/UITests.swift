import XCTest

/// Runs the app on sample data (no network, no notifications, a fixed clock): 6 December 2026, 12:40 in London.
final class MuslimSalatUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ scene: String = "today", _ extra: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["MS_DEMO"] = scene
        app.launchEnvironment["MS_NOW"] = "2026-12-06T12:40:00Z"
        for (key, value) in extra { app.launchEnvironment[key] = value }
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTodayShowsTheNextPrayerAndTheMosqueMethod() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["next-name"].label, "Asr")
        XCTAssertTrue(app.staticTexts["countdown"].exists)
        XCTAssertTrue(app.buttons["times-line"].label.contains("Regent's Park Mosque"))
        XCTAssertTrue(app.otherElements["row-dhuhr"].exists || app.staticTexts["row-dhuhr"].exists || app.descendants(matching: .any)["row-dhuhr"].exists)
        screenshot(app, "today")
    }

    func testTodayAndMonthHaveAShareButtonAndTheMonthListsTheDays() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["share"].exists, "Share on Today")
        app.buttons["month"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["month-2026-12-06"].waitForExistence(timeout: 10), "today's row")
        XCTAssertTrue(app.buttons["share"].exists, "Share on Month")
        screenshot(app, "month")
    }

    func testQiblaTab() {
        let app = launch()
        app.tabBars.buttons["Qibla"].tap()
        XCTAssertTrue(app.staticTexts["qibla-status"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["qibla-status"].label.contains("119"))
        screenshot(app, "qibla")
    }

    func testSettingsOrderAndAlertsScreen() {
        let app = launch()
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Alerts"].waitForExistence(timeout: 20))
        for title in ["Location", "Calculation method", "Alerts", "Ramadan", "Display", "General"] {
            XCTAssertTrue(app.buttons[title].exists || app.staticTexts[title].exists, title)
        }
        app.staticTexts["Alerts"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["set-all"].waitForExistence(timeout: 10))
        screenshot(app, "alerts")
    }

    func testRamadanShowsTheStripAndSuhoorRow() {
        let app = launch("ramadan", ["MS_NOW": "2027-02-10T06:00:00+08:00"])
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["ramadan-chip"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["row-suhoor"].exists)
        screenshot(app, "ramadan")
    }

    func testOfflineStillShowsSavedTimes() {
        let app = launch("offline")
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["next-name"].label, "Asr")
        screenshot(app, "offline")
    }

    func testFirstRunOffersLocationOrSearch() {
        let app = launch("fresh")
        XCTAssertTrue(app.buttons["get-started"].waitForExistence(timeout: 10) || app.descendants(matching: .any)["use-location"].waitForExistence(timeout: 5))
        screenshot(app, "first-run")
    }

    func testRequiredUpdateIsShownAndDoesNotBlock() {
        let app = launch("today", ["MS_MINIMUM": "9.0.0", "MS_UPDATE": "9.0.0"])
        XCTAssertTrue(app.staticTexts["next-name"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Please update"].waitForExistence(timeout: 10) || app.buttons["Please update"].exists)
        app.tabBars.buttons["Qibla"].tap()
        XCTAssertTrue(app.staticTexts["qibla-status"].waitForExistence(timeout: 10))
    }
}
