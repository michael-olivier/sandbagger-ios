import CoreLocation
import Foundation
import Testing
import UIKit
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

    @Test func higherHandicapGetsStrokesOnTheHardestHoles() {
        let course = SampleData.course, front = week.holes
        // 12.1 against 8.3 over nine holes: strokes on the two hardest.
        let high = Scoring.courseHandicap(index: 12.1, course: course, holeCount: 9)
        let low = Scoring.courseHandicap(index: 8.3, course: course, holeCount: 9)
        let strokes = Scoring.strokesReceived(handicap: high, against: low, holes: front)
        #expect(front.indices.filter { strokes[$0] > 0 }.map { front[$0].number } == [2, 5])
        #expect(front.filter { [2, 5].contains($0.number) }.map(\.strokeIndex).sorted() == [1, 3])
        #expect(strokes.reduce(0, +) == 2)
        #expect(Scoring.strokesReceived(handicap: low, against: high, holes: front).allSatisfy { $0 == 0 })

        // The back nine uses its own hardest holes, and a big gap goes around twice.
        let back = SampleData.comingWeeks[0].holes
        let twice = Scoring.strokesReceived(handicap: 11, against: 0, holes: back)
        #expect(back.indices.filter { twice[$0] == 2 }.map { back[$0].number } == [12, 14])
        #expect(twice.reduce(0, +) == 11)
    }

    @Test func everySampleGolferHasAPhoto() {
        for player in SampleData.everyone { #expect(UIImage(named: "Avatars/\(player.id)") != nil) }
    }

    @Test func parFollowsTheGolfersTees() {
        let mens = SampleData.players[0], womens = SampleData.players[1]
        #expect(week.par(for: mens) == 36 && week.par(for: womens) == 34)
        #expect(week.holes(for: mens)[1].par == 5 && week.holes(for: womens)[1].par == 4)
        #expect(Player.guest(named: "Bob").tees == .mens)
    }

    @Test func everyCourseRanksItsHolesOnce() {
        for course in SampleData.courses {
            #expect(course.holes.map(\.strokeIndex).sorted() == Array(1...18))
            #expect(course.holes.map(\.womensStrokeIndex).sorted() == Array(1...18))
        }
    }

    @Test func holeOutcomesCountHandicapStrokes() {
        let none = [0, 0, 0, 0, 0]
        #expect(Scoring.holeOutcomes([4, 5, 3, 4, nil], against: [4, 4, 4, nil, 4], myStrokes: none, theirStrokes: none)
            == [.tied, .lost, .won, .played, .notPlayed])
        #expect(Scoring.holeOutcomes([4, 5], against: [4, 4], myStrokes: [1, 1], theirStrokes: [0, 0]) == [.won, .tied])
        #expect(Scoring.holeOutcomes([4, nil], against: nil, myStrokes: [0, 0], theirStrokes: []) == [.played, .notPlayed])
        #expect(Scoring.leagueMaximum(par: 4) == 8)
    }

    @Test func aPlayersFaceEachOther() {
        let matchup = week.matchups[0] // p0 v p2, p1 v p3
        #expect(matchup.opponent(of: "p0") == "p2")
        #expect(matchup.opponent(of: "p3") == "p1")
        #expect(matchup.opponent(of: "p9") == nil)
        #expect(["p0", "p1", "p2", "p3"].map(matchup.seat(of:)) == ["A", "B", "A", "B"])
        // On every sample team, the A player is the better golfer.
        for seat in stride(from: 0, to: 16, by: 2) {
            #expect(SampleData.handicapIndexes[seat] < SampleData.handicapIndexes[seat + 1])
        }
    }

    @Test func matchPlayPoints() throws {
        let matchup = week.matchups[0] // p0 v p2, p1 v p3
        let even = ["p0": 0.0, "p1": 0, "p2": 0, "p3": 0]
        let fours = Array(repeating: Int?.some(4), count: 9)
        // p0 wins two holes and loses one badly, so total strokes are higher but the match is won.
        let p0: [Int?] = [3, 3, 8, 4, 4, 4, 4, 4, 4]
        let cards = [card("p0", p0), card("p1", fours), card("p2", fours), card("p3", fours)]
        let result = try #require(Scoring.result(for: matchup, event: week, cards: cards, indexes: even, holes: { _ in week.holes }))
        #expect(result.lines.map { [$0.homeScore, $0.awayScore] } == [[2, 1], [0, 0], [2, 1]])
        #expect(result.homePoints == 2.5) // the match, the team point and half of the tied match
        #expect(result.awayPoints == 0.5)

        // With strokes for p2 on the two hardest holes, 2 and 5, the same scores lose the match.
        let helped = try #require(Scoring.result(
            for: matchup, event: week, cards: cards, indexes: even.merging(["p0": 8.3, "p2": 12.1]) { $1 }, holes: { _ in week.holes }))
        #expect(helped.lines[0].homeScore == 1 && helped.lines[0].awayScore == 2)
        #expect(helped.homePoints == 0.5 && helped.awayPoints == 2.5)
        #expect([0, 0.5, 1, 1.5, 9].map(Scoring.pointsLabel) == ["0", "½", "1", "1½", "9"])

        #expect(Scoring.result(for: matchup, event: week, cards: Array(cards.dropLast()), indexes: even, holes: { _ in week.holes }) == nil)

        // A league that uses net totals scores the same cards the other way.
        var netWeek = week
        netWeek.format = .netTotals
        let net = try #require(Scoring.result(for: matchup, event: netWeek, cards: cards, indexes: even, holes: { _ in week.holes }))
        #expect(net.homePoints == 0.5 && net.awayPoints == 2.5)
    }

    @Test func standingsOrderByPoints() {
        let matchup = week.matchups[0]
        let result = Scoring.MatchResult(lines: [
            .init(homePlayerID: "p0", awayPlayerID: "p2", homeScore: 40, awayScore: 36, format: .netTotals),
        ])
        let table = Scoring.standings(teams: [matchup.home, matchup.away], results: [(matchup, result)])
        #expect(table.map(\.team.id) == [matchup.away.id, matchup.home.id])
        #expect(table[0].record == "1 won, 0 lost")
        #expect(table.map(\.placeLabel) == ["1", "2"])
    }

    @Test func placesAreNamed() {
        #expect([1, 2, 3, 4, 11, 12, 13, 21, 102].map(Scoring.ordinal) == ["1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st", "102nd"])
        let start = Scoring.standings(teams: SampleData.teams, results: [])
        #expect(start.allSatisfy { $0.placeLabel == "T1" && $0.placeTitle == "Tied for 1st Place" })
    }

    @Test func tallyCountsHolesAgainstPar() {
        let tally = Scoring.tally([3, 4, 5, 6, 8, 1], pars: [4, 4, 4, 4, 4, 3])
        #expect(tally == (under: 2, par: 1, bogey: 1, more: 2))
    }
}

