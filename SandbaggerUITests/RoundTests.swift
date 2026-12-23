import XCTest

final class RoundTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testGroupRoundReachesLeaderboard() {
        let app = launch()
        app.buttons["Enter scores for my group"].tap()
        app.buttons["One more stroke for Michael Olivier"].tap()
        for hole in 2...9 { app.buttons["Save and go to hole \(hole)"].tap() }
        app.buttons["Save and review"].tap()
        XCTAssertTrue(app.staticTexts["Check your scores"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Michael Olivier, 37  (+1)"].exists)
        capture(app, "review")

        app.buttons["Submit final scores"].tap()
        app.alerts.buttons["Submit"].tap()
        XCTAssertTrue(app.staticTexts["All scores are in"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Leaders"].tap()
        XCTAssertTrue(app.staticTexts["Team matches"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Waiting for scores from Michael, Sarah, Carlos, and Megan"].exists)
        app.staticTexts["How the points were won"].firstMatch.tap()
        capture(app, "week")
        app.buttons["Season"].tap()
        capture(app, "season")
        app.buttons["Tournament"].tap()
        capture(app, "tournament")
    }

    /// Many players use the largest text sizes, so the key buttons must stay reachable.
    @MainActor func testLargeTextKeepsScoringUsable() {
        let app = launch("-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        capture(app, "large-home")
        app.buttons["Enter only my score"].tap()
        let plus = app.buttons["One more stroke for Michael Olivier"]
        XCTAssertTrue(plus.waitForExistence(timeout: 5))
        capture(app, "large-entry")
        XCTAssertTrue(plus.isHittable)
        XCTAssertTrue(app.buttons["Save and go to hole 2"].isHittable)
        app.buttons["Close"].tap()
        app.tabBars.buttons["Players"].tap()
        capture(app, "large-players")
    }

    @MainActor private func launch(_ extra: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + extra
        app.launch()
        return app
    }

    @MainActor private func capture(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
