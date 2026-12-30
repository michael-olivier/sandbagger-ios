import SwiftUI

/// What opens on top of the League page.
enum LeagueSheet: Identifiable {
    case match(Event, Matchup), golfer(Event, String), team(Team), makeup(PostponedMatch), rules, contact(ContactTopic?)

    var id: String {
        switch self {
        case .match(let event, let matchup): "match/\(event.id)/\(matchup.id)"
        case .golfer(let event, let id): "golfer/\(event.id)/\(id)"
        case .team(let team): "team/\(team.id)"
        case .makeup(let match): "makeup/\(match.id)"
        case .rules: "rules"
        case .contact: "contact"
        }
    }
}

// MARK: Your Team

/// This golfer's own team: where it stands, the week's match, and everything it has played so far.
struct YourTeamBoard: View {
    let team: Team
    let event: Event
    @Binding var sheet: LeagueSheet?
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store

    private struct Match: Identifiable {
        let event: Event
        let matchup: Matchup
        var id: String { matchup.id }
    }
    private struct Score: Identifiable {
        let event: Event
        let row: Scoring.LeaderboardRow
        var id: String { "\(event.id)/\(row.playerID)" }
    }

    var body: some View {
        let isStillToCome = store.isStillToCome(event)
        if !isStillToCome, let standing = store.standings(through: event).first(where: { $0.team.id == team.id }) {
            StandingBanner(place: standing.place, placeTitle: standing.placeTitle, title: event.id == store.currentWeek.id ? "Current Standing" : "Standing after \(event.name)")
        }
        weekMatch
        if !isStillToCome {
            MakeupList(event: event, team: team, sheet: $sheet)
            let weeks = store.weeks(through: event)
            // This week's match has its own card above until its scores are in.
            let matches = weeks.compactMap { week in store.matchup(of: team, in: week).map { Match(event: week, matchup: $0) } }
                .filter { $0.event.id != store.currentWeek.id || store.result(of: $0.matchup, in: $0.event) != nil }
            if !matches.isEmpty {
                ListCard(title: "Match Results", items: matches) { match in
                    MatchRow(event: match.event, matchup: match.matchup, caption: "\(match.event.name.uppercased()) \u{2022} \(match.event.holesLabel)") {
                        sheet = .match(match.event, match.matchup)
                    }
                }
            }
            let scores = weeks.flatMap { week in
                let golfers = store.golfers(of: team, in: week)
                return store.leaderboard(week).filter { golfers.contains($0.playerID) }.map { Score(event: week, row: $0) }
            }
            if !scores.isEmpty {
                ListCard(title: "Individual Results", note: "Net score is on the right: strokes minus handicap.", items: scores) { score in
                    GolferRow(event: score.event, row: score.row, caption: "\(score.event.name) \u{2022} \(score.row.gross) strokes") {
                        sheet = .golfer(score.event, score.row.playerID)
                    }
                }
            }
        }
    }

    @ViewBuilder private var weekMatch: some View {
        let isPostponed = store.postponed.contains { $0.event.id == event.id && $0.matchup.id == store.matchup(of: team, in: event)?.id }
        if let matchup = event.matchup(for: store.currentUserID) {
            if !isPostponed { MatchupCard(event: event, matchup: matchup, onPlay: onPlay) }
        } else if let matchup = store.matchup(of: team, in: event) {
            // A substitute is playing, so there is nothing here for this golfer to score.
            if let substitute = store.substitute(for: store.currentUserID) {
                Label("\(substitute.name) is playing for you this week", systemImage: "info.circle.fill").font(.body2Bold).card()
            }
            if store.result(of: matchup, in: event) == nil {
                ListCard(title: "Your Team's Match", items: [matchup]) { matchup in
                    MatchRow(event: event, matchup: matchup) { sheet = .match(event, matchup) }
                }
            }
        }
    }
}

