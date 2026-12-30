import CoreLocation
import XCTest

final class RoundTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testGroupRoundReachesLeaderboard() {
        let app = launch("-skipSplash")
        capture(app, "home")
        XCTAssertEqual(app.tabBars.buttons.allElementsBoundByIndex.map(\.label), ["Home", "League", "Tournaments", "Settings", "Search"])
        XCTAssertFalse(app.buttons["On Your Own"].exists)
        XCTAssertFalse(app.staticTexts["Casual"].exists)
        app.buttons["Start Round, Week 4"].tap()
        // League matches are scored inside the League tab.
        XCTAssertTrue(app.buttons["My Whole Group"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["League"].isSelected)
        capture(app, "who")
        app.buttons["My Whole Group"].tap()
        // Opponents sit together, and nobody can go past double par.
        let plus = app.buttons["One more stroke for Michael Olivier"]
        XCTAssertTrue(plus.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["One more stroke for Carlos Rivera"].frame.minY, app.buttons["One more stroke for Sarah Chen"].frame.minY)
        for _ in 0..<4 { plus.tap() }
        XCTAssertFalse(plus.isEnabled)
        capture(app, "maximum")
        for _ in 0..<3 { app.buttons["One less stroke for Michael Olivier"].tap() }
        for hole in 2...3 { app.buttons["Go to Hole \(hole)"].tap() }

        // Going back must not lose a score that was already changed on this hole.
        app.buttons["One more stroke for Sarah Chen"].tap()
        capture(app, "buttons")
        XCTAssertLessThan(app.buttons["Back to Hole 2"].frame.maxX, app.buttons["Go to Hole 4"].frame.minX)
        XCTAssertTrue(app.staticTexts["Holes won 0, lost 2, tied 0"].exists || app.otherElements["Holes won 0, lost 2, tied 0"].exists)
        // Carlos gets a stroke on the three hardest holes: 2, 5 and 8. Megan gets one on 5.
        XCTAssertFalse(app.staticTexts["Carlos gets a stroke"].exists)
        app.buttons["Back to Hole 2"].tap()
        XCTAssertTrue(app.staticTexts["Carlos gets a stroke"].exists)
        XCTAssertFalse(app.staticTexts["Megan gets a stroke"].exists)
        app.buttons["Go to Hole 3"].tap()
        XCTAssertTrue(app.staticTexts["Sarah Chen, 5 strokes"].exists)

        // Looking at another tab leaves the hole as it was.
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Your profile"].waitForExistence(timeout: 5))
        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.staticTexts["Sarah Chen, 5 strokes"].waitForExistence(timeout: 5))
        for _ in 0..<3 where !app.buttons["View Scorecard"].isHittable { app.swipeUp() }
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(app.staticTexts["Aces vs. Fairway Finders"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "scorecard")
        app.buttons["Close"].tap()

        // Back returns to Home, and the match can be picked up again.
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "stop")
        app.buttons["Keep Scoring"].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Sarah Chen, 5 strokes"].exists)
        finishLater(app, "Back")
        let resume = app.buttons["Resume at Hole 3, Week 4"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        // The score changed on the hole on screen came back too.
        XCTAssertTrue(app.staticTexts["Sarah Chen, 5 strokes"].waitForExistence(timeout: 5))

        for hole in 4...5 { app.buttons["Go to Hole \(hole)"].tap() }
        XCTAssertTrue(app.staticTexts["Carlos gets a stroke"].exists && app.staticTexts["Megan gets a stroke"].exists)
        app.buttons["One less stroke for Michael Olivier"].tap()
        app.buttons["Go to Hole 6"].tap()
        for _ in 0..<2 { app.buttons["One more stroke for Carlos Rivera"].tap() }
        for hole in 7...9 { app.buttons["Go to Hole \(hole)"].tap() }
        for _ in 0..<3 where !app.buttons["View Scorecard"].isHittable { app.swipeUp() }
        app.buttons["View Scorecard"].tap()
        let michael = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Michael: hole 1, 5; hole 2, 5'")).firstMatch
        XCTAssertTrue(michael.waitForExistence(timeout: 5))
        XCTAssertTrue(michael.label.contains("hole 6, 4, won"))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "scorecard-full")
        app.buttons["Close"].tap()
        app.buttons["Review Scores"].tap()
        XCTAssertTrue(app.staticTexts["Check your scores"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Michael Olivier, 36  (E)"].exists)
        XCTAssertTrue(app.staticTexts["Sarah Chen, 35  (+1)"].exists)
        capture(app, "review")

        app.buttons["Submit final scores"].tap()
        app.alerts.buttons["Submit"].tap()
        // With the league match finished, the tournament moves up to be next.
        XCTAssertTrue(app.buttons["Start Round, Sandbagger Classic"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Start Round, Week 4"].exists)
        capture(app, "home-after-league")

        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.staticTexts["Match Results"].waitForExistence(timeout: 5))
        // The match card stays, now with the final result and the scorecard.
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Complete'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Resume Scoring, Week 4"].exists)
        capture(app, "match-complete")
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(michael.waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(michael.waitForNonExistence(timeout: 5))
        // Tapping the match in the results explains the points.
        let result = row(app, "WEEK 4 \u{2022} Front 9")
        for _ in 0..<4 where !result.isHittable { app.swipeUp() }
        result.tap()
        let points = app.staticTexts["Carlos won 3 holes and Michael won 1. 1 point."]
        XCTAssertTrue(points.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "week")
        app.buttons["Close"].tap()
        XCTAssertTrue(points.waitForNonExistence(timeout: 5))
        for _ in 0..<6 where !app.buttons["Standings"].isHittable { app.swipeDown() }
        app.buttons["Standings"].tap()
        XCTAssertTrue(app.staticTexts["Aces"].exists || app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Aces'")).count > 0)
        capture(app, "standings")
        app.tabBars.buttons["Tournaments"].tap()
        capture(app, "tournament")
    }

    @MainActor func testSettingsAndSearch() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Your profile"].waitForExistence(timeout: 5))
        capture(app, "settings")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Michael Olivier'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Recent rounds"].waitForExistence(timeout: 5))

        // Search slides the tabs aside to make room for the field. The page behind stays as it was.
        app.tabBars.buttons["League"].tap()
        app.buttons["Standings"].tap()
        let standings = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Through Week 4'")).firstMatch
        XCTAssertTrue(standings.waitForExistence(timeout: 5))
        let before = standings.frame
        app.tabBars.buttons["Search"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1) // let the slide finish for the screenshot
        capture(app, "search-open")
        app.buttons["Close search"].tap()
        XCTAssertTrue(standings.waitForExistence(timeout: 5))
        XCTAssertEqual(standings.frame, before)
        XCTAssertTrue(app.tabBars.buttons["League"].isSelected)
        capture(app, "search-closed")

        // Suggestions follow each letter.
        openSearch(app)
        capture(app, "search-typing")
        let carlos = app.buttons["Carlos Rivera, Fairway Finders"], cole = app.buttons["Cole Bennett, Tin Cup"]
        XCTAssertFalse(app.staticTexts["Suggestions"].exists)
        field.typeText("c")
        XCTAssertTrue(app.staticTexts["Suggestions"].waitForExistence(timeout: 5))
        XCTAssertTrue(carlos.exists && cole.exists)
        Thread.sleep(forTimeInterval: 1) // let the drawer finish sliding for the screenshot
        capture(app, "search-c")
        field.typeText("a")
        XCTAssertTrue(cole.waitForNonExistence(timeout: 5))
        capture(app, "search-ca")
        carlos.tap()
        XCTAssertTrue(app.staticTexts["Recent rounds"].waitForExistence(timeout: 5))
        capture(app, "player")
        app.buttons["Done"].tap()
        XCTAssertTrue(carlos.waitForExistence(timeout: 5))
        capture(app, "search-back")

        // The X returns to the page, and the next search starts empty.
        app.buttons["Close"].tap()
        XCTAssertTrue(standings.waitForExistence(timeout: 5))
        openSearch(app)
        XCTAssertFalse(app.staticTexts["Suggestions"].exists)
        field.typeText("zz")
        XCTAssertTrue(app.staticTexts["Nothing matches \u{201C}zz\u{201D}."].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(standings.waitForExistence(timeout: 5))
        openSearch(app)
        field.typeText("classic")
        XCTAssertTrue(app.buttons["Sandbagger Classic, Tournament"].waitForExistence(timeout: 5))
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 7) + "kids")
        app.buttons["Fore the Kids, Fundraiser Tournament"].tap()
        XCTAssertTrue(app.staticTexts["The Fairway Four"].waitForExistence(timeout: 5))
    }

    @MainActor func testCasualRoundCanBeResumedAndFinished() {
        let app = launch("-skipSplash", "-casualPlay")
        openPlay(app)
        XCTAssertTrue(app.staticTexts["Select Course"].exists)
        let rows = app.buttons.matching(NSPredicate(format: "label ENDSWITH ' mi'"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(rows.element(boundBy: 0).label, "Oakmont Valley GC, Denver, CO, 2.3 mi")
        capture(app, "drawer")

        // Favorites, through the dropdown.
        app.buttons["Add Pinehurst Links to favorites"].tap()
        app.buttons["Show Nearby courses"].tap()
        XCTAssertTrue(app.buttons["Recent"].waitForExistence(timeout: 5))
        capture(app, "dropdown")
        app.buttons["Favorites"].tap()
        XCTAssertTrue(app.buttons["Show Favorites courses"].waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 1)

        // Search looks past the chosen list.
        let search = app.textFields["Search for a course..."]
        search.tap()
        search.typeText("golden")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Foothills Ridge GC'")).firstMatch.waitForExistence(timeout: 5))
        capture(app, "search")
        app.buttons["Clear search"].tap()

        // The X closes the drawer without starting anything.
        app.buttons["Close"].tap()
        let friends = app.buttons["With Friends, Keep everyone's score and play a game"]
        XCTAssertTrue(friends.waitForExistence(timeout: 5))
        friends.tap()
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10))
        rows.element(boundBy: 0).tap()

        // Games open up as golfers are added.
        let start = app.buttons["Start Round"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertFalse(start.isEnabled)
        add("Bob", to: app)
        add("Sue", to: app)
        app.swipeUp()
        app.buttons["Other Games"].tap()
        app.swipeUp()
        XCTAssertFalse(app.buttons["Wolf, Pick a partner or go it alone, Needs 4 players"].isEnabled)
        capture(app, "games-three")
        app.buttons["Skins, Win a hole outright to win a skin"].tap()
        capture(app, "games-picked")
        start.tap()
        capture(app, "game-entry")
        app.buttons["One more stroke for Bob"].tap()
        app.buttons["Go to Hole 2"].tap()
        app.buttons["Close"].tap()

        app.tabBars.buttons["Home"].tap()
        let resume = app.buttons["Resume at Hole 2, Skins"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        capture(app, "home-resume")
        resume.tap()
        for hole in 3...18 { app.buttons["Go to Hole \(hole)"].tap() }
        app.buttons["Review Scores"].tap()
        app.buttons["Submit final scores"].tap()
        app.alerts.buttons["Submit"].tap()
        XCTAssertTrue(app.staticTexts["Round finished"].waitForExistence(timeout: 5))
        capture(app, "casual-finished")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["On Your Own"].waitForExistence(timeout: 5))
    }

    @MainActor func testSwitchingDemoProfiles() {
        let app = launch("-skipSplash")
        let week = app.buttons["Start Round, Week 4"], classic = row(app, "Sandbagger Classic")
        XCTAssertTrue(week.waitForExistence(timeout: 5) && classic.exists)

        // Leave a round half finished, to check that nobody else sees it.
        classic.tap()
        app.buttons["Start Round, Sandbagger Classic"].tap()
        XCTAssertTrue(app.buttons["Go to Hole 2"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7) // a tap is lost while the screen is still sliding in
        app.buttons["Go to Hole 2"].tap()
        XCTAssertTrue(app.buttons["Go to Hole 3"].waitForExistence(timeout: 5))
        finishLater(app, "Close")
        let resume = app.buttons["Resume at Hole 2, Sandbagger Classic"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()

        switchProfile(app, from: "Michael", to: "Tom Bradley", shot: "profiles")
        XCTAssertTrue(week.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Birdie Hunters vs. Mulligan Crew"].exists)
        XCTAssertFalse(classic.exists || resume.exists)
        XCTAssertTrue(app.buttons["OK, Got It"].exists) // a score in Tom's match was changed
        capture(app, "home-league-only")
        app.tabBars.buttons["Tournaments"].tap()
        XCTAssertTrue(app.staticTexts["You're not in any tournaments yet"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Home"].tap()

        switchProfile(app, from: "Tom", to: "Walt Hayes")
        XCTAssertTrue(app.buttons["Start Round, Sandbagger Classic"].waitForExistence(timeout: 5))
        XCTAssertFalse(week.exists)
        XCTAssertFalse(app.buttons["See Local Leagues"].exists)
        capture(app, "home-tournament-only")
        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.staticTexts["You're not in a league yet"].waitForExistence(timeout: 5))
        capture(app, "league-none")
        app.tabBars.buttons["Home"].tap()

        switchProfile(app, from: "Walt", to: "Michael Olivier")
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        app.buttons["changeProfile"].tap()
        app.buttons["Start Michael Over"].tap()
        app.alerts.buttons["Start Over"].tap()
        XCTAssertTrue(classic.waitForExistence(timeout: 5))
        XCTAssertFalse(resume.exists)
    }

    @MainActor func testOwnTeamIsWarnedAboutMissingScores() {
        for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXL"] {
            let app = launch("-skipSplash", "-UIPreferredContentSizeCategoryName", size)
            app.tabBars.buttons["League"].tap()
            app.buttons["Results"].tap()
            let match = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Fairway Finders' AND label CONTAINS 'No scores submitted yet'")).firstMatch
            XCTAssertTrue(match.waitForExistence(timeout: 5))
            for _ in 0..<5 where !match.isHittable { app.swipeUp() }
            capture(app, "warning-results-\(size.count)")
            for _ in 0..<5 where !app.buttons["Standings"].isHittable { app.swipeDown() }
            app.buttons["Standings"].tap()
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Week 4 scores missing'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            for _ in 0..<8 where !row.isHittable { app.swipeUp() }
            app.swipeUp()
            capture(app, "warning-standings-\(size.count)")
        }
    }

    @MainActor func testNetTournament() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["Tournaments"].tap()
        XCTAssertTrue(app.buttons["Start Round, Sandbagger Classic"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Gross"].exists)
        capture(app, "net-round")
        app.buttons["Leaderboard"].tap()
        let leader = app.buttons.matching(NSPredicate(format: "label CONTAINS ' handicap' AND label ENDSWITH ' net'")).firstMatch
        XCTAssertTrue(leader.waitForExistence(timeout: 5))
        capture(app, "net-leaders")
        leader.tap()
        XCTAssertTrue(app.staticTexts["Scorecard"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "net-golfer")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Players"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        app.buttons["Players"].tap()
        XCTAssertTrue(app.staticTexts["15 Players"].waitForExistence(timeout: 5))
        capture(app, "net-players")
        for _ in 0..<6 where !app.buttons["Contact Director"].isHittable { app.swipeUp() }
        app.buttons["Contact Director"].tap()
        XCTAssertTrue(app.staticTexts["Your message goes to Maria Santos, the tournament director, by text message."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Schedule a makeup"].exists)
    }

    @MainActor func testFundraiserTeamRound() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["Tournaments"].tap()
        app.buttons["Next tournament"].tap()
        let start = app.buttons["Start Round, Fore the Kids"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        capture(app, "team-round")
        start.tap()
        XCTAssertTrue(app.buttons["Go to Hole 2"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        app.buttons["One less stroke for Michael Olivier"].tap()
        capture(app, "team-entry")
        for hole in 2...18 { app.buttons["Go to Hole \(hole)"].tap() }
        app.buttons["Review Scores"].tap()
        XCTAssertTrue(app.staticTexts["Check your scores"].waitForExistence(timeout: 5))
        capture(app, "team-review")
        app.buttons["Submit final scores"].tap()
        app.alerts.buttons["Submit"].tap()
        let card = app.buttons["View Scorecard"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "team-done")
        app.buttons["Leaderboard"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The Fairway Four'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        capture(app, "team-leaders")
        row.tap()
        XCTAssertTrue(app.staticTexts["Scorecard"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "team-sheet")
        app.swipeUp()
        capture(app, "team-sheet-2")
        app.buttons["Close"].tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Players"].tap()
        XCTAssertTrue(app.staticTexts["Your team"].waitForExistence(timeout: 5))
        capture(app, "team-players")
        for _ in 0..<8 where !app.buttons["Tournament Rules"].isHittable { app.swipeUp() }
        app.buttons["Tournament Rules"].tap()
        XCTAssertTrue(app.staticTexts["How the fundraiser works"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "team-rules")
    }

    @MainActor func testLargeTextKeepsTournamentsUsable() {
        let app = launch("-skipSplash", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        app.tabBars.buttons["Tournaments"].tap()
        let next = app.buttons["Next tournament"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        for _ in 0..<4 where !next.isHittable { app.swipeUp() }
        next.tap()
        capture(app, "large-team")
        let start = app.buttons["Start Round, Fore the Kids"]
        for _ in 0..<8 where !start.isHittable { app.swipeUp() }
        capture(app, "large-team-2")
        XCTAssertTrue(start.isHittable)
        for _ in 0..<10 where !app.buttons["Leaderboard"].isHittable { app.swipeDown() }
        app.buttons["Leaderboard"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Sand Trap Cafe'")).firstMatch
        for _ in 0..<8 where !row.isHittable { app.swipeUp() }
        capture(app, "large-team-leaders")
        row.tap()
        XCTAssertTrue(app.staticTexts["Scorecard"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-team-sheet")
        app.swipeUp()
        capture(app, "large-team-sheet-2")
    }

    /// Leaves a round that has scores, keeping them.
    @MainActor private func finishLater(_ app: XCUIApplication, _ button: String) {
        app.buttons[button].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7) // let the drawer finish opening
        app.buttons["Finish Later"].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForNonExistence(timeout: 5))
    }

    @MainActor func testStartingAndDeletingFromTheLeagueTab() {
        let app = launch("-skipSplash", "-demoProfile", "leagueOnly")
        app.tabBars.buttons["League"].tap()
        let start = app.buttons["Start Round, Week 4"]
        XCTAssertTrue(start.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertFalse(app.buttons["Manage League"].exists) // Tom only plays
        capture(app, "league-start")
        start.tap()
        app.buttons["Only Me"].tap()

        // Nothing entered yet, so there is nothing to ask about.
        let next = app.buttons["Go to Hole 2"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        app.buttons["Back"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["League"].isSelected)

        start.tap()
        app.buttons["Only Me"].tap()
        next.tap()
        finishLater(app, "Back")
        let resume = app.buttons["Resume Scoring, Week 4"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["League"].isSelected)
        resume.tap()
        XCTAssertTrue(app.buttons["Back to Hole 1"].waitForExistence(timeout: 5))
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Delete These Scores"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Delete These Scores"].tap()
        XCTAssertTrue(app.alerts.buttons["Delete"].waitForExistence(timeout: 5))
        capture(app, "stop-delete")
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
    }

    @MainActor func testDirectingALeague() {
        let app = launch("-skipSplash", "-demoProfile", "director")
        let manage = app.buttons["Manage League"]
        XCTAssertTrue(manage.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Start Round, Week 4"].exists || app.buttons["See Local Leagues"].exists)
        capture(app, "home-director")
        manage.tap()
        XCTAssertTrue(app.tabBars.buttons["League"].isSelected)
        XCTAssertTrue(row(app, "Scores This Week").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "manage")
        row(app, "Scores This Week").tap()
        XCTAssertTrue(app.staticTexts["Kelly Watts, No scores yet"].waitForExistence(timeout: 5)
            || app.otherElements["Kelly Watts, No scores yet"].exists)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "manage-scores")
        app.navigationBars.buttons.firstMatch.tap()

        row(app, "Join Requests").tap()
        app.buttons["Add to League, Nina Patel"].tap()
        XCTAssertTrue(app.buttons["Undo, Nina Patel"].waitForExistence(timeout: 5))
        app.buttons["Decline, Greg Holt"].tap()
        XCTAssertTrue(app.buttons["Undo, Greg Holt"].waitForExistence(timeout: 5))
        capture(app, "manage-requests")
        app.buttons["Undo, Greg Holt"].tap()
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.buttons["Join Requests, 1 waiting for your answer"].waitForExistence(timeout: 5))
        app.buttons["Golfers, 19 in the league"].tap()
        XCTAssertTrue(app.staticTexts["Aces"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "manage-golfers")
        row(app, "Michael Olivier").tap()
        XCTAssertTrue(app.staticTexts["Recent rounds"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Pat Morgan, League director"].waitForExistence(timeout: 5))
        capture(app, "settings-director")
    }

    @MainActor func testDirectingATournament() {
        let app = launch("-skipSplash", "-demoProfile", "tournamentDirector")
        let shelter = row(app, "Swing for Shelter")
        XCTAssertTrue(shelter.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["See Local Leagues"].exists || app.buttons["Manage League"].exists)
        capture(app, "td-home")
        shelter.tap()
        XCTAssertTrue(app.buttons["Manage"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Your Team"].exists || app.buttons["Contact Director"].exists)
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-manage")

        // Players: one from the app, and one typed in.
        row(app, "Players").tap()
        app.buttons["Add From Sandbagger"].tap()
        let dana = row(app, "Dana Cole")
        XCTAssertTrue(dana.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        dana.tap()
        XCTAssertTrue(app.buttons["Dana Cole, Added"].waitForExistence(timeout: 5))
        capture(app, "td-add")
        goBack(app)
        app.buttons["Add Someone New"].tap()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Lou Grant\n")
        capture(app, "td-new")
        app.buttons["Add Player"].tap()
        XCTAssertTrue(app.buttons["Lou Grant, No team yet, owes $100"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-players")
        goBack(app)

        // Teams: everyone without one goes on a new team.
        XCTAssertTrue(row(app, "Teams").waitForExistence(timeout: 5))
        row(app, "Teams").tap()
        XCTAssertTrue(app.buttons["New Team"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-teams")
        app.buttons["New Team"].tap()
        let teamName = app.textFields["Team name"]
        XCTAssertTrue(teamName.waitForExistence(timeout: 5))
        teamName.tap()
        teamName.typeText("Newcomers\n")
        for golfer in ["Cole Bennett", "Sienna Flores", "Dana Cole", "Lou Grant"] {
            if row(app, golfer).frame.midY > app.tabBars.firstMatch.frame.minY - 20 { app.swipeUp(velocity: .slow) }
            row(app, golfer).tap()
        }
        capture(app, "td-team")
        if !app.buttons["Save Team"].isHittable { app.swipeUp() }
        app.buttons["Save Team"].tap()
        XCTAssertTrue(app.buttons["Newcomers, Cole, Sienna, Dana, and Lou, 4 of 4 players"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Needs a Team (1)"].exists)
        goBack(app)

        // Payments: one check for three teammates, then a refund for someone who leaves.
        XCTAssertTrue(row(app, "Payments").waitForExistence(timeout: 5))
        row(app, "Payments").tap()
        XCTAssertTrue(app.buttons["Lou Grant, Newcomers, $100"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-payments")
        app.buttons["Lou Grant, Newcomers, $100"].tap()
        XCTAssertTrue(app.buttons["3 teammates, $300"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Record $100"].isEnabled)
        app.buttons["3 teammates, $300"].tap()
        app.buttons["Check"].tap()
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-record")
        app.buttons["Record $300"].tap()
        XCTAssertTrue(app.staticTexts["Payment History"].waitForExistence(timeout: 5))
        for _ in 0..<3 where !app.buttons["Take Out of Tournament"].isHittable { app.swipeUp() }
        capture(app, "td-paid")
        app.buttons["Take Out of Tournament"].tap()
        app.alerts.buttons["Take Out"].tap()
        XCTAssertTrue(app.buttons["Record a Refund"].waitForExistence(timeout: 5))
        goBack(app)
        XCTAssertTrue(app.staticTexts["Refunds to Give (1)"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7)
        capture(app, "td-refunds")
        row(app, "Lou Grant").tap()
        app.buttons["Record a Refund"].tap()
        app.alerts.buttons["Record Refund"].tap()
        XCTAssertTrue(app.buttons["Record a Refund"].waitForNonExistence(timeout: 5))
        capture(app, "td-refunded")
        goBack(app)
        XCTAssertTrue(app.staticTexts["Still to Pay (2)"].waitForExistence(timeout: 5))
        goBack(app)

        // Today's tournament has its scores in, so only payments are open.
        app.buttons["Previous tournament"].tap()
        XCTAssertTrue(app.staticTexts["Fore the Kids"].waitForExistence(timeout: 5))
        capture(app, "td-locked")
        row(app, "Teams").tap()
        XCTAssertTrue(app.staticTexts["The Fairway Four, Michael, Sarah, James, and Lisa, 4 of 4 players"].waitForExistence(timeout: 5)
            || app.otherElements["The Fairway Four, Michael, Sarah, James, and Lisa, 4 of 4 players"].exists)
        XCTAssertFalse(app.buttons["New Team"].exists)
    }

    @MainActor func testLargeTextKeepsDirectingATournamentUsable() {
        let app = launch("-skipSplash", "-demoProfile", "tournamentDirector", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        func reach(_ element: XCUIElement) {
            _ = element.waitForExistence(timeout: 3) // some rows exist only once scrolled to
            // Rows can be hidden behind the tab bar and still count as hittable.
            func isClear() -> Bool { element.exists && element.isHittable && element.frame.midY < app.tabBars.firstMatch.frame.minY - 20 }
            for _ in 0..<8 where !isClear() { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(isClear())
        }
        reach(row(app, "Swing for Shelter"))
        capture(app, "large-td-home")
        row(app, "Swing for Shelter").tap()
        reach(row(app, "Payments"))
        capture(app, "large-td-manage")
        row(app, "Payments").tap()
        let sean = row(app, "Sean Walsh")
        reach(sean)
        capture(app, "large-td-payments")
        sean.tap()
        reach(app.buttons["Check"])
        app.buttons["Check"].tap()
        reach(app.buttons["Record $100"])
        capture(app, "large-td-record")
        app.buttons["Record $100"].tap()
        XCTAssertTrue(app.staticTexts["Payment History"].waitForExistence(timeout: 5))
        goBack(app)
        goBack(app)
        XCTAssertTrue(row(app, "Teams").waitForExistence(timeout: 5))
        for _ in 0..<4 where !row(app, "Teams").isHittable { app.swipeDown() }
        row(app, "Teams").tap()
        reach(row(app, "Bogey Bunch"))
        row(app, "Bogey Bunch").tap()
        reach(row(app, "Cole Bennett"))
        row(app, "Cole Bennett").tap()
        capture(app, "large-td-team")
        reach(app.buttons["Save Team"])
    }

    /// Waits for the page to finish sliding, or the next tap is lost.
    @MainActor private func goBack(_ app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    @MainActor func testNamingASubstitute() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["League"].tap()
        app.buttons["Manage League"].tap()
        app.buttons["Substitutes, None this week"].tap()
        XCTAssertTrue(row(app, "Sarah Chen").waitForExistence(timeout: 5))
        XCTAssertFalse(row(app, "Tom Bradley").exists) // already has scores
        Thread.sleep(forTimeInterval: 1)
        capture(app, "substitutes")
        row(app, "Sarah Chen").tap()
        XCTAssertTrue(row(app, "Dana Cole").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "substitute-pick")
        row(app, "Dana Cole").tap()
        XCTAssertTrue(app.buttons["Put Sarah Back In"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "substitute-in")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Substitutes, 1 filling in this week"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()

        app.buttons["Start Round, Week 4"].tap()
        XCTAssertTrue(app.staticTexts["Michael, Dana, Carlos, and Megan"].waitForExistence(timeout: 5))
        app.buttons["My Whole Group"].tap()
        XCTAssertTrue(app.buttons["One more stroke for Dana Cole"].waitForExistence(timeout: 5))
        app.buttons["Go to Hole 2"].tap()
        capture(app, "substitute-scoring")
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(app.staticTexts["Aces vs. Fairway Finders"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "substitute-scorecard")
        app.buttons["Close"].tap()
        finishLater(app, "Back")

        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Live'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You're keeping score"].exists)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "match-live")
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForNonExistence(timeout: 5))

        // The place can't change hands once there are scores.
        app.buttons["Manage League"].tap()
        app.buttons["Substitutes, 1 filling in this week"].tap()
        XCTAssertTrue(app.staticTexts["Tap a golfer who can't play this week."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Put Sarah Back In"].exists)
    }

    @MainActor func testLargeTextKeepsSubstitutesUsable() {
        let app = launch("-skipSplash", "-demoProfile", "director", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        app.buttons["Manage League"].tap()
        let open = app.buttons["Substitutes, None this week"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        for _ in 0..<3 where !open.isHittable { app.swipeUp() }
        open.tap()
        XCTAssertTrue(row(app, "Kelly Watts").waitForExistence(timeout: 5))
        for _ in 0..<3 where !row(app, "Kelly Watts").isHittable { app.swipeUp() }
        row(app, "Kelly Watts").tap()
        XCTAssertTrue(row(app, "Dana Cole").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-substitute-pick")
        for _ in 0..<3 where !row(app, "Dana Cole").isHittable { app.swipeUp() }
        row(app, "Dana Cole").tap()
        XCTAssertTrue(app.buttons["Put Kelly Back In"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-substitute-in")
    }

    @MainActor func testCorrectingAScore() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["League"].tap()
        app.buttons["Manage League"].tap()
        app.buttons["Correct a Score, Fix a score that was already submitted"].tap()
        XCTAssertTrue(app.buttons["Previous week"].waitForExistence(timeout: 5))
        XCTAssertFalse(row(app, "Michael Olivier").exists) // this week isn't submitted yet
        app.buttons["Previous week"].tap()
        XCTAssertTrue(row(app, "Michael Olivier").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "correct-pick")
        row(app, "Michael Olivier").tap()
        let hole = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hole 1: '")).firstMatch
        XCTAssertTrue(hole.waitForExistence(timeout: 5))
        hole.tap()
        app.buttons["One more stroke for Michael Olivier"].tap()
        XCTAssertFalse(app.buttons["Change Score"].isEnabled) // needs a reason
        for _ in 0..<3 where !app.buttons["Penalty strokes missed"].isHittable { app.swipeUp() }
        app.buttons["Penalty strokes missed"].tap()
        for _ in 0..<3 where !app.buttons["Change Score"].isHittable { app.swipeUp() }
        capture(app, "correct-hole")
        app.buttons["Change Score"].tap()
        XCTAssertTrue(app.alerts.buttons["Change Score"].waitForExistence(timeout: 5))
        capture(app, "correct-confirm")
        app.alerts.buttons["Change Score"].tap()
        XCTAssertTrue(app.staticTexts["Changes so far"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "correct-done")

        // Both teams are told on Home, until they have read it.
        app.tabBars.buttons["Home"].tap()
        XCTAssertTrue(app.buttons["OK, Got It"].waitForExistence(timeout: 5))
        capture(app, "correct-notice")
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(app.staticTexts["* Changed by the league director"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "correct-scorecard")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["OK, Got It"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        app.buttons["OK, Got It"].tap()
        XCTAssertTrue(app.buttons["OK, Got It"].waitForNonExistence(timeout: 5))
    }

    /// Someone who isn't in the match can still see that it was adjusted, and why.
    @MainActor func testEveryoneSeesAnAdjustedMatch() {
        let app = launch("-skipSplash")
        XCTAssertTrue(app.buttons["Start Round, Week 4"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["OK, Got It"].exists) // not Michael's match
        app.tabBars.buttons["League"].tap()
        app.buttons["Results"].tap()
        app.buttons["Previous week"].tap()
        let changed = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Score adjusted'")).firstMatch
        XCTAssertTrue(changed.waitForExistence(timeout: 5))
        for _ in 0..<3 where !changed.isHittable { app.swipeUp() }
        changed.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'changed James Park'")).firstMatch.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "adjusted-match")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForNonExistence(timeout: 5))
        for _ in 0..<8 where !app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Adjusted, was'")).firstMatch.isHittable { app.swipeUp() }
        capture(app, "adjusted-leaders")
        for _ in 0..<8 where !app.buttons["Standings"].isHittable { app.swipeDown() }
        app.buttons["Standings"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Week 3 score change'")).firstMatch.waitForExistence(timeout: 5))
        capture(app, "adjusted-standings")
    }

    @MainActor func testLargeTextKeepsCorrectionsUsable() {
        let app = launch("-skipSplash", "-demoProfile", "director", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        app.buttons["Manage League"].tap()
        let open = app.buttons["Correct a Score, Fix a score that was already submitted"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        for _ in 0..<3 where !open.isHittable { app.swipeUp() }
        open.tap()
        XCTAssertTrue(row(app, "Tom Bradley").waitForExistence(timeout: 5))
        for _ in 0..<5 where !row(app, "Tom Bradley").isHittable { app.swipeUp() }
        row(app, "Tom Bradley").tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hole 1: '")).firstMatch.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hole 1: '")).firstMatch.tap()
        let more = app.buttons["One more stroke for Tom Bradley"]
        for _ in 0..<6 where !more.isHittable { app.swipeUp() }
        more.tap()
        capture(app, "large-correct")
        for _ in 0..<5 where !app.buttons["Rules decision"].isHittable { app.swipeUp() }
        app.buttons["Rules decision"].tap()
        for _ in 0..<5 where !app.buttons["Change Score"].isHittable { app.swipeUp() }
        capture(app, "large-correct-2")
        XCTAssertTrue(app.buttons["Change Score"].isEnabled)
    }

    /// Michael plays and directs, so the League tab has both.
    @MainActor func testPlayingAndDirecting() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.buttons["Manage League"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Start Round, Week 4"].exists)
        capture(app, "league-both")
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Player and Director'")).firstMatch.waitForExistence(timeout: 5)
            || app.otherElements.matching(NSPredicate(format: "label CONTAINS 'Player and Director'")).firstMatch.exists)
        capture(app, "settings-both")
    }

    @MainActor func testYourTeamAndItsSheets() {
        let app = launch("-skipSplash")
        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.staticTexts["Sandbagger League"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Current Standing'")).firstMatch.exists)
        capture(app, "team")
        // The rained out match can be read about, and starts a message to the director.
        let makeup = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Reschedule'")).firstMatch
        show(app, makeup)
        makeup.tap()
        XCTAssertTrue(app.buttons["Message Pat Morgan"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "makeup")
        app.buttons["Message Pat Morgan"].tap()
        XCTAssertTrue(app.buttons["Send"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "contact-makeup")
        close(app)

        // Results newest first, then every score by both golfers.
        let match = row(app, "WEEK 3 \u{2022} Front 9"), older = row(app, "WEEK 2 \u{2022} Front 9"), score = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Michael Olivier, Week 3'")).firstMatch
        show(app, match)
        XCTAssertLessThan(match.frame.minY, older.frame.minY)
        capture(app, "team-2")
        match.tap()
        XCTAssertTrue(app.staticTexts["How the points were won"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "match-sheet")
        close(app)
        show(app, score)
        capture(app, "team-3")
        score.tap()
        XCTAssertTrue(app.staticTexts["Hole by Hole"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Aces"].exists)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "golfer-sheet")
        app.swipeUp()
        capture(app, "golfer-sheet-2")
        close(app)

        // Weeks still to come show the match and nothing else.
        for _ in 0..<8 where !app.buttons["Next week"].isHittable { app.swipeDown() }
        app.buttons["Next week"].tap()
        XCTAssertTrue(app.staticTexts["You can enter scores on the day of the round"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Start Round, Week 5"].isEnabled)
        XCTAssertFalse(app.staticTexts["Match Results"].exists || app.staticTexts["Individual Results"].exists)
        capture(app, "team-future")
        for _ in 0..<2 { app.buttons["Next week"].tap() }
        XCTAssertFalse(app.buttons["Next week"].isEnabled)
        for _ in 0..<6 { app.buttons["Previous week"].tap() }
        XCTAssertFalse(app.buttons["Previous week"].isEnabled)
        XCTAssertFalse(app.buttons["Start Round, Week 1"].exists) // rained out
        capture(app, "team-week1")
    }

    @MainActor func testResultsStandingsRulesAndContact() {
        let app = launch("-skipSplash", "-demoProfile", "leagueOnly")
        app.tabBars.buttons["League"].tap()
        app.buttons["Results"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'No scores submitted yet'")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["Previous week"].tap()
        capture(app, "results")
        let winner = row(app, "T1")
        show(app, winner)
        capture(app, "results-2")
        winner.tap()
        XCTAssertTrue(app.staticTexts["Hole by Hole"].waitForExistence(timeout: 5))
        close(app)
        for _ in 0..<8 where !app.buttons["Next week"].isHittable { app.swipeDown() }
        for _ in 0..<2 { app.buttons["Next week"].tap() }
        XCTAssertTrue(app.staticTexts["Matches"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Individual Results"].exists)
        capture(app, "results-future")

        app.buttons["Standings"].tap()
        let aces = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Aces'")).firstMatch
        XCTAssertTrue(aces.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next week"].exists)
        aces.tap()
        XCTAssertTrue(app.staticTexts["Every Week"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "team-sheet")
        close(app)

        show(app, app.buttons["League Rules"])
        capture(app, "standings-end")
        app.buttons["League Rules"].tap()
        XCTAssertTrue(app.staticTexts["Local Rules"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "league-rules")
        let link = app.descendants(matching: .any)["USGA Rules of Golf"].firstMatch
        for _ in 0..<4 where !link.isHittable { app.swipeUp() }
        XCTAssertTrue(link.isHittable)
        capture(app, "league-rules-2")
        close(app)

        // Picking a subject starts the message. Words the golfer added are kept.
        app.buttons["Contact League"].tap()
        let score = app.buttons["Update a score"], message = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch // a text field or view
        XCTAssertTrue(score.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Send"].exists)
        score.tap()
        XCTAssertTrue(message.waitForExistence(timeout: 5))
        XCTAssertTrue((message.value as? String ?? "").hasPrefix("Hi Pat, this is Tom Bradley. A score needs to be updated."))
        app.buttons["Something else"].tap()
        XCTAssertFalse((message.value as? String ?? "").contains("A score needs"))
        message.tap()
        Thread.sleep(forTimeInterval: 1)
        app.typeText("Thanks")
        XCTAssertTrue((message.value as? String ?? "").hasSuffix("Tom Bradley. Thanks"))
        capture(app, "contact")
        app.buttons["Report a conflict"].tap()
        XCTAssertTrue((message.value as? String ?? "").contains("Thanks"))
        for _ in 0..<3 where !app.buttons["Send"].isHittable { app.swipeUp() }
        app.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts["The finished app will send it to Pat Morgan by text message. This is a demo, so nothing was sent."].waitForExistence(timeout: 5))
        capture(app, "contact-sent")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))
    }

    /// Pat directs without playing: no team of their own, and nobody else to write to.
    @MainActor func testLargeTextKeepsLeagueUsable() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        let app = launch("-skipSplash", "-demoProfile", "director", large[0], large[1])
        app.tabBars.buttons["League"].tap()
        XCTAssertTrue(app.buttons["Results"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Your Team"].exists)
        app.buttons["Previous week"].tap()
        capture(app, "large-results")
        app.swipeUp()
        capture(app, "large-results-2")
        show(app, app.buttons["League Rules"], swipes: 25)
        XCTAssertFalse(app.buttons["Contact League"].exists)
        capture(app, "large-results-end")
        app.terminate()

        let mine = launch("-skipSplash", large[0], large[1])
        mine.tabBars.buttons["League"].tap()
        XCTAssertTrue(mine.buttons["Standings"].waitForExistence(timeout: 5))
        mine.swipeUp()
        capture(mine, "large-team")
        let match = row(mine, "WEEK 3 \u{2022} Front 9")
        show(mine, match)
        capture(mine, "large-team-2")
        match.tap()
        XCTAssertTrue(mine.staticTexts["How the points were won"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(mine, "large-match-sheet")
        close(mine)
        for _ in 0..<12 where !mine.buttons["Standings"].isHittable { mine.swipeDown() }
        mine.buttons["Standings"].tap()
        capture(mine, "large-standings")
        let aces = mine.buttons.matching(NSPredicate(format: "label CONTAINS 'Aces'")).firstMatch
        show(mine, aces)
        aces.tap()
        XCTAssertTrue(mine.staticTexts["Every Week"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(mine, "large-team-sheet")
    }

    /// Scrolls until something is clear of the tab bar.
    @MainActor private func show(_ app: XCUIApplication, _ element: XCUIElement, swipes: Int = 8) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        for _ in 0..<swipes where !element.isHittable || element.frame.maxY > app.frame.height * 0.86 { app.swipeUp(velocity: .slow) }
    }

    @MainActor private func close(_ app: XCUIApplication) {
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForNonExistence(timeout: 5))
    }

    @MainActor func testUpcomingEvents() {
        let app = launch("-skipSplash", "-demoProfile", "leagueOnly")
        XCTAssertTrue(app.buttons["Start Round, Week 4"].waitForExistence(timeout: 5))
        app.buttons["View All"].tap()
        XCTAssertTrue(row(app, "Week 7").waitForExistence(timeout: 5))
        capture(app, "upcoming-all")
        row(app, "Week 5").tap()
        // A round on a later day can be read about, but not scored yet.
        XCTAssertTrue(app.staticTexts["You can enter scores on the day of the round."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Back 9"].exists)
        XCTAssertFalse(app.buttons["Start Round, Week 5"].exists)
        capture(app, "event-details")
        // The rules wait on one sheet, below who is playing.
        let rules = app.staticTexts["How match play works"], details = app.buttons["View Details"]
        XCTAssertFalse(rules.exists)
        for _ in 0..<3 where !details.isHittable { app.swipeUp() }
        capture(app, "event-details-2")
        details.tap()
        XCTAssertTrue(app.staticTexts["Handicap strokes"].waitForExistence(timeout: 5))
        XCTAssertTrue(rules.exists)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "event-details-sheet")
        app.buttons["Done"].tap()
        XCTAssertTrue(rules.waitForNonExistence(timeout: 5))
        XCTAssertTrue(details.isHittable)
    }

    @MainActor func testLargeTextKeepsHomeUsable() {
        let app = launch("-skipSplash", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        XCTAssertTrue(app.buttons["Start Round, Week 4"].waitForExistence(timeout: 5))
        capture(app, "large-home")
        app.swipeUp()
        capture(app, "large-home-2")
        for _ in 0..<3 where !row(app, "Sandbagger Classic").isHittable { app.swipeUp() }
        capture(app, "large-home-3")
        XCTAssertTrue(row(app, "Sandbagger Classic").isHittable)

        // A tournament's rules are on one sheet, below its players.
        row(app, "Sandbagger Classic").tap()
        let details = app.buttons["View Details"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        for _ in 0..<8 where !details.isHittable { app.swipeUp(velocity: .fast) }
        capture(app, "large-tournament-details")
        details.tap()
        XCTAssertTrue(app.staticTexts["How the tournament works"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-tournament-sheet")
    }

    @MainActor func testConnectingToALeague() {
        let app = launch("-skipSplash", "-demoProfile", "justJoined")
        let connect = app.buttons["Connect to Your League"]
        XCTAssertTrue(connect.waitForExistence(timeout: 5))
        capture(app, "home-just-joined")
        connect.tap()
        let field = app.textFields["League code"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        capture(app, "connect-code")
        field.tap()
        field.typeText("nope\n")
        XCTAssertTrue(app.staticTexts["That code didn't match a league. Check it and try again."].waitForExistence(timeout: 5))
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "golf 26\n")
        XCTAssertTrue(app.staticTexts["Is this you?"].waitForExistence(timeout: 5))
        capture(app, "connect-confirm")
        app.buttons["Yes, That's Me"].tap()
        XCTAssertTrue(app.staticTexts["Your next match"].waitForExistence(timeout: 5))
        capture(app, "connect-done")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Start Round, Week 4"].waitForExistence(timeout: 5))
        XCTAssertFalse(connect.exists)
        capture(app, "home-connected")
    }

    @MainActor func testLookingForALeague() {
        let app = launch("-skipSplash", "-demoProfile", "looking")
        XCTAssertTrue(app.buttons["See Local Leagues"].waitForExistence(timeout: 5))
        capture(app, "home-looking")
        app.buttons["See Local Leagues"].tap()
        allowLocation()
        let ask = app.buttons["Ask to Join, Lakewood Nine and Dine"]
        for _ in 0..<4 where !(ask.exists && ask.isHittable) { app.swipeUp() }
        ask.tap()
        XCTAssertTrue(app.buttons["Cancel Request, Lakewood Nine and Dine"].waitForExistence(timeout: 5))
        capture(app, "local-leagues")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["See Local Leagues"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Waiting to hear back'")).firstMatch.exists)
        capture(app, "home-asked")

        // A real code, but the director hasn't added this golfer.
        app.swipeUp()
        app.buttons["Enter My Code"].tap()
        app.textFields["League code"].tap()
        app.textFields["League code"].typeText("GOLF26\n")
        XCTAssertTrue(app.buttons["OK"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Yes, That's Me"].exists)
        capture(app, "connect-not-listed")
    }

    @MainActor func testLargeTextKeepsJoiningUsable() {
        let app = launch("-skipSplash", "-demoProfile", "justJoined", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        XCTAssertTrue(app.buttons["Connect to Your League"].waitForExistence(timeout: 5))
        capture(app, "large-just-joined")
        switchProfile(app, from: "Kate", to: "Jordan Ellis", shot: "large-profiles")
        XCTAssertTrue(app.buttons["See Local Leagues"].waitForExistence(timeout: 5))
        capture(app, "large-looking")
        app.buttons["See Local Leagues"].tap()
        allowLocation()
        capture(app, "large-local-leagues")
    }

    @MainActor private func switchProfile(_ app: XCUIApplication, from old: String, to name: String, shot: String? = nil) {
        XCTAssertTrue(profileButton(app, old).waitForExistence(timeout: 5))
        profileButton(app, old).tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.7) // let the drawer finish opening
        if let shot { capture(app, shot) }
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }
        row.tap()
        let first = name.split(separator: " ")[0]
        XCTAssertTrue(profileButton(app, String(first)).waitForExistence(timeout: 5))
    }

    /// The greeting changes with the time of day, so this looks only at the name.
    @MainActor private func profileButton(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", \(name)! Change demo profile")).firstMatch
    }

    /// One of the smaller Upcoming cards.
    @MainActor private func row(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name), ")).firstMatch
    }

    @MainActor private func allowLocation() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    @MainActor func testLoggingInOpensTheApp() {
        let app = launch("-slowSplash")
        let logo = app.images["Sandbagger"], submit = app.buttons["Log In"]
        XCTAssertTrue(logo.waitForExistence(timeout: 5))
        XCTAssertTrue(submit.waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "login")
        // Only the name stays, at the size it had in the full logo, above the form.
        XCTAssertEqual(logo.frame.width, 168, accuracy: 2)
        XCTAssertEqual(logo.frame.height, 24.5, accuracy: 2)
        XCTAssertLessThan(logo.frame.maxY, app.textFields["Username"].frame.minY)

        XCTAssertFalse(submit.isEnabled)
        app.textFields["Username"].tap()
        app.textFields["Username"].typeText("Kate\n") // Next moves to the password
        XCTAssertFalse(submit.isEnabled)
        app.secureTextFields["Password"].typeText("gol")
        XCTAssertTrue(submit.isEnabled)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "login-typing")
        submit.tap()
        XCTAssertTrue(app.staticTexts["That username and password don't match. Check them and try again."].waitForExistence(timeout: 5))
        capture(app, "login-wrong")
        app.secureTextFields["Password"].typeText("f")
        submit.tap()

        // Kate's own Home, once the ball has dropped.
        let home = app.buttons["Connect to Your League"]
        waitForSplashToEnd(app)
        XCTAssertTrue(home.exists)
        XCTAssertFalse(submit.exists)

        // Switching away and back returns straight to the app.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        XCTAssertFalse(submit.waitForExistence(timeout: 3))
        // iOS sometimes offers to save the password, on top of Home.
        let notNow = app.buttons["Not Now"]
        // A tap while it is still sliding in misses, so try again until it is gone.
        for _ in 0..<3 where notNow.exists {
            Thread.sleep(forTimeInterval: 1)
            if notNow.exists { notNow.tap() }
            _ = notNow.waitForNonExistence(timeout: 2)
        }
        XCTAssertTrue(home.wait(for: \.isHittable, toEqual: true, timeout: 5))
    }

    /// Home opens behind the splash picture, so it exists a few seconds before it can be used.
    @MainActor private func waitForSplashToEnd(_ app: XCUIApplication) {
        XCTAssertTrue(app.images["splashLogo"].waitForNonExistence(timeout: 15))
    }

    @MainActor func testSigningUp() {
        let app = launch()
        let change = app.buttons["New here? Sign up"], submit = app.buttons["Sign Up"]
        XCTAssertTrue(change.waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        change.tap()
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "signup")
        let username = app.textFields["Username"], confirm = app.secureTextFields["Confirm Password"]
        username.tap()
        username.typeText("Tom\n")
        app.secureTextFields["Password"].typeText("fairway\n")
        XCTAssertFalse(submit.isEnabled)
        confirm.typeText("fairwa")
        XCTAssertTrue(submit.isEnabled)
        Thread.sleep(forTimeInterval: 1)
        capture(app, "signup-typing")
        submit.tap()
        XCTAssertTrue(app.staticTexts["The two passwords don't match. Type them again."].waitForExistence(timeout: 5))
        confirm.typeText("y")
        submit.tap()
        XCTAssertTrue(app.staticTexts["That username is taken. Try another one."].waitForExistence(timeout: 5))
        capture(app, "signup-taken")
        username.tap()
        username.typeText("my\n")
        submit.tap()

        // A brand new golfer, with nothing to play yet.
        waitForSplashToEnd(app)
        XCTAssertTrue(profileButton(app, "Tommy").exists)
        XCTAssertTrue(app.buttons["See Local Leagues"].waitForExistence(timeout: 5))
        capture(app, "home-signed-up")
        app.tabBars.buttons["Settings"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tommy'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["No handicap yet"].waitForExistence(timeout: 5))
    }

    @MainActor func testLargeTextKeepsLogInUsable() {
        let app = launch("-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        let submit = app.buttons["Log In"], username = app.textFields["Username"]
        XCTAssertTrue(submit.waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-login")
        username.tap()
        username.typeText("michael\n")
        app.secureTextFields["Password"].typeText("golf")
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-login-typing")
        for _ in 0..<3 where !submit.isHittable { app.swipeUp() }
        submit.tap()
        XCTAssertTrue(app.buttons["Start Round, Week 4"].waitForExistence(timeout: 10))
    }

    /// Many players use the largest text sizes, so the key buttons must stay reachable.
    @MainActor func testLargeTextKeepsScoringUsable() {
        let app = launch("-skipSplash", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        app.buttons["Start Round, Week 4"].tap()
        app.buttons["Only Me"].tap()
        let plus = app.buttons["One more stroke for Michael Olivier"]
        XCTAssertTrue(plus.waitForExistence(timeout: 5))
        capture(app, "large-entry")
        XCTAssertTrue(plus.isHittable)
        app.buttons["Go to Hole 2"].tap()
        XCTAssertTrue(app.buttons["Back to Hole 1"].isHittable)
        XCTAssertTrue(app.buttons["Go to Hole 3"].isHittable)
        XCTAssertTrue(plus.isHittable)
        Thread.sleep(forTimeInterval: 1) // let the button animation settle for the screenshot
        capture(app, "large-buttons")
        app.buttons["View Scorecard"].tap()
        XCTAssertTrue(app.staticTexts["Aces vs. Fairway Finders"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-scorecard")
        app.buttons["Close"].tap()
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-stop")
        for _ in 0..<3 where !app.buttons["Finish Later"].isHittable { app.swipeUp() }
        app.buttons["Finish Later"].tap()
        XCTAssertTrue(app.buttons["Finish Later"].waitForNonExistence(timeout: 5))
        app.tabBars.buttons["League"].tap()
        capture(app, "large-league")
        let manage = app.buttons["Manage League"]
        XCTAssertTrue(manage.isHittable)
        manage.tap()
        XCTAssertTrue(row(app, "Join Requests").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-manage")
        for _ in 0..<3 where !row(app, "Join Requests").isHittable { app.swipeUp() }
        row(app, "Join Requests").tap()
        XCTAssertTrue(app.buttons["Add to League, Nina Patel"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-requests")
        app.tabBars.buttons["Settings"].tap()
        capture(app, "large-settings")
        openSearch(app)
        app.searchFields.firstMatch.typeText("s")
        XCTAssertTrue(app.staticTexts["Suggestions"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture(app, "large-search")
    }

    @MainActor func testLargeTextKeepsCoursePickerUsable() {
        let app = launch("-skipSplash", "-casualPlay", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL")
        openPlay(app)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label ENDSWITH ' mi'")).firstMatch.waitForExistence(timeout: 10))
        capture(app, "large-drawer")
        app.buttons["Close"].tap()
        capture(app, "large-play")
    }

    @MainActor private func launch(_ extra: String...) -> XCUIApplication {
        // Set before the app starts, or it can still see the simulator's previous location.
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 39.7392, longitude: -104.9903))
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + extra
        app.launch()
        return app
    }

    @MainActor private func add(_ name: String, to app: XCUIApplication) {
        let field = app.textFields["Add a friend's name"]
        if !field.isHittable { app.swipeUp() }
        field.tap()
        field.typeText("\(name)\n")
        XCTAssertTrue(app.buttons["Remove \(name)"].waitForExistence(timeout: 5))
    }

    @MainActor func testPlayingAloneSkipsFriendsAndGames() {
        let app = launch("-skipSplash", "-casualPlay")
        openPlay(app)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Oakmont Valley GC'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Start Round"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.textFields["Add a friend's name"].exists)
        XCTAssertFalse(app.buttons["Other Games"].exists)
        capture(app, "alone-setup")
        app.buttons["Start Round"].tap()
        XCTAssertTrue(app.buttons["One more stroke for Michael Olivier"].waitForExistence(timeout: 5))
    }

    /// Opens the course drawer from Play, answering the location question if iOS asks.
    @MainActor private func openPlay(_ app: XCUIApplication) {
        app.tabBars.buttons["Play"].tap()
        XCTAssertTrue(app.buttons["On Your Own, Just keep my score"].waitForExistence(timeout: 5))
        capture(app, "play")
        app.buttons["On Your Own, Just keep my score"].tap()
        XCTAssertTrue(app.staticTexts["Select Course"].waitForExistence(timeout: 5))
        allowLocation()
    }

    @MainActor private func openSearch(_ app: XCUIApplication) {
        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
        app.searchFields.firstMatch.tap()
    }

    @MainActor private func capture(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
