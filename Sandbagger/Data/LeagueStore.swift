import Foundation
import Observation

/// Holds everything the screens show. Scores entered here are saved on this device only.
@MainActor @Observable
final class LeagueStore {
    let players = SampleData.players
    let teams = SampleData.teams
    let weeks = SampleData.leagueWeeks
    let tournament = SampleData.tournament
    let currentUserID = SampleData.currentUserID
    let handicaps: [String: HandicapRecord]

    /// Set when saving fails, so the golfer finds out before losing a round.
    private(set) var saveError: String?
    /// Cards entered on this phone, both in progress and submitted.
    private var myCards: [String: Scorecard] = [:]
    private let fileURL: URL

    init(
        service: HandicapService = MockHandicapService(),
        fileURL: URL = .applicationSupportDirectory.appending(path: "scorecards.json")
    ) {
        self.fileURL = fileURL
        handicaps = Dictionary(uniqueKeysWithValues: SampleData.players.map { ($0.id, service.record(for: $0)) })
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            myCards = try JSONDecoder().decode([String: Scorecard].self, from: Data(contentsOf: fileURL))
        } catch {
            saveError = "Your saved scores could not be opened."
        }
    }

    var currentWeek: Event { weeks[weeks.count - 1] }
    var indexes: [String: Double] { handicaps.mapValues(\.index) }

    func player(_ id: String) -> Player { players.first { $0.id == id }! }
    func team(for playerID: String) -> Team? { teams.first { $0.playerIDs.contains(playerID) } }

    // MARK: Scorecards

    func card(event: Event, playerID: String) -> Scorecard {
        myCards[key(event.id, playerID)]
            ?? SampleData.submittedCards.first { $0.eventID == event.id && $0.playerID == playerID }
            ?? Scorecard(eventID: event.id, playerID: playerID, holeCount: event.holeCount)
    }

    /// Saves one hole for several golfers. Submitted cards are locked.
    func saveHole(_ hole: Int, strokes: [String: Int], event: Event) {
        for (playerID, value) in strokes {
            var card = card(event: event, playerID: playerID)
            guard !card.isSubmitted, card.strokes.indices.contains(hole) else { continue }
            card.strokes[hole] = value
            myCards[key(event.id, playerID)] = card
        }
        save()
    }

    /// Submits everyone's card together, or nothing if any hole is missing.
    @discardableResult
    func submit(event: Event, playerIDs: [String]) -> Bool {
        let cards = playerIDs.map { card(event: event, playerID: $0) }.filter { !$0.isSubmitted }
        guard !cards.isEmpty, cards.allSatisfy(\.isComplete) else { return false }
        for var card in cards {
            card.submittedAt = .now
            myCards[key(event.id, card.playerID)] = card
        }
        save()
        return true
    }

    // MARK: Results

    func leaderboard(_ event: Event, by ranking: Scoring.Ranking = .net) -> [Scoring.LeaderboardRow] {
        let cards = event.playerIDs.map { card(event: event, playerID: $0) }
        return Scoring.leaderboard(event: event, cards: cards, indexes: indexes, by: ranking)
    }

    var standings: [Scoring.Standing] {
        Scoring.standings(teams: teams, results: weeks.flatMap { week in
            let board = leaderboard(week)
            return week.matchups.compactMap { matchup in
                Scoring.result(for: matchup, leaderboard: board).map { (matchup, $0) }
            }
        })
    }

    private func key(_ eventID: String, _ playerID: String) -> String { "\(eventID)/\(playerID)" }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(myCards).write(to: fileURL, options: .atomic)
            saveError = nil
        } catch {
            saveError = "Your scores could not be saved on this phone."
        }
    }
}