/// Where a team or golfer stands. The top three get a medal.
struct StandingBanner: View {
    let place: Int
    let placeTitle: String
    let title: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let medal: Color? = switch place {
        case 1: .gold
        case 2: .silver
        case 3: .bronze
        default: nil
        }
        HStack(spacing: 8) {
            if let medal { Medal(place: place, color: medal) }
            VStack(spacing: 2) {
                Text(title).font(.caption)
                Text(placeTitle).font(.heading3)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            // Large text needs the room more than a second medal does.
            if let medal, !typeSize.isAccessibilitySize { Medal(place: place, color: medal) }
        }
        .foregroundStyle(medal == nil ? .white : .brandDark)
        .padding(16)
        .cardSurface(medal == nil ? .brandDark : .white)
        .accessibilityElement(children: .combine)
    }
}

private struct Medal: View {
    let place: Int
    let color: Color

    var body: some View {
        Image("ScoreIcons/medal").resizable().frame(width: 60, height: 60).foregroundStyle(color)
            .overlay { Text("\(place)").font(.interFixed(18, .bold)).foregroundStyle(Color.brandDark).offset(y: -1) }
            .accessibilityHidden(true)
    }
}

// MARK: Results

/// The whole league's week.
struct ResultsBoard: View {
    let event: Event
    @Binding var sheet: LeagueSheet?
    @Environment(LeagueStore.self) private var store

    var body: some View {
        if store.isStillToCome(event) {
            ListCard(title: "Matches", note: "\(event.holesLabel) at \(event.course.name)", items: event.matchups) { matchup in
                Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.body2).listRow()
            }
        } else {
            MakeupList(event: event, sheet: $sheet)
            ListCard(title: "Match Results", items: event.matchups) { matchup in
                MatchRow(event: event, matchup: matchup, isMine: isMine(matchup)) { sheet = .match(event, matchup) }
            }
            let rows = store.leaderboard(event)
            if rows.isEmpty {
                Text("No scores have been submitted yet.").font(.body2).card()
            } else {
                ListCard(title: "Individual Results", note: "Net score is on the right: strokes minus handicap. Lowest wins.", items: rows) { row in
                    GolferRow(event: event, row: row, caption: "\(row.gross) strokes, \(row.handicap) handicap") {
                        sheet = .golfer(event, row.playerID)
                    }
                }
            }
        }
    }

    private func isMine(_ matchup: Matchup) -> Bool {
        store.myTeam.map { [matchup.home.id, matchup.away.id].contains($0.id) } ?? false
    }
}

// MARK: Standings

struct StandingsBoard: View {
    @Binding var sheet: LeagueSheet?
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let owesScores = store.myTeamOwesScores(in: store.currentWeek)
        ListCard(title: "Team Standings", note: "Through \(store.currentWeek.name). Tap a team to see every week.", items: store.standings) { row in
            Button { sheet = .team(row.team) } label: {
                HStack(spacing: 12) {
                    Text(row.placeLabel).font(.body1Bold).frame(minWidth: 32, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.team.name).font(.body2Bold)
                        Text(row.record).font(.caption).foregroundStyle(.softText)
                        if owesScores, row.team.id == store.myTeam?.id { MissingScoresLabel(text: "\(store.currentWeek.name) scores missing") }
                        ForEach(store.adjustments(for: row.team), id: \.self) { Text($0).font(.captionMedium) }
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 0) {
                        Text(Scoring.pointsLabel(row.points)).font(.heading3).monospacedDigit()
                        Text(row.points > 0 && row.points <= 1 ? "Point" : "Points").font(.caption).foregroundStyle(.softText)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(RowButtonStyle(isMine: row.team.id == store.myTeam?.id, needsAttention: owesScores && row.team.id == store.myTeam?.id))
        }
    }
}

// MARK: Rows

/// Two teams and the points each won, or why there are none yet.
struct MatchRow: View {
    let event: Event
    let matchup: Matchup
    var caption: String?
    var isMine = false
    let onOpen: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let result = store.result(of: matchup, in: event)
        let needsScores = store.myTeam.map { [matchup.home.id, matchup.away.id].contains($0.id) } == true && store.myTeamOwesScores(in: event)
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 4) {
                if let caption { Text(caption).font(.caption).foregroundStyle(.softText) }
                MatchPoints(event: event, matchup: matchup)
                if needsScores {
                    MissingScoresLabel(text: store.missing(from: matchup, in: event))
                } else if result == nil {
                    Text(store.missing(from: matchup, in: event)).font(.caption).foregroundStyle(.softText)
                }
                if !store.corrections(in: event, for: matchup.playerIDs).isEmpty {
                    Label("Score adjusted", systemImage: "pencil.circle.fill").font(.captionMedium)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(RowButtonStyle(isMine: isMine, needsAttention: needsScores))
    }
}

/// Says why a row has the warning color.
private struct MissingScoresLabel: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill").font(.captionMedium).foregroundStyle(Color.warningText)
    }
}

