import Foundation
import Testing
@testable import Sandbagger

struct ScoringTests {
    let week = SampleData.leagueWeeks[0]

    private func card(_ playerID: String, _ strokes: [Int?], submitted: Bool = true) -> Scorecard {
        var card = Scorecard(eventID: week.id, playerID: playerID, holeCount: 9)
        card.strokes = strokes
        card.submittedAt = submitted ? .now : nil
        return card
    }

    /// Nine holes adding up to `total`.
    private func holes(_ total: Int) -> [Int?] {
        [total - 32] + Array(repeating: 4, count: 8)
    }

    @Test func courseHandicap() {
        // 10.0 x 132 / 113 + (71.2 - 72) = 10.88, so 11 for 18 holes and 5.5, rounded to 6, for 9.
        #expect(Scoring.courseHandicap(index: 10, course: SampleData.course, holeCount: 18) == 11)
        #expect(Scoring.courseHandicap(index: 10, course: SampleData.course, holeCount: 9) == 6)
    }

    @Test func plainLanguageScores() {
        #expect(Scoring.toPar(36, par: 36) == "E")
        #expect(Scoring.toPar(40, par: 36) == "+4")
        #expect(Scoring.toPar(35, par: 36) == "-1")
        #expect(Scoring.holeName(strokes: 1, par: 3) == "Hole in one")
        #expect(Scoring.holeName(strokes: 3, par: 4) == "Birdie")
        #expect(Scoring.holeName(strokes: 8, par: 4) == "4 over par")
    }

    @Test func leaderboardIgnoresUnsubmittedAndSharesTiedPlaces() {
        let cards = [
            card("p0", holes(40)), card("p1", holes(40)), card("p2", holes(42)),
            card("p3", holes(36), submitted: false),
        ]
        let indexes = ["p0": 0.0, "p1": 0.0, "p2": 0.0, "p3": 0.0]
        let rows = Scoring.leaderboard(event: week, cards: cards, indexes: indexes, by: .gross)
        #expect(rows.map(\.playerID) == ["p0", "p1", "p2"])
        #expect(rows.map(\.placeLabel) == ["T1", "T1", "3"])
    }

    @Test func matchPointsAndTies() throws {
        let matchup = week.matchups[0] // p0 v p2, p1 v p3
        func row(_ id: String, _ net: Int) -> Scoring.LeaderboardRow { .init(playerID: id, gross: net, handicap: 0) }

        let win = try #require(Scoring.result(
            for: matchup, leaderboard: [row("p0", 36), row("p1", 40), row("p2", 38), row("p3", 40)]))
        #expect(win.homePoints == 2) // head-to-head plus team total; the 40-40 tie pays nobody
        #expect(win.awayPoints == 0)

        #expect(Scoring.result(for: matchup, leaderboard: [row("p0", 36), row("p1", 40), row("p2", 38)]) == nil)
    }

    @Test func standingsOrderByPoints() {
        let matchup = week.matchups[0]
        let result = Scoring.MatchResult(lines: [
            .init(homePlayerID: "p0", awayPlayerID: "p2", homeNet: 40, awayNet: 36),
        ])
        let table = Scoring.standings(teams: [matchup.home, matchup.away], results: [(matchup, result)])
        #expect(table.map(\.team.id) == [matchup.away.id, matchup.home.id])
        #expect(table[0].record == "1 won, 0 lost")
    }
}

@MainActor
struct LeagueStoreTests {
    private func temporaryFile() -> URL {
        .temporaryDirectory.appending(path: "\(UUID().uuidString)/scorecards.json")
    }

    @Test func cannotSubmitUntilEveryHoleIsSaved() {
        let store = LeagueStore(fileURL: temporaryFile())
        let week = store.currentWeek
        for hole in 0..<8 { store.saveHole(hole, strokes: ["p0": 4], event: week) }
        #expect(!store.submit(event: week, playerIDs: ["p0"]))
        #expect(!store.leaderboard(week).contains { $0.playerID == "p0" })

        store.saveHole(8, strokes: ["p0": 4], event: week)
        #expect(store.submit(event: week, playerIDs: ["p0"]))
        #expect(store.leaderboard(week).contains { $0.playerID == "p0" })
    }

    @Test func submittedCardsAreLockedAndSurviveRelaunch() {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file)
        let week = store.currentWeek
        for hole in 0..<9 { store.saveHole(hole, strokes: ["p0": 4], event: week) }
        store.submit(event: week, playerIDs: ["p0"])
        store.saveHole(0, strokes: ["p0": 9], event: week)

        let reopened = LeagueStore(fileURL: file)
        #expect(reopened.card(event: week, playerID: "p0").gross == 36)
        #expect(reopened.card(event: week, playerID: "p0").isSubmitted)
        #expect(reopened.saveError == nil)
    }

    @Test func submittingTheWholeMatchUpdatesStandings() {
        let store = LeagueStore(fileURL: temporaryFile())
        let week = store.currentWeek
        let group = week.matchup(for: "p0")!.playerIDs
        func played(_ s: LeagueStore) -> Int {
            let aces = s.standings.first { $0.team.name == "Aces" }!
            return aces.wins + aces.losses + aces.ties
        }
        #expect(played(store) == 3)
        for hole in 0..<9 {
            store.saveHole(hole, strokes: Dictionary(uniqueKeysWithValues: group.map { ($0, 4) }), event: week)
        }
        store.submit(event: week, playerIDs: group)
        #expect(played(store) == 4)
    }
}
