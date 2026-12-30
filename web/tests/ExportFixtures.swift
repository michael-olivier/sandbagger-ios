// Writes what the app's own code works out, so the web preview can be checked against it. See web/README.md.
import Foundation

@MainActor func snapshot(_ store: LeagueStore) -> [String: Any] {
    func board(_ event: Event, _ ranking: Scoring.Ranking) -> [String] {
        store.leaderboard(event, by: ranking).map { "\($0.placeLabel) \($0.playerID) \($0.gross) \($0.handicap)" }
    }
    let events = store.weeks + SampleData.tournaments, all = events + SampleData.comingWeeks
    var out: [String: Any] = [
        "upcoming": store.upcoming.map(\.id),
        "nextRound": store.nextRound?.id ?? "",
        "lastRound": store.lastRound?.score ?? 0,
        "players": store.players.map(\.id),
        "standings": store.standings.map { "\($0.placeLabel) \($0.team.name) \(Scoring.pointsLabel($0.points)) \($0.record)" },
        "net": events.map { board($0, .net) }, "gross": events.map { board($0, .gross) },
    ]
    out["teams"] = store.teamLeaderboard(SampleData.fundraiser).map { "\($0.placeTitle) \($0.team.name) \($0.total)" }
    out["desk"] = store.tournaments.map { e in
        "\(e.id) $\(e.entryFee) \(e.playerIDs.count) $\(store.collected(in: e)) \(store.directs(e)) \(store.canSetUp(e)) \(store.toDo(for: e).joined(separator: ", "))"
    }
    out["results"] = store.weeks.flatMap { week in week.matchups.map { m in
        store.result(of: m, in: week).map { $0.lines.map { "\($0.homeScore)-\($0.awayScore)" }.joined(separator: " ")
            + " \(Scoring.pointsLabel($0.homePoints))-\(Scoring.pointsLabel($0.awayPoints))" } ?? "waiting"
    } }
    out["explained"] = store.weeks.flatMap { week in week.matchups.flatMap { m in
        store.result(of: m, in: week)?.lines.map { store.explain($0, in: m) } ?? [store.missing(from: m, in: week)]
    } }
    out["standingsByWeek"] = store.weeks.map { store.standings(through: $0).map { "\($0.placeTitle) \($0.team.name)" } }
    out["notes"] = all.flatMap { e in e.matchups.flatMap { store.strokeNotes(for: $0, in: e) } }
    out["outcomes"] = store.weeks.flatMap { e in e.playerIDs.map { id in
        store.outcomes(for: id, in: e).map { "\($0)" }.joined(separator: " ") } }
    out["handicaps"] = SampleData.everyone.map { p in
        let r = store.handicaps[p.id]!
        return String(format: "%.1f %.1f %.1f %d ", r.index, r.lowIndex, r.change, r.roundsThisYear)
            + r.recentRounds.map { "\($0.score)" }.joined(separator: " ")
    }
    out["corrections"] = store.corrections.map { "\(store.summary(of: $0)) \($0.reason.rawValue). \(store.effect(of: $0))" }
    out["unread"] = store.unreadCorrections.map(\.playerID)
    out["adjusted"] = store.weeks.flatMap { e in e.playerIDs.map { store.adjustment(of: $0, in: e) ?? "" } }
        + store.teams.map { store.adjustments(for: $0).joined(separator: ", ") }
    return out
}

@main struct ExportFixtures {
    @MainActor static func main() throws {
        var cases: [[String: Any]] = []
        // Every golfer, then Michael again with Dana filling in for Sarah.
        let runs: [(DemoProfile, [String: String])] = DemoProfile.demos.map { ($0, [:]) } + [(.leagueAndTournament, ["p1": "p19"])]
        for (number, run) in runs.enumerated() {
            let (profile, substitutes) = run
            let file = URL.temporaryDirectory.appending(path: UUID().uuidString).appending(path: "scorecards.json")
            let store = LeagueStore(profile: profile, fileURL: file)
            for (golfer, id) in substitutes { store.setSubstitute(store.player(id), for: golfer) }
            if substitutes.isEmpty { cases.append(["profile": profile.rawValue, "played": false, "expected": snapshot(store)]) }
            // Then with this golfer's own rounds entered, using made-up scores both sides can repeat.
            var entered: [[String: Any]] = []
            for event in [store.myWeek].compactMap({ $0 }) + store.myTournaments {
                let ids = event.matchup(for: store.currentUserID)?.playerIDs ?? event.team(of: store.currentUserID)?.playerIDs ?? [store.currentUserID]
                for hole in 0..<event.holeCount {
                    let strokes = Dictionary(uniqueKeysWithValues: ids.enumerated().map { seat, id in
                        (id, 3 + (hole * 7 + seat * 5 + number * 3 + hole * seat) % 4) })
                    store.saveHole(hole, strokes: strokes, event: event)
                    entered.append(["event": event.id, "hole": hole, "strokes": strokes])
                }
                store.submit(event: event, playerIDs: ids)
            }
            // The director changes three scores, one of them twice.
            var changes: [[String: Any]] = []
            if !substitutes.isEmpty {
                for (id, hole, strokes, reason) in [("p0", 0, 8, ScoreCorrection.Reason.ruling), ("p19", 4, 1, .typo), ("p0", 0, 7, .penalty)] {
                    store.correctScore(of: id, hole: hole, to: strokes, reason: reason, in: store.currentWeek)
                    changes.append(["player": id, "hole": hole, "to": strokes, "reason": reason.rawValue])
                }
            }
            var played: [String: Any] = ["profile": profile.rawValue, "played": true, "entered": entered, "expected": snapshot(store)]
            if !substitutes.isEmpty { played["substitutes"] = substitutes; played["changes"] = changes }
            cases.append(played)
            store.deleteSavedData()
        }
        let data = try JSONSerialization.data(withJSONObject: cases, options: [.sortedKeys, .prettyPrinted])
        FileHandle.standardOutput.write(data)
    }
}