/// Both teams, one above the other, with their points on the right. The winner is bold.
struct MatchPoints: View {
    let event: Event
    let matchup: Matchup
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let result = store.result(of: matchup, in: event)
        VStack(spacing: 4) {
            line(matchup.home.name, result?.homePoints, against: result?.awayPoints)
            line(matchup.away.name, result?.awayPoints, against: result?.homePoints)
        }
    }

    private func line(_ name: String, _ points: Double?, against other: Double?) -> some View {
        let isWinner = (points ?? 0) > (other ?? 0)
        return HStack {
            Text(name)
            if isWinner {
                Image(systemName: "checkmark.circle.fill").font(.caption).foregroundStyle(Color.brandGreen).accessibilityLabel("Winner")
            }
            Spacer()
            if let points { Text(Scoring.pointsLabel(points)).monospacedDigit() }
        }
        .font(isWinner ? .body2Bold : .body2)
    }
}

/// One golfer's place and net score for a league week or a tournament.
struct GolferRow: View {
    let event: Event
    let row: Scoring.LeaderboardRow
    let caption: String
    let onOpen: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 12) {
                Text(row.placeLabel).font(.body1Bold).frame(minWidth: 40, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(row.playerID).name).font(.body2Bold)
                    if store.isSubstitute(row.playerID, in: event) { Text("Substitute").font(.captionMedium) }
                    Text(caption).font(.caption).foregroundStyle(.softText)
                    if let adjustment = store.adjustment(of: row.playerID, in: event) { Text(adjustment).font(.captionMedium) }
                }
                Spacer(minLength: 0)
                Text("\(row.net)").font(.heading3).monospacedDigit().accessibilityLabel("\(row.net) net")
            }
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(RowButtonStyle(isMine: row.playerID == store.currentUserID))
    }
}

/// Matches that still need a new day. They stay listed on the current week until they are played.
struct MakeupList: View {
    let event: Event
    /// Only this team's matches, or everyone's.
    var team: Team?
    @Binding var sheet: LeagueSheet?
    @Environment(LeagueStore.self) private var store

    private struct Item: Identifiable {
        let match: PostponedMatch
        let event: Event
        let matchup: Matchup
        var id: String { match.id }
    }

    var body: some View {
        let items = store.postponed.map { Item(match: $0.match, event: $0.event, matchup: $0.matchup) }.filter { item in
            (event.id == store.currentWeek.id || event.id == item.event.id)
                && (team.map { [item.matchup.home.id, item.matchup.away.id].contains($0.id) } ?? true)
        }
        if !items.isEmpty {
            ListCard(title: "Schedule Makeup", items: items) { item in
                Button { sheet = .makeup(item.match) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(item.matchup.home.name) vs. \(item.matchup.away.name)").font(.body2Bold)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) { facts(item) }
                            VStack(alignment: .leading, spacing: 6) { facts(item) }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(RowButtonStyle())
            }
        }
    }

    @ViewBuilder private func facts(_ item: Item) -> some View {
        StatusBadge(title: "Reschedule", kind: .warning)
        Text("From \(item.event.name), \(item.event.date.formatted(.dateTime.month().day()))").font(.caption).foregroundStyle(.softText)
    }
}
