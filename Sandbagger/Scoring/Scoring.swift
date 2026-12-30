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

    /// The most strokes that can be entered on a league hole: double par.
    static func leagueMaximum(par: Int) -> Int { par * 2 }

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
        var placeTitle: String { Scoring.placeTitle(place, isTied: isTied) }
    }

    enum Ranking { case net, gross }

    /// "3rd Place" or "Tied for 3rd Place".
    static func placeTitle(_ place: Int, isTied: Bool) -> String { (isTied ? "Tied for " : "") + ordinal(place) + " Place" }

    /// Ranks submitted scorecards only. Equal scores share a place.
    static func leaderboard(
        event: Event, cards: [Scorecard], indexes: [String: Double], by ranking: Ranking
    ) -> [LeaderboardRow] {
        let score: (LeaderboardRow) -> Int = { ranking == .net ? $0.net : $0.gross }
        var rows = cards.compactMap { card -> LeaderboardRow? in
            guard card.eventID == event.id, card.isSubmitted, let gross = card.gross,
                  // Guests have no handicap, so they can only be ranked by gross.
                  let index = indexes[card.playerID] ?? (ranking == .gross ? 0 : nil) else { return nil }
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

    // MARK: Team best ball

    /// The lowest score on each hole. `nil` where nobody has one yet.
    static func bestBall(_ cards: [[Int?]]) -> [Int?] {
        (cards.first ?? []).indices.map { hole in cards.compactMap { $0[hole] }.min() }
    }

    struct TeamRow: Identifiable, Hashable {
        let team: Team
        let total: Int
        var place = 0
        var isTied = false

        var id: String { team.id }
        var placeLabel: String { isTied ? "T\(place)" : "\(place)" }
        var placeTitle: String { Scoring.placeTitle(place, isTied: isTied) }
    }

    /// Ranks teams by total best ball, with no handicaps. A team is listed once everyone on it has submitted.
    static func teamLeaderboard(event: Event, cards: [Scorecard]) -> [TeamRow] {
        var rows = event.teams.compactMap { team -> TeamRow? in
            let own = cards.filter { $0.eventID == event.id && team.playerIDs.contains($0.playerID) && $0.isSubmitted && $0.isComplete }
            guard own.count == team.playerIDs.count else { return nil }
            return TeamRow(team: team, total: bestBall(own.map(\.strokes)).compactMap { $0 }.reduce(0, +))
        }
        rows.sort { ($0.total, $0.team.name) < ($1.total, $1.team.name) }
        for i in rows.indices {
            rows[i].place = (rows.firstIndex { $0.total == rows[i].total } ?? i) + 1
            rows[i].isTied = rows.count { $0.total == rows[i].total } > 1
        }
        return rows
    }

    // MARK: League matches

    /// "2", "1½" or "½". Points only ever come in halves.
    static func pointsLabel(_ points: Double) -> String {
        let whole = Int(points)
        guard points > Double(whole) else { return "\(whole)" }
        return whole == 0 ? "½" : "\(whole)½"
    }

    /// "1st", "2nd", "11th".
    static func ordinal(_ number: Int) -> String {
        let isTeen = 11...13 ~= number % 100
        return "\(number)" + (isTeen ? "th" : [1: "st", 2: "nd", 3: "rd"][number % 10] ?? "th")
    }

    /// How many holes a golfer played under par, at par, 1 over, and 2 or more over.
    static func tally(_ strokes: [Int], pars: [Int]) -> (under: Int, par: Int, bogey: Int, more: Int) {
        let over = zip(strokes, pars).map { $0 - $1 }
        return (over.count { $0 < 0 }, over.count { $0 == 0 }, over.count { $0 == 1 }, over.count { $0 > 1 })
    }

    enum HoleOutcome: Hashable {
        case won, lost, tied
        /// Played, with no opponent's score on this phone to compare it to.
        case played
        case notPlayed
    }

    /// Handicap strokes a golfer gets on each hole against one opponent.
    /// The higher handicap gets the difference, one stroke at a time, starting on the hardest hole being played.
    static func strokesReceived(handicap: Int, against opponent: Int, holes: [Hole]) -> [Int] {
        let extra = max(0, handicap - opponent)
        return holes.map { hole in
            let harder = holes.count { $0.strokeIndex < hole.strokeIndex }
            return extra / holes.count + (harder < extra % holes.count ? 1 : 0)
        }
    }

    /// How a golfer did on each hole against their opponent, once handicap strokes are taken off.
    static func holeOutcomes(
        _ mine: [Int?], against theirs: [Int?]?, myStrokes: [Int], theirStrokes: [Int]
    ) -> [HoleOutcome] {
        mine.indices.map { hole in
            guard let score = mine[hole] else { return .notPlayed }
            guard let theirs, theirs.indices.contains(hole), let other = theirs[hole] else { return .played }
            let net = score - myStrokes[hole], otherNet = other - theirStrokes[hole]
            return net < otherNet ? .won : net > otherNet ? .lost : .tied
        }
    }

    struct PointLine: Identifiable, Hashable {
        /// `nil` for the team point.
        let homePlayerID: String?
        let awayPlayerID: String?
        /// Holes won in match play, or net strokes.
        let homeScore: Int
        let awayScore: Int
        let format: LeagueFormat

        var id: String { homePlayerID ?? "team" }
        /// A tie gives half a point to each side.
        var homePoints: Double { points(homeScore, against: awayScore) }
        var awayPoints: Double { points(awayScore, against: homeScore) }

        private func points(_ score: Int, against other: Int) -> Double {
            score == other ? 0.5 : isBetter(score, than: other) ? 1 : 0
        }

        private func isBetter(_ score: Int, than other: Int) -> Bool {
            format == .matchPlay ? score > other : score < other
        }
    }

    struct MatchResult: Hashable {
        let lines: [PointLine]
        var homePoints: Double { lines.reduce(0) { $0 + $1.homePoints } }
        var awayPoints: Double { lines.reduce(0) { $0 + $1.awayPoints } }
    }

    /// One point for each pair of golfers and one for the teams.
    /// Returns `nil` until every golfer in the match has submitted.
    static func result(
        for matchup: Matchup, event: Event, cards: [Scorecard], indexes: [String: Double],
        holes: (String) -> [Hole]
    ) -> MatchResult? {
        let submitted = Dictionary(uniqueKeysWithValues: cards.filter { $0.isSubmitted && $0.isComplete }.map { ($0.playerID, $0) })
        func handicap(_ id: String) -> Int {
            courseHandicap(index: indexes[id] ?? 0, course: event.course, holeCount: event.holeCount)
        }
        var lines: [PointLine] = []
        for pair in matchup.pairings {
            guard let home = submitted[pair.home], let away = submitted[pair.away],
                  let homeGross = home.gross, let awayGross = away.gross else { return nil }
            let homeHandicap = handicap(pair.home), awayHandicap = handicap(pair.away)
            var score = (home: homeGross - homeHandicap, away: awayGross - awayHandicap)
            if event.format == .matchPlay {
                let outcomes = holeOutcomes(
                    home.strokes, against: away.strokes,
                    myStrokes: strokesReceived(handicap: homeHandicap, against: awayHandicap, holes: holes(pair.home)),
                    theirStrokes: strokesReceived(handicap: awayHandicap, against: homeHandicap, holes: holes(pair.away)))
                score = (outcomes.count { $0 == .won }, outcomes.count { $0 == .lost })
            }
            lines.append(PointLine(
                homePlayerID: pair.home, awayPlayerID: pair.away,
                homeScore: score.home, awayScore: score.away, format: event.format))
        }
        lines.append(PointLine(
            homePlayerID: nil, awayPlayerID: nil,
            homeScore: lines.reduce(0) { $0 + $1.homeScore },
            awayScore: lines.reduce(0) { $0 + $1.awayScore }, format: event.format))
        return MatchResult(lines: lines)
    }

    struct Standing: Identifiable, Hashable {
        let team: Team
        var points = 0.0
        var wins = 0
        var losses = 0
        var ties = 0
        var place = 0
        var isTied = false

        var id: String { team.id }
        var record: String {
            "\(wins) won, \(losses) lost" + (ties > 0 ? ", \(ties) tied" : "")
        }
        var placeLabel: String { isTied ? "T\(place)" : "\(place)" }
        var placeTitle: String { Scoring.placeTitle(place, isTied: isTied) }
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
            let isSame = { (row: Standing) in row.points == rows[i].points && row.wins == rows[i].wins }
            let place = (rows.firstIndex(where: isSame) ?? i) + 1, isTied = rows.count(where: isSame) > 1
            rows[i].place = place
            rows[i].isTied = isTied
        }
        return rows
    }
}