struct GameTests {
    private func available(players: Int, holes: Int = 18) -> [Game] {
        Game.allCases.filter { $0.unavailableReason(players: players, holes: holes) == nil }
    }

    @Test func gamesDependOnGroupSizeAndHoles() {
        #expect(available(players: 2) == [.strokePlay, .matchPlay, .skins, .bingoBangoBongo])
        #expect(available(players: 3) == [.strokePlay, .skins, .bingoBangoBongo])
        #expect(available(players: 4) == Game.allCases)
        #expect(available(players: 4, holes: 9) == Game.allCases.filter { $0 != .sixSixSix })
    }

    @Test func reasonsAreInPlainWords() {
        #expect(Game.wolf.unavailableReason(players: 3, holes: 18) == "Needs 4 players")
        #expect(Game.matchPlay.unavailableReason(players: 3, holes: 18) == "Needs 2 or 4 players")
        #expect(Game.skins.unavailableReason(players: 1, holes: 18) == "Needs at least 2 players")
        #expect(Game.sixSixSix.unavailableReason(players: 4, holes: 9) == "Needs 18 holes")
    }

    @Test func roundsSavedBeforeGamesExistedStillOpen() throws {
        let old = #"{"id":"casual-1","date":0,"courseName":"Oakmont Valley GC","holeCount":9,"players":[]}"#
        #expect(try JSONDecoder().decode(CasualRound.self, from: Data(old.utf8)).game == nil)
    }
}

struct CourseFinderTests {
    let denver = CLLocation(latitude: 39.7392, longitude: -104.9903)

    @Test func nearestCoursesComeFirst() {
        let names = CourseFinder.sorted(SampleData.courses, from: denver).map(\.city)
        #expect(names.prefix(3) == ["Denver", "Lakewood", "Aurora"])
        #expect(names.last == "Colorado Springs")
        // Without a location, fall back to alphabetical.
        #expect(CourseFinder.sorted(SampleData.courses, from: nil).first?.name == "Boulder Bend GC")
    }

    @Test func distancesReadNaturally() {
        #expect(CourseFinder.distanceLabel(2.14) == "2.1 mi")
        #expect(CourseFinder.distanceLabel(9.97) == "10 mi")
        #expect(CourseFinder.distanceLabel(58.6) == "59 mi")
        // One degree of latitude is about 69 miles.
        let north = CLLocation(latitude: SampleData.course.latitude + 1, longitude: SampleData.course.longitude)
        #expect(abs(CourseFinder.miles(to: SampleData.course, from: north) - 69) < 0.5)
    }

    @Test func searchMatchesNameOrCity() {
        #expect(CourseFinder.search("oakmont", in: SampleData.courses, from: nil).map(\.name) == ["Oakmont Valley GC"])
        #expect(CourseFinder.search("golden", in: SampleData.courses, from: nil).map(\.name) == ["Foothills Ridge GC"])
        #expect(CourseFinder.search("zzz", in: SampleData.courses, from: nil).isEmpty)
    }
}

