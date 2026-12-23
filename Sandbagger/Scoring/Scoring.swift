import Foundation

/// All golf math lives here so it can be tested without any screens.
enum Scoring {
    static let strokeRange = 1...15

    /// Strokes a golfer receives for the round.
    /// Nine holes uses half the 18-hole course handicap, rounded.
    static func courseHandicap(index: Double, course: Course, holeCount: Int) -> Int {
        let full = (index * course.slope / 113 + (course.rating - Double(course.par))).rounded()
        return holeCount == 9 ? Int((full / 2).rounded()) : Int(full)
    }

    static func toPar(_ score: Int, par: Int) -> String {
        let difference = score - par
        if difference == 0 { return "E" }
        return difference > 0 ? "+\(difference)" : "\(difference)"
    }

    static func holeName(strokes: Int, par: Int) -> String {
        if strokes == 1 { return "Hole in one" }
        return switch strokes - par {
        case ...(-3): "Albatross"
        case -2: "Eagle"
        case -1: "Birdie"
        case 0: "Par"
        case 1: "Bogey"
        case 2: "Double bogey"
        case 3: "Triple bogey"
        default: "\(strokes - par) over par"
        }
    }

    // MARK: Leaderboards

    struct LeaderboardRow: Identifiable, Hashable {
        let playerID: String
        let gross: Int
        let handicap: Int
        var place = 0
        var isTied = false

        var id: String { playerID }
        var net: Int { gross - handicap }
        var placeLabel: String { isTied ? "T\(place)" : "\(place)" }
    }

    enum Ranking: String, CaseIterable, Identifiable {
        case net = "Net", gross = "Gross"
        var id: Self { self }
    }

    /// Ranks submitted scorecards only. Equal scores share a place.
    static func leaderboard(
        event: Event, cards: [Scorecard], indexes: [String: Double], by ranking: Ranking
    ) -> [LeaderboardRow] {
        let score: (LeaderboardRow) -> Int = { ranking == .net ? $0.net : $0.gross }
        var rows = cards.compactMap { card -> LeaderboardRow? in
            guard card.eventID == event.id, card.isSubmitted, let gross = card.gross,
                  let index = indexes[card.playerID] else { return nil }
            return LeaderboardRow(
                playerID: card.playerID, gross: gross,
                handicap: courseHandicap(index: index, course: event.course, holeCount: event.holeCount))
        }
        rows.sort { (score($0), $0.playerID) < (score($1), $1.playerID) }
        for i in rows.indices {
            rows[i].place = (rows.firstIndex { score($0) == score(rows[i]) } ?? i) + 1
            rows[i].isTied = rows.count { score($0) == score(rows[i]) } > 1
        }
        return rows
    }

    // MARK: League matches

    struct PointLine: Identifiable, Hashable {
        /// `nil` for the team total point.
        let homePlayerID: String?
        let awayPlayerID: String?
        let homeNet: Int
        let awayNet: Int

        var id: String { homePlayerID ?? "team" }
        /// Lower net wins the point. A tie gives no point to either side.
        var homePoints: Int { homeNet < awayNet ? 1 : 0 }
        var awayPoints: Int { awayNet < homeNet ? 1 : 0 }
    }

    struct MatchResult: Hashable {
        let lines: [PointLine]
        var homePoints: Int { lines.reduce(0) { $0 + $1.homePoints } }
        var awayPoints: Int { lines.reduce(0) { $0 + $1.awayPoints } }
    }

    /// Returns `nil` until every golfer in the match has submitted.
    static func result(for matchup: Matchup, leaderboard: [LeaderboardRow]) -> MatchResult? {
        let nets = Dictionary(uniqueKeysWithValues: leaderboard.map { ($0.playerID, $0.net) })
        guard matchup.playerIDs.allSatisfy({ nets[$0] != nil }) else { return nil }
        var lines = matchup.pairings.map {
            PointLine(homePlayerID: $0.home, awayPlayerID: $0.away,
                      homeNet: nets[$0.home]!, awayNet: nets[$0.away]!)
        }
        lines.append(PointLine(
            homePlayerID: nil, awayPlayerID: nil,
            homeNet: lines.reduce(0) { $0 + $1.homeNet },
            awayNet: lines.reduce(0) { $0 + $1.awayNet }))
        return MatchResult(lines: lines)
    }

    struct Standing: Identifiable, Hashable {
        let team: Team
        var points = 0
        var wins = 0
        var losses = 0
        var ties = 0
        var place = 0

        var id: String { team.id }
        var record: String {
            "\(wins) won, \(losses) lost" + (ties > 0 ? ", \(ties) tied" : "")
        }
    }

    static func standings(teams: [Team], results: [(Matchup, MatchResult)]) -> [Standing] {
        var table = Dictionary(uniqueKeysWithValues: teams.map { ($0.id, Standing(team: $0)) })
        for (matchup, result) in results {
            for (team, ours, theirs) in [
                (matchup.home, result.homePoints, result.awayPoints),
                (matchup.away, result.awayPoints, result.homePoints),
            ] {
                table[team.id]?.points += ours
                if ours > theirs { table[team.id]?.wins += 1 }
                else if ours < theirs { table[team.id]?.losses += 1 }
                else { table[team.id]?.ties += 1 }
            }
        }
        var rows = table.values.sorted {
            ($1.points, $1.wins, $0.team.name) < ($0.points, $0.wins, $1.team.name)
        }
        for i in rows.indices {
            rows[i].place = (rows.firstIndex { $0.points == rows[i].points && $0.wins == rows[i].wins } ?? i) + 1
        }
        return rows
    }
}
