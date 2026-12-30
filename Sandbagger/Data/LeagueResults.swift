import Foundation

/// What the League tab shows for one week or one team.
extension LeagueStore {
    /// Every week of the season, played or not.
    var season: [Event] { weeks + SampleData.comingWeeks }
    func isStillToCome(_ week: Event) -> Bool { !weeks.contains { $0.id == week.id } }
    /// The weeks up to and including this one, newest first.
    func weeks(through last: Event) -> [Event] { weeks.filter { $0.date <= last.date }.reversed() }

    var myTeam: Team? { playsInLeague ? team(for: currentUserID) : nil }

    /// Found by team, so it is right even when a substitute is playing.
    func matchup(of team: Team, in week: Event) -> Matchup? {
        week.matchups.first { $0.home.id == team.id || $0.away.id == team.id }
    }

    /// Who played for this team that week, substitutes included.
    func golfers(of team: Team, in week: Event) -> [String] {
        guard let matchup = matchup(of: team, in: week) else { return [] }
        return (matchup.home.id == team.id ? matchup.home : matchup.away).playerIDs
    }

    // MARK: Postponed matches

    var postponed: [(match: PostponedMatch, event: Event, matchup: Matchup)] {
        SampleData.postponed.compactMap { match in
            guard let event = weeks.first(where: { $0.id == match.eventID }),
                  let matchup = event.matchups.first(where: { $0.id == match.matchupID }) else { return nil }
            return (match, event, matchup)
        }
    }

    /// Whether this golfer's own team still has scores to submit for a week that has been played.
    func myTeamOwesScores(in week: Event) -> Bool {
        guard let team = myTeam, week.isOpenForScoring, let matchup = matchup(of: team, in: week),
              !SampleData.postponed.contains(where: { $0.matchupID == matchup.id }) else { return false }
        return golfers(of: team, in: week).contains { !card(event: week, playerID: $0).isSubmitted }
    }

    // MARK: In words

    /// Why a match has no result yet.
    func missing(from matchup: Matchup, in event: Event) -> String {
        if SampleData.postponed.contains(where: { $0.matchupID == matchup.id }) { return "Postponed, needs a new day" }
        let missing = matchup.playerIDs.filter { !card(event: event, playerID: $0).isSubmitted }
        if missing.count == matchup.playerIDs.count { return "No scores submitted yet" }
        return "Waiting for scores from \(missing.map { player($0).firstName }.formatted(.list(type: .and)))"
    }

    /// "Carlos won 3 holes and Michael won 1. 1 point."
    func explain(_ line: Scoring.PointLine, in matchup: Matchup) -> String {
        let isTeam = line.homePlayerID == nil
        let home = line.homePlayerID.map { player($0).firstName } ?? matchup.home.name
        let away = line.awayPlayerID.map { player($0).firstName } ?? matchup.away.name
        let homeWon = line.homePoints > 0, isTied = line.homePoints == line.awayPoints
        let (winner, loser) = homeWon ? (home, away) : (away, home)
        let (best, other) = homeWon ? (line.homeScore, line.awayScore) : (line.awayScore, line.homeScore)
        switch line.format {
        case .matchPlay:
            let inAll = isTeam ? " in all" : ""
            func holes(_ count: Int) -> String { count == 1 ? "1 hole" : "\(count) holes" }
            if isTied { return "\(home) and \(away) each won \(holes(best))\(inAll). Half a point each." }
            return "\(winner) won \(holes(best))\(inAll) and \(loser) won \(other). 1 point."
        case .netTotals:
            let total = isTeam ? " team total" : ""
            if isTied { return "\(home)\(total) and \(away)\(total) tied at \(best). Half a point each." }
            return "\(winner)\(total) (\(best)) beat \(loser)\(total) (\(other)). 1 point."
        }
    }
}
