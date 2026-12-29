import Foundation

/// A submitted score the league director changed. Kept forever, so everyone can see what happened and why.
struct ScoreCorrection: Codable, Hashable, Identifiable, Sendable {
    enum Reason: String, Codable, CaseIterable, Sendable {
        case typo = "Wrong number entered"
        case penalty = "Penalty strokes missed"
        case ruling = "Rules decision"
    }

    let id: String
    let eventID: String
    let playerID: String
    /// Counted from 0.
    let hole: Int
    let from: Int
    let to: Int
    let reason: Reason
    let directorID: String
    let date: Date
}

/// What is saved: the changes made on this phone, and the ones this golfer has read about.
struct CorrectionLog: Codable, Sendable {
    var corrections: [ScoreCorrection] = []
    var readIDs: Set<String> = []
}

extension LeagueStore {
    /// Every change so far, oldest first.
    var corrections: [ScoreCorrection] { SampleData.corrections + correctionLog.corrections }

    func corrections(in event: Event, for playerIDs: [String]) -> [ScoreCorrection] {
        corrections.filter { $0.eventID == event.id && playerIDs.contains($0.playerID) }
    }

    /// Changes to this golfer's own match they haven't read about yet. Both teams are told, including anyone who had a substitute.
    var unreadCorrections: [ScoreCorrection] {
        corrections.filter { correction in
            guard !correctionLog.readIDs.contains(correction.id), let (_, matchup) = match(of: correction) else { return false }
            let teamIDs = [matchup.home.id, matchup.away.id]
            return matchup.playerIDs.contains(currentUserID)
                || playsInLeague && teams.contains { teamIDs.contains($0.id) && $0.playerIDs.contains(currentUserID) }
        }
    }

    func match(of correction: ScoreCorrection) -> (event: Event, matchup: Matchup)? {
        guard let event = weeks.first(where: { $0.id == correction.eventID }),
              let matchup = event.matchup(for: correction.playerID) else { return nil }
        return (event, matchup)
    }

    // MARK: In words

    /// "Pat Dolan, the league director, changed James Park's score on hole 2 from 5 to 6."
    func summary(of correction: ScoreCorrection) -> String {
        let hole = match(of: correction)?.event.holes[correction.hole].number ?? correction.hole + 1
        return "\(player(correction.directorID).name), the league director, changed \(player(correction.playerID).name)'s score on hole \(hole) from \(correction.from) to \(correction.to)."
    }

    /// What the change did to the match.
    func effect(of correction: ScoreCorrection) -> String {
        guard let (event, matchup) = match(of: correction),
              case let changes = corrections(in: event, for: matchup.playerIDs),
              let index = changes.firstIndex(of: correction),
              let before = result(of: matchup, in: event, undoing: Array(changes[index...])),
              let after = result(of: matchup, in: event, undoing: Array(changes[(index + 1)...]))
        else { return "The match is still waiting for scores." }
        func points(_ result: Scoring.MatchResult) -> String {
            "\(matchup.home.name) \(Scoring.pointsLabel(result.homePoints)), \(matchup.away.name) \(Scoring.pointsLabel(result.awayPoints))"
        }
        if before.homePoints == after.homePoints { return "The match points stayed the same: \(points(after))." }
        return "Match points before: \(points(before)).\nMatch points now: \(points(after))."
    }

    /// "Adjusted, was 40 strokes". `nil` when nobody has changed this card.
    func adjustment(of playerID: String, in event: Event) -> String? {
        let changes = corrections(in: event, for: [playerID])
        guard !changes.isEmpty, let gross = card(event: event, playerID: playerID).gross else { return nil }
        let original = gross + changes.reduce(0) { $0 + $1.from - $1.to }
        return original == gross ? "Adjusted, total unchanged" : "Adjusted, was \(original) strokes"
    }

    /// "Week 3 score change: +1 point", for each week a change moved this team in the standings.
    func adjustments(for team: Team) -> [String] {
        weeks.compactMap { week in
            guard let matchup = week.matchups.first(where: { $0.home.id == team.id || $0.away.id == team.id }),
                  case let changes = corrections(in: week, for: matchup.playerIDs), !changes.isEmpty,
                  let before = result(of: matchup, in: week, undoing: changes), let after = result(of: matchup, in: week)
            else { return nil }
            let gain = matchup.home.id == team.id ? after.homePoints - before.homePoints : after.awayPoints - before.awayPoints
            guard gain != 0 else { return nil }
            return "\(week.name) score change: \(gain > 0 ? "+" : "\u{2212}")\(Scoring.pointsLabel(abs(gain))) \(abs(gain) <= 1 ? "point" : "points")"
        }
    }
}