@MainActor
struct LeagueStoreTests {
    @Test func favoritesAndRecentsAreRemembered() throws {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file)
        store.toggleFavorite(SampleData.courses[2])
        for index in [0, 1, 0] {
            _ = store.startCasualRound(course: SampleData.courses[index], holeCount: 9, players: [store.player("p0")])
        }
        let reopened = LeagueStore(fileURL: file)
        #expect(reopened.favoriteCourses == [SampleData.courses[2].name])
        #expect(reopened.recentCourses == [SampleData.courses[0], SampleData.courses[1]])
        reopened.toggleFavorite(SampleData.courses[2])
        #expect(reopened.favoriteCourses.isEmpty)
    }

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

    @Test func statusFollowsARoundFromReadyToDone() {
        let store = LeagueStore(fileURL: temporaryFile())
        let event = SampleData.classic
        #expect(store.status(of: event) == .ready(playerIDs: ["p0"]))

        let session = ScoringSession(event: event, playerIDs: ["p0"])
        store.saveHole(0, strokes: ["p0": 4], event: event)
        #expect(store.status(of: event) == .underway(session, nextHole: 2))
        for hole in 1..<18 { store.saveHole(hole, strokes: ["p0": 4], event: event) }
        #expect(store.status(of: event) == .underway(session, nextHole: nil))
        store.submit(event: event, playerIDs: ["p0"])
        #expect(store.status(of: event) == .done)
    }

    @Test func pausingKeepsAnUnsavedHoleUnsaved() {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file), event = SampleData.classic
        store.saveHole(0, strokes: ["p0": 4], event: event)
        // Hole 1 was already saved, so its change is a correction. Hole 2 wasn't.
        store.pause(event: event, playerIDs: ["p0"], changes: [0: ["p0": 6], 1: ["p0": 7]])

        let reopened = LeagueStore(fileURL: file)
        #expect(reopened.card(event: event, playerID: "p0").strokes.prefix(2) == [6, nil])
        #expect(reopened.drafts(for: event) == [1: ["p0": 7]])
        #expect(reopened.status(of: event) == .underway(ScoringSession(event: event, playerIDs: ["p0"]), nextHole: 2))
        reopened.saveHole(1, strokes: ["p0": 7], event: event)
        #expect(LeagueStore(fileURL: file).drafts(for: event).isEmpty)
    }

    @Test func aRoundStoppedOnItsFirstHoleCanBeResumed() {
        let store = LeagueStore(fileURL: temporaryFile()), week = store.currentWeek
        store.pause(event: week, playerIDs: ["p0"], changes: [0: ["p0": 6]])
        #expect(store.status(of: week) == .underway(ScoringSession(event: week, playerIDs: ["p0"]), nextHole: 1))
        store.deleteScores(event: week, playerIDs: ["p0"])
        guard case .ready(let open) = store.status(of: week) else { Issue.record("not ready"); return }
        #expect(open.count == 4)
    }

    @Test func deletingScoresLeavesSubmittedCardsAlone() {
        let store = LeagueStore(fileURL: temporaryFile()), week = store.currentWeek
        for hole in 0..<9 { store.saveHole(hole, strokes: ["p0": 4], event: week) }
        store.submit(event: week, playerIDs: ["p0"])
        store.saveHole(0, strokes: ["p1": 5], event: week)
        store.deleteScores(event: week, playerIDs: ["p0", "p1"])
        #expect(store.card(event: week, playerID: "p0").isSubmitted)
        #expect(store.card(event: week, playerID: "p1").strokes.allSatisfy { $0 == nil })
    }

    @Test func onePersonCanPlayAndDirect() {
        func store(_ profile: DemoProfile) -> LeagueStore { LeagueStore(profile: profile, fileURL: temporaryFile()) }
        #expect(store(.leagueAndTournament).roles(in: SampleData.league) == [.player, .director])
        #expect(store(.leagueOnly).roles(in: SampleData.league) == [.player])
        #expect(store(.looking).roles(in: SampleData.league).isEmpty)
        // A role in one league gives none in another.
        #expect(store(.leagueAndTournament).roles(in: SampleData.localLeagues[0]).isEmpty)

        let pat = store(.director)
        #expect(pat.roles(in: SampleData.league) == [.director])
        #expect(pat.isInLeague && !pat.isNew && pat.myWeek == nil && pat.upcoming.isEmpty && pat.lastRound == nil)
        #expect(pat.players.count == 16 && pat.owing(pat.currentWeek) == ["p11"])
        #expect(DemoLogin.profile(username: "pat", password: "golf") == .director)
    }

    @Test func aSubstituteTakesTheSeatAndTheTeamKeepsThePoints() throws {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file), dana = SampleData.substitutes[0]
        store.setSubstitute(dana, for: "p1")
        let week = LeagueStore(fileURL: file).currentWeek // saved
        let match = try #require(week.matchup(for: "p0"))
        #expect(match.home.playerIDs == ["p0", "p19"] && match.opponent(of: "p19") == "p9")
        #expect(week.matchup(for: "p1") == nil && !week.playerIDs.contains("p1"))
        #expect(store.weeks[0].matchup(for: "p1") != nil) // other weeks stay as they were
        // Megan's 14.0 against Dana's 10.5 is 8 and 6 over nine holes, so she gets 2 strokes.
        #expect(store.strokesReceived(by: "p9", in: week).reduce(0, +) == 2)

        let before = try #require(store.standings.first { $0.team.name == "Aces" })
        for hole in 0..<9 {
            store.saveHole(hole, strokes: ["p0": 3, "p19": 3, "p8": 6, "p9": 6], event: week)
        }
        #expect(store.submit(event: week, playerIDs: match.playerIDs))
        let after = try #require(store.standings.first { $0.team.name == "Aces" })
        #expect(after.points == before.points + 3 && after.wins == before.wins + 1)
        #expect(store.leaderboard(week).contains { $0.playerID == "p19" })
        // Locked once there are scores.
        store.setSubstitute(nil, for: "p1")
        #expect(store.substitute(for: "p1") == dana)
    }

    @Test func substitutesFollowTheRules() {
        let store = LeagueStore(fileURL: temporaryFile())
        let dana = SampleData.substitutes[0], ray = SampleData.substitutes[1]
        store.setSubstitute(dana, for: "p1")
        store.setSubstitute(dana, for: "p8") // already playing
        store.setSubstitute(ray, for: "p2") // Tom's scores are in
        store.setSubstitute(SampleData.possibleSubstitutes[2], for: "p9") // Nina hasn't been let in
        #expect(store.substitutions == ["week4": ["p1": "p19"]])
        store.setSubstitute(nil, for: "p1")
        #expect(store.currentWeek == SampleData.leagueWeeks[3])

        // Someone filling in can't be taken out of the league until their golfer is back.
        let nina = SampleData.joinRequests[0]
        store.answer(nina, .added)
        store.setSubstitute(store.player(nina.id), for: "p0")
        store.answer(nina, nil)
        #expect(store.requestAnswers[nina.id] == .added)
        // Michael is out, so there is nothing of theirs to play in the league this week.
        #expect(store.nextRound?.id == "classic" && store.owing(store.currentWeek).contains(nina.id))

        let tom = LeagueStore(profile: .leagueOnly, fileURL: temporaryFile())
        tom.setSubstitute(dana, for: "p3")
        #expect(tom.substitutions.isEmpty) // not a director
    }

    @Test func correctingAScoreKeepsARecordBothTeamsSee() throws {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file), week = store.weeks[2]
        let matchup = try #require(week.matchup(for: "p0")), old = try #require(store.card(event: week, playerID: "p0").strokes[0])
        let gross = try #require(store.card(event: week, playerID: "p0").gross), before = try #require(store.result(of: matchup, in: week))
        let points = store.standings.first { $0.team.id == "t0" }?.points ?? 0
        #expect(store.unreadCorrections.isEmpty) // last week's sample change was in another match

        store.correctScore(of: "p0", hole: 0, to: 8, reason: .ruling, in: week)
        let saved = LeagueStore(fileURL: file)
        let change = try #require(saved.unreadCorrections.first)
        #expect(change.from == old && change.to == 8 && change.directorID == "p0")
        #expect(saved.summary(of: change) == "Michael Olivier, the league director, changed Michael Olivier's score on hole 1 from \(old) to 8.")
        #expect(saved.card(event: week, playerID: "p0").gross == gross + 8 - old)
        #expect(saved.card(event: week, playerID: "p0").isSubmitted)
        #expect(saved.adjustment(of: "p0", in: week) == "Adjusted, was \(gross) strokes")
        #expect(saved.result(of: matchup, in: week, undoing: saved.corrections(in: week, for: matchup.playerIDs)) == before)
        let after = try #require(saved.result(of: matchup, in: week))
        let team = try #require(saved.standings.first { $0.team.id == "t0" })
        #expect(team.points - points == (matchup.home.id == "t0" ? after.homePoints - before.homePoints : after.awayPoints - before.awayPoints))
        #expect(saved.adjustments(for: team.team).isEmpty == (team.points == points))
        saved.markRead(change)
        #expect(LeagueStore(fileURL: file).unreadCorrections.isEmpty)

        // Putting it back is one more change, not an erased one.
        saved.correctScore(of: "p0", hole: 0, to: old, reason: .typo, in: week)
        #expect(saved.corrections(in: week, for: ["p0"]).count == 2 && saved.unreadCorrections.count == 1)
        #expect(saved.adjustment(of: "p0", in: week) == "Adjusted, total unchanged")
        #expect(saved.result(of: matchup, in: week) == before && saved.adjustments(for: team.team).isEmpty)
    }

    @Test func correctionsFollowTheRules() {
        let store = LeagueStore(fileURL: temporaryFile()), week = store.weeks[2], card = store.card(event: week, playerID: "p0")
        store.correctScore(of: "p0", hole: 0, to: 9, reason: .typo, in: week) // over double par
        store.correctScore(of: "p0", hole: 0, to: 0, reason: .typo, in: week)
        store.correctScore(of: "p0", hole: 0, to: card.strokes[0]!, reason: .typo, in: week) // no change
        store.correctScore(of: "p0", hole: 0, to: 4, reason: .typo, in: store.currentWeek) // not submitted
        #expect(store.corrections == SampleData.corrections && store.card(event: week, playerID: "p0") == card)

        // Tom only plays. The sample change was in his match, so he is told.
        let tom = LeagueStore(profile: .leagueOnly, fileURL: temporaryFile())
        tom.correctScore(of: "p2", hole: 0, to: 4, reason: .typo, in: tom.weeks[2])
        #expect(tom.corrections == SampleData.corrections && tom.unreadCorrections == SampleData.corrections)
        #expect(LeagueStore(profile: .director, fileURL: temporaryFile()).unreadCorrections.isEmpty)
    }

    /// The sample change has to match the sample card, and move a point so its effect shows.
    @Test func theSampleCorrectionMovesTheMatch() {
        let store = LeagueStore(fileURL: temporaryFile()), change = SampleData.corrections[0]
        #expect(store.card(event: store.weeks[2], playerID: change.playerID).strokes[change.hole] == change.to)
        #expect(store.effect(of: change) == "Match points before: Birdie Hunters 1½, Pin Seekers 1½.\nMatch points now: Birdie Hunters 2½, Pin Seekers ½.")
        #expect(store.adjustments(for: SampleData.teams[1]) == ["Week 3 score change: +1 point"])
        #expect(store.adjustments(for: SampleData.teams[2]) == ["Week 3 score change: \u{2212}1 point"])
    }

    @Test func onlyADirectorAnswersRequests() {
        let file = temporaryFile()
        let pat = LeagueStore(profile: .director, fileURL: file), nina = SampleData.joinRequests[0]
        pat.answer(nina, .added)
        let reopened = LeagueStore(profile: .director, fileURL: file)
        #expect(reopened.substitutes.map(\.id).contains(nina.id) && !reopened.waitingRequests.contains(nina))
        reopened.answer(nina, nil)
        #expect(reopened.waitingRequests == SampleData.joinRequests)

        let tom = LeagueStore(profile: .leagueOnly, fileURL: temporaryFile())
        tom.answer(nina, .added)
        #expect(tom.requestAnswers.isEmpty)
    }

    @Test func casualRoundWithGuestIsSavedAndStaysOutOfLeagueResults() throws {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file)
        let standings = store.standings
        let guest = Player.guest(named: "Bob")
        let session = try #require(store.startCasualRound(
            course: SampleData.courses[1], holeCount: 9, players: [store.player("p0"), guest], game: .skins))
        store.saveHole(0, strokes: ["p0": 5, guest.id: 4], event: session.event)

        let reopened = LeagueStore(fileURL: file)
        let round = try #require(reopened.unfinishedCasualRound)
        #expect(reopened.status(of: round) == .underway(session, nextHole: 2))
        #expect(reopened.player(guest.id).name == "Bob")
        #expect(round.game == .skins)
        for hole in 1..<9 { reopened.saveHole(hole, strokes: ["p0": 4, guest.id: 4], event: round) }
        reopened.submit(event: round, playerIDs: round.playerIDs)

        #expect(reopened.unfinishedCasualRound == nil)
        #expect(reopened.leaderboard(round, by: .gross).map(\.playerID) == [guest.id, "p0"])
        #expect(reopened.standings == standings)
    }

    @Test func deletingACasualRoundRemovesIt() throws {
        let file = temporaryFile()
        let store = LeagueStore(fileURL: file)
        let session = try #require(store.startCasualRound(
            course: SampleData.course, holeCount: 9, players: [store.player("p0")]))
        store.deleteCasualRound(session.event)
        #expect(store.unfinishedCasualRound == nil)
        #expect(LeagueStore(fileURL: file).unfinishedCasualRound == nil)
    }

    @Test func eachProfileSeesOnlyWhatTheyPlayIn() {
        func seen(_ profile: DemoProfile) -> [String] {
            let store = LeagueStore(profile: profile, fileURL: temporaryFile())
            return ([store.myWeek].compactMap { $0 } + store.myTournaments).map(\.id)
        }
        #expect(seen(.leagueAndTournament) == ["week4", "classic", "kids"])
        #expect(seen(.leagueOnly) == ["week4"])
        #expect(seen(.justJoined).isEmpty)
        #expect(seen(.tournamentOnly) == ["classic"])
        #expect(seen(.looking).isEmpty)
        #expect(seen(.tournamentDirector).isEmpty) // directs, but doesn't play
    }

    @Test func everyProfileStartsWithTheirOwnCardsToEnter() throws {
        for profile in DemoProfile.demos {
            let store = LeagueStore(profile: profile, fileURL: temporaryFile())
            for event in [store.myWeek].compactMap({ $0 }) + store.myTournaments {
                guard case .ready(let open) = store.status(of: event) else { Issue.record("\(profile) is not ready"); continue }
                #expect(open.contains(profile.playerID))
                #expect(open.count == (event.id == "classic" ? 1 : 4))
                #expect(!store.leaderboard(event).contains { $0.playerID == profile.playerID })
            }
        }
    }

    // MARK: Directing a tournament

    @Test func onlyTheTournamentDirectorChangesIt() throws {
        let maria = LeagueStore(profile: .tournamentDirector, fileURL: temporaryFile())
        #expect(DemoLogin.profile(username: "maria", password: "golf") == .tournamentDirector)
        #expect(maria.directedTournaments.map(\.id) == ["classic", "kids", "shelter"])
        #expect(!maria.isNew && !maria.isInLeague && maria.upcoming.isEmpty)
        // Scores are in for today's tournaments, so only the coming one can change.
        #expect(maria.directedTournaments.map(maria.canSetUp) == [false, false, true])
        maria.removePlayer("p3", from: SampleData.fundraiser)
        #expect(maria.tournaments[1].playerIDs.count == 16)

        let michael = LeagueStore(fileURL: temporaryFile()), event = SampleData.comingFundraiser
        michael.addPlayer("p0", to: event)
        michael.recordPayment(for: ["p12"], by: .cash, in: event)
        michael.takeBack(.refund, from: "p3", in: event)
        #expect(michael.myTournaments.map(\.id) == ["classic", "kids"])
        #expect(michael.owed(by: "p12", in: event) == 100 && michael.paid(by: "p3", in: event) == 100)
    }

    @Test func settingUpPlayersAndTeams() throws {
        let file = temporaryFile(), store = LeagueStore(profile: .tournamentDirector, fileURL: file)
        var event: Event { store.tournaments[2] }
        #expect(store.toDo(for: event) == ["2 players need a team", "3 players owe the entry fee"])
        #expect(store.golfersToAdd(to: event).contains { $0.id == "p0" })
        store.addPlayer("p0", to: event)
        store.addPlayer("p0", to: event)
        #expect(event.playerIDs.count == 10)
        #expect(store.addNewPlayer(name: " ", tees: .mens, handicap: nil, to: event) != nil)
        #expect(store.addNewPlayer(name: "anna reyes", tees: .mens, handicap: nil, to: event) != nil)
        #expect(store.addNewPlayer(name: "Lou Grant", tees: .mens, handicap: nil, to: event) == nil)
        let lou = try #require(event.playerIDs.last)

        #expect(store.saveTeam(nil, name: "bogey bunch", playerIDs: [], in: event) != nil)
        #expect(store.saveTeam(nil, name: "New", playerIDs: ["p3"], in: event) != nil) // already on a team
        #expect(store.saveTeam(nil, name: "New", playerIDs: ["p16"], in: event) != nil) // not entered
        #expect(store.saveTeam("s1", name: "Bogeys", playerIDs: ["p11", "p12", "p13", "p14", "p15"], in: event) != nil)
        #expect(store.saveTeam("s1", name: "Bogeys", playerIDs: ["p11", "p12", "p14", "p15"], in: event) == nil)
        #expect(store.saveTeam(nil, name: "Newcomers", playerIDs: ["p0", lou], in: event) == nil)

        let reopened = LeagueStore(profile: .tournamentDirector, fileURL: file), saved = reopened.tournaments[2]
        #expect(saved.teams.map(\.name) == ["Rough Riders", "Bogeys", "Newcomers"])
        #expect(reopened.playersWithoutTeam(in: saved).map(\.id) == ["p13"])
        #expect(reopened.player(lou).name == "Lou Grant")
        reopened.deleteTeam("s0", in: saved)
        #expect(reopened.playersWithoutTeam(in: reopened.tournaments[2]).count == 5)
        reopened.deleteSavedData()
        #expect(LeagueStore(profile: .tournamentDirector, fileURL: file).tournaments[2] == SampleData.comingFundraiser)
    }

    @Test func paymentsStayOnTheRecord() {
        let file = temporaryFile(), store = LeagueStore(profile: .tournamentDirector, fileURL: file)
        var event: Event { store.tournaments[2] }
        #expect(store.collected(in: event) == 600)
        // One check for two teammates. Kelly has paid already, so she isn't charged twice.
        store.recordPayment(for: ["p11", "p12", "p13"], by: .check, in: event)
        #expect(store.collected(in: event) == 800 && store.stillOwing(in: event).map(\.id) == ["p15"])
        store.takeBack(.mistake, from: "p13", in: event)
        #expect(store.owed(by: "p13", in: event) == 100)
        #expect(store.payments(of: "p13", in: event).map(\.title) == ["Paid $100 by check", "Took back $100, recorded by mistake"])

        // Leaving after paying means a refund is due.
        store.removePlayer("p12", from: event)
        #expect(store.refundsToGive(in: event).map(\.id) == ["p12"] && store.owed(by: "p12", in: event) == 0)
        #expect(store.toDo(for: event).contains("1 refund to give"))
        store.takeBack(.refund, from: "p12", in: event)
        store.takeBack(.refund, from: "p12", in: event) // nothing left to give back
        let reopened = LeagueStore(profile: .tournamentDirector, fileURL: file)
        #expect(reopened.refundsToGive(in: event).isEmpty && reopened.collected(in: event) == 600)
        #expect(reopened.payments(of: "p12", in: event).count == 2)
        // Payments stay open after scores are in.
        reopened.recordPayment(for: ["p20"], by: .cash, in: SampleData.fundraiser)
        #expect(reopened.stillOwing(in: SampleData.fundraiser).isEmpty)
    }

    @Test func connectingToTheLeagueIsRemembered() {
        let file = temporaryFile()
        let store = LeagueStore(profile: .justJoined, fileURL: file)
        #expect(store.isNew && store.players.isEmpty)
        store.connectToLeague()
        let reopened = LeagueStore(profile: .justJoined, fileURL: file)
        #expect(reopened.isInLeague && !reopened.isNew)
        #expect(reopened.players.count == 16)
        reopened.deleteSavedData()
        #expect(LeagueStore(profile: .justJoined, fileURL: file).isNew)
    }

    @Test func onlyGolfersOnTheListCanConnect() {
        let store = LeagueStore(profile: .looking, fileURL: temporaryFile())
        store.connectToLeague()
        #expect(!store.isInLeague)
        store.toggleRequest(SampleData.localLeagues[0])
        #expect(store.requestedLeagues == [SampleData.localLeagues[0]])
        store.toggleRequest(SampleData.localLeagues[0])
        #expect(store.requestedLeagues.isEmpty)
    }

    @Test func logInFindsTheRightGolfer() {
        #expect(DemoLogin.profile(username: "michael", password: "golf") == .leagueAndTournament)
        #expect(DemoLogin.profile(username: " Kate ", password: "golf") == .justJoined)
        #expect(DemoLogin.profile(username: "kate", password: "wrong") == nil)
        #expect(DemoLogin.profile(username: "nobody", password: "golf") == nil)
        #expect(DemoLogin.profile(username: "", password: "golf") == nil)
        #expect(Set(DemoLogin.usernames).count == DemoProfile.demos.count)
    }

    @Test func signingUpMakesAnAccountThatCanLogIn() {
        var accounts = PhoneAccounts(isTemporary: true)
        let isCreated = accounts.create("Pat", "secret")
        let isTakenAgain = accounts.create("PAT", "other")
        #expect(isCreated && !isTakenAgain) // taken, whatever the capitals
        #expect(accounts.logIn("pat", "secret") == "Pat")
        #expect(accounts.logIn("pat", "Secret") == nil)

        let store = LeagueStore(profile: .signedUp, name: "Pat", fileURL: temporaryFile())
        #expect(store.me.name == "Pat" && store.isNew && !store.isOnRoster)
        #expect(store.handicaps[store.currentUserID] == nil)
    }

    @Test func leagueCodesForgiveTyping() {
        #expect(LeagueCode.matches(" golf-26 ", "GOLF26"))
        #expect(!LeagueCode.matches("GOLF27", "GOLF26"))
        #expect(!LeagueCode.matches("", "GOLF26"))
    }

    @Test func submittingTheWholeMatchUpdatesStandings() {
        let store = LeagueStore(fileURL: temporaryFile())
        let week = store.currentWeek
        let group = week.matchup(for: "p0")!.playerIDs
        func played(_ s: LeagueStore) -> Int {
            let aces = s.standings.first { $0.team.name == "Aces" }!
            return aces.wins + aces.losses + aces.ties
        }
        #expect(played(store) == 2) // week 1 was rained out
        for hole in 0..<9 {
            store.saveHole(hole, strokes: Dictionary(uniqueKeysWithValues: group.map { ($0, 4) }), event: week)
        }
        store.submit(event: week, playerIDs: group)
        #expect(played(store) == 3)
    }

    @Test func greetingFollowsTheClock() {
        func text(_ hour: Int) -> String {
            Greeting.text(at: Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now)!)
        }
        #expect([0, 5, 11, 12, 16, 17, 23].map(text) == [
            "Good Evening", "Good Morning", "Good Morning", "Good Afternoon", "Good Afternoon", "Good Evening", "Good Evening",
        ])
    }

    @Test func upcomingListsUnfinishedEventsNearestFirst() {
        let store = LeagueStore(fileURL: temporaryFile())
        #expect(store.upcoming.map(\.id) == ["week4", "classic", "kids", "week5", "week6", "week7"])
        #expect(store.nextRound?.id == "week4")
        #expect(store.upcoming.map(\.isOpenForScoring) == [true, true, true, false, false, false])

        // Starting the tournament moves it to the top. Finishing it takes it off and makes it the last round.
        store.saveHole(0, strokes: ["p0": 5], event: SampleData.classic)
        #expect(store.upcoming.first?.id == "classic")
        for hole in 1..<18 { store.saveHole(hole, strokes: ["p0": 5], event: SampleData.classic) }
        store.submit(event: SampleData.classic, playerIDs: ["p0"])
        #expect(store.upcoming.map(\.id) == ["week4", "kids", "week5", "week6", "week7"])
        #expect(store.lastRound?.score == 90)

        #expect(LeagueStore(profile: .tournamentOnly, fileURL: temporaryFile()).upcoming.map(\.id) == ["classic"])
        let looking = LeagueStore(profile: .looking, fileURL: temporaryFile())
        #expect(looking.upcoming.isEmpty && looking.nextRound == nil)
        let new = LeagueStore(profile: .signedUp, name: "Pat", fileURL: temporaryFile())
        #expect(new.upcoming.isEmpty && new.lastRound == nil)
    }

    @Test func bestBallTakesTheLowestScoreOnEachHole() {
        #expect(Scoring.bestBall([[4, 5, nil], [5, 3, nil], [6, 3, nil]]) == [4, 3, nil])
        #expect(Scoring.bestBall([]).isEmpty)
    }

    @Test func teamsAreRankedWithoutHandicapsAndTiesShareAPlace() {
        var event = SampleData.fundraiser
        event.teams = [("a", "Aces"), ("b", "Birdies"), ("c", "Caddies"), ("d", "Drivers")].map {
            Team(id: $0.0, name: $0.1, playerIDs: ["\($0.0)1", "\($0.0)2"])
        }
        func card(_ id: String, _ strokes: Int, isIn: Bool = true) -> Scorecard {
            var card = Scorecard(eventID: event.id, playerID: id, holeCount: 18)
            card.strokes = Array(repeating: strokes, count: 18)
            card.submittedAt = isIn ? .now : nil
            return card
        }
        let rows = Scoring.teamLeaderboard(event: event, cards: [
            card("a1", 5), card("a2", 4), card("b1", 4), card("b2", 6), card("c1", 5), card("c2", 5),
            card("d1", 3), card("d2", 3, isIn: false), // not everyone on this team has submitted
        ])
        #expect(rows.map { "\($0.placeLabel) \($0.team.name) \($0.total)" } == ["T1 Aces 72", "T1 Birdies 72", "3 Caddies 90"])
        #expect(rows[0].placeTitle == "Tied for 1st Place")
    }

    @Test func onePersonKeepsScoreForAFundraiserTeam() throws {
        let store = LeagueStore(fileURL: temporaryFile()), event = SampleData.fundraiser
        let team = try #require(event.team(of: "p0"))
        #expect(store.status(of: event) == .ready(playerIDs: team.playerIDs))
        #expect(store.teamLeaderboard(event).count == event.teams.count - 1)
        for hole in 0..<18 {
            store.saveHole(hole, strokes: Dictionary(uniqueKeysWithValues: team.playerIDs.enumerated().map { ($1, 3 + ($0 + hole) % 4) }), event: event)
        }
        #expect(store.submit(event: event, playerIDs: team.playerIDs))
        #expect(store.status(of: event) == .done)
        #expect(store.teamLeaderboard(event).first { $0.team == team }?.total == 54)
        // Every golfer is on exactly one team.
        #expect(Set(event.playerIDs).count == event.teams.count * 4 && event.playerIDs.count == event.teams.count * 4)
    }

    @Test func ownTeamIsWarnedOnlyWhileItsScoresAreMissing() throws {
        let store = LeagueStore(fileURL: temporaryFile()), week = store.currentWeek
        #expect(store.myTeamOwesScores(in: week))
        #expect(!store.myTeamOwesScores(in: store.weeks[0])) // postponed, not late
        #expect(!store.myTeamOwesScores(in: store.weeks[1]))
        #expect(!store.myTeamOwesScores(in: SampleData.comingWeeks[0]))
        let matchup = try #require(week.matchup(for: "p0"))
        let team = matchup.home.playerIDs.contains("p0") ? matchup.home.playerIDs : matchup.away.playerIDs
        for (index, id) in team.enumerated() {
            for hole in 0..<9 { store.saveHole(hole, strokes: [id: 4], event: week) }
            store.submit(event: week, playerIDs: [id])
            #expect(store.myTeamOwesScores(in: week) == (index == 0)) // one teammate is still missing
        }
        // The other team's scores are missing, but that isn't this golfer's to fix.
        #expect(store.result(of: matchup, in: week) == nil)
        #expect(!LeagueStore(profile: .director, fileURL: temporaryFile()).myTeamOwesScores(in: week))
    }

    @Test func postponedMatchHasNoResultUntilItIsPlayed() throws {
        let store = LeagueStore(fileURL: temporaryFile())
        let (_, week, matchup) = try #require(store.postponed.first)
        #expect(week.id == "week1" && store.result(of: matchup, in: week) == nil)
        #expect(store.missing(from: matchup, in: week) == "Postponed, needs a new day")
        #expect(!store.leaderboard(week).contains { matchup.playerIDs.contains($0.playerID) })
        #expect(store.upcoming.first?.id == "week4") // it has no day yet
    }

    @Test func standingsCanBeReadWeekByWeek() throws {
        let store = LeagueStore(fileURL: temporaryFile())
        let first = store.standings(through: store.weeks[0])
        #expect(first.reduce(0) { $0 + $1.points } == 9) // three matches, one postponed
        #expect(store.standings(through: store.currentWeek) == store.standings)
        #expect(store.weeks(through: store.weeks[2]).map(\.id) == ["week3", "week2", "week1"])
        #expect(store.season.count == 7 && store.isStillToCome(store.season[4]) && !store.isStillToCome(store.currentWeek))
    }

    @Test func aTeamKeepsItsMatchWhenASubstitutePlays() throws {
        let store = LeagueStore(fileURL: temporaryFile()), team = try #require(store.myTeam)
        store.setSubstitute(store.player("p19"), for: "p0")
        #expect(store.currentWeek.matchup(for: "p0") == nil)
        #expect(store.matchup(of: team, in: store.currentWeek) != nil)
        #expect(store.golfers(of: team, in: store.currentWeek) == ["p19", "p1"])
        #expect(LeagueStore(profile: .director, fileURL: temporaryFile()).myTeam == nil)
    }

    @Test func messagesToTheDirectorStartThemselves() {
        let text = ContactTopic.score.message(to: "Pat", from: "Tom Bradley", week: "Week 3")
        #expect(text.hasPrefix("Hi Pat, this is Tom Bradley.") && text.contains("\nWeek 3\n"))
    }

    @Test func comingWeeksAreRealMatchesAndNeverCountInStandings() {
        let pairs = (SampleData.leagueWeeks + SampleData.comingWeeks).flatMap(\.matchups).map { Set([$0.home.id, $0.away.id]) }
        #expect(Set(pairs).count == pairs.count) // nobody meets twice
        #expect(SampleData.comingWeeks[0].holes.map(\.number) == Array(10...18))
        let store = LeagueStore(fileURL: temporaryFile())
        #expect(store.weeks.map(\.id) == ["week1", "week2", "week3", "week4"])
    }
}
