import SwiftUI

/// What opens on top of the Tournaments page.
enum TournamentSheet: Identifiable {
    case golfer(Event, String), team(Event, Team), rules(Event), contact(Event)

    var id: String {
        switch self {
        case .golfer(let event, let id): "golfer/\(event.id)/\(id)"
        case .team(let event, let team): "team/\(event.id)/\(team.id)"
        case .rules: "rules"
        case .contact: "contact"
        }
    }
}

// MARK: Your Round or Your Team

/// Where this golfer or their team stands, what to do next, and how the tournament is won.
struct YourTournamentBoard: View {
    let event: Event
    @Binding var sheet: TournamentSheet?
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let id = store.currentUserID
        if let row = store.teamLeaderboard(event).first(where: { $0.team.playerIDs.contains(id) }) {
            StandingBanner(place: row.place, placeTitle: row.placeTitle, title: "Current Standing")
        } else if !event.isTeamTournament, let row = store.leaderboard(event).first(where: { $0.playerID == id }) {
            StandingBanner(place: row.place, placeTitle: row.placeTitle, title: "Current Standing")
        }
        TournamentCard(event: event, onPlay: onPlay) {
            if let team = event.team(of: id) { sheet = .team(event, team) } else { sheet = .golfer(event, id) }
        }
        ListCard(title: "How It Works", note: explanation, items: facts) { FactRow(fact: $0) }
    }

    private var explanation: String {
        if event.isTeamTournament { return "Everyone plays their own ball. On each hole, only your team's lowest score counts. The lowest total wins." }
        return "Your net score is your strokes minus your handicap strokes. The lowest net score wins."
    }

    private var facts: [Fact] {
        let own = event.isTeamTournament
            ? [Fact(name: "Handicaps", value: "Not used")] + (event.cause.map { [Fact(name: "Raises money for", value: $0)] } ?? [])
            : [Fact(name: "Your handicap strokes", value: "\(store.handicapStrokes(of: store.currentUserID, in: event))")]
        let owed = store.owed(by: store.currentUserID, in: event)
        return [Fact(name: "Scoring", value: event.tournamentFormat.title)] + own
            + [Fact(name: "Your entry fee", value: "$\(event.entryFee), \(owed > 0 ? "not paid yet" : "paid")")]
            + [Fact(name: "Course", value: event.course.name), Fact(name: "Holes", value: "\(event.holeCount)")]
    }
}

/// This golfer's round, or their team's, from first tee to final result. Looks like the league's `MatchupCard`.
struct TournamentCard: View {
    let event: Event
    let onPlay: () -> Void
    let onScorecard: () -> Void
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let status = store.status(of: event), team = event.team(of: store.currentUserID)
        let golfers = team?.playerIDs ?? [store.currentUserID]
        let isStacked = typeSize >= .xxLarge
        VStack(alignment: .leading, spacing: 24) {
            let top = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
            top {
                switch status {
                case .ready: StatusBadge(title: "Not started", kind: .neutral)
                case .underway: StatusBadge(title: "Live", kind: .success)
                case .done: StatusBadge(title: "Complete", kind: .info)
                }
                if !isStacked { Spacer(minLength: 8) }
                Text(place(status)).font(.caption).foregroundStyle(Color.brandGreen)
            }
            .accessibilityElement(children: .combine)
            VStack(spacing: 4) {
                Text(team?.name ?? store.me.name).font(.heading3).accessibilityAddTraits(.isHeader)
                if let note = note(status, golfers: golfers) { Text(note).font(.caption).foregroundStyle(.softText) }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            if team != nil {
                LazyVGrid(columns: Array(repeating: GridItem(alignment: .leading), count: isStacked ? 1 : 2), alignment: .leading, spacing: 16) {
                    ForEach(golfers, id: \.self) { id in
                        HStack(spacing: 8) {
                            Avatar(player: store.player(id))
                            Text(store.player(id).firstName).font(.body2Bold).foregroundStyle(Color.neutral900)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            buttons(status, golfers: golfers, isStacked: isStacked).padding(.vertical, -SmallButtonStyle.extraReach)
        }
        .padding(24)
        .cardSurface()
    }

    private func buttons(_ status: PlayStatus, golfers: [String], isStacked: Bool) -> some View {
        let layout = isStacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 12))
        let play: String? = switch status {
        case .done: nil
        case .underway(_, let hole): hole == nil ? "Review and Submit" : "Resume Scoring"
        case .ready: "Start Round"
        }
        let hasScores = golfers.contains { store.card(event: event, playerID: $0).strokes.contains { $0 != nil } }
        return layout {
            if let play {
                Button(play, action: onPlay).buttonStyle(SmallButtonStyle())
                    .disabled(!event.isOpenForScoring)
                    .accessibilityLabel("\(play), \(event.name)")
            }
            // One golfer's sheet explains a finished score, so it waits for one.
            if hasScores, event.isTeamTournament || status == .done {
                Button("View Scorecard", action: onScorecard)
                    .buttonStyle(SmallButtonStyle(isPrimary: play == nil, isWide: play == nil || isStacked))
            }
        }
    }

    /// The hole being played, or when the round is.
    private func place(_ status: PlayStatus) -> String {
        let day = event.date.formatted(.dateTime.weekday().month().day())
        switch status {
        case .underway(let session, let number):
            guard let index = event.holes.firstIndex(where: { $0.number == number }) else { return "Every hole is scored" }
            return "Hole \(event.holes[index].number) \u{2022} \(event.parLabel(index, for: session.playerIDs.map(store.player)))"
        case .ready: return "\(day) \u{2022} \(event.date.formatted(date: .omitted, time: .shortened))"
        case .done: return day
        }
    }

    private func note(_ status: PlayStatus, golfers: [String]) -> String? {
        switch status {
        case .ready where !event.isOpenForScoring: return "You can enter scores on the day of the round"
        case .ready: return event.isTeamTournament ? "One person can keep score for the whole team" : nil
        case .underway: return "You're keeping score"
        case .done:
            if let row = store.teamLeaderboard(event).first(where: { $0.team.playerIDs == golfers }) {
                return "\(row.total) strokes, team best ball"
            }
            return store.leaderboard(event).first { $0.playerID == golfers.first }
                .map { "\($0.gross) strokes \u{2212} \($0.handicap) handicap = \($0.net) net" }
        }
    }
}

// MARK: Leaderboard

/// Submitted scores only, best first.
struct TournamentLeaders: View {
    let event: Event
    @Binding var sheet: TournamentSheet?
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let teams = store.teamLeaderboard(event), golfers = store.leaderboard(event)
        if event.isTeamTournament ? teams.isEmpty : golfers.isEmpty {
            Text("No scores have been submitted yet.").font(.body2).card()
        } else if event.isTeamTournament {
            ListCard(title: "Leaderboard", note: "Each team's total is on the right, with no handicaps. Lowest wins. Tap a team to see which scores counted.", items: teams) { row in
                Button { sheet = .team(event, row.team) } label: { teamRow(row) }
                    .buttonStyle(RowButtonStyle(isMine: row.team.playerIDs.contains(store.currentUserID)))
            }
            waiting(event.teams.filter { team in !teams.contains { $0.team == team } }.map(\.name))
        } else {
            ListCard(title: "Leaderboard", note: "Net score is on the right: strokes minus handicap. Lowest wins.", items: golfers) { row in
                GolferRow(event: event, row: row, caption: "\(row.gross) strokes, \(row.handicap) handicap") {
                    sheet = .golfer(event, row.playerID)
                }
            }
            waiting(store.owing(event).map { store.player($0).name })
        }
    }

    private func teamRow(_ row: Scoring.TeamRow) -> some View {
        HStack(spacing: 12) {
            Text(row.placeLabel).font(.body1Bold).frame(minWidth: 40, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.team.name).font(.body2Bold)
                Text(row.team.playerIDs.map { store.player($0).firstName }.formatted(.list(type: .and))).font(.caption).foregroundStyle(.softText)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Text("\(row.total)").font(.heading3).monospacedDigit().accessibilityLabel("\(row.total) strokes")
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func waiting(_ names: [String]) -> some View {
        if !names.isEmpty {
            Text("Still waiting for scores from \(names.formatted(.list(type: .and))).").font(.caption).foregroundStyle(.softText)
        }
    }
}

// MARK: Players

struct TournamentPlayers: View {
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        if event.isTeamTournament {
            let teamless = store.playersWithoutTeam(in: event)
            // This golfer's own team first.
            let mine = event.team(of: store.currentUserID)
            ForEach([mine].compactMap { $0 } + event.teams.filter { $0 != mine }) { team in
                ListCard(title: team.name, note: team == mine ? "Your team" : nil, items: team.playerIDs.map(store.player)) { player in
                    HStack(spacing: 12) {
                        Avatar(player: player)
                        Text(player.name).font(.body2Bold)
                    }
                    .listRow()
                    .accessibilityElement(children: .combine)
                }
            }
            if !teamless.isEmpty {
                ListCard(title: "No Team Yet", items: teamless) { player in
                    HStack(spacing: 12) {
                        Avatar(player: player)
                        Text(player.name).font(.body2Bold)
                    }
                    .listRow()
                    .accessibilityElement(children: .combine)
                }
            }
        } else {
            let players = event.playerIDs.map(store.player).sorted { $0.name < $1.name }
            ListCard(title: "\(players.count) Players", note: "Sample handicaps, not from GHIN. Tap a player to see more.", items: players) { player in
                NavigationLink(value: player) {
                    HStack(spacing: 12) {
                        Avatar(player: player)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(player.name).font(.body2Bold)
                            if let index = store.indexes[player.id] {
                                let strokes = store.handicapStrokes(of: player.id, in: event)
                                Text("\(index.formatted(.number.precision(.fractionLength(1)))) handicap, \(strokes) \(strokes == 1 ? "stroke" : "strokes") here").font(.caption).foregroundStyle(.softText)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(RowButtonStyle(isMine: player.id == store.currentUserID))
            }
        }
    }
}

// MARK: Sheets

/// How a team's total was made, hole by hole.
struct TeamRoundSheet: View {
    let event: Event
    let team: Team
    @Environment(LeagueStore.self) private var store

    var body: some View {
        SheetPage(title: event.name) {
            Text(team.name).font(.heading3).accessibilityAddTraits(.isHeader)
            if let row = store.teamLeaderboard(event).first(where: { $0.team.id == team.id }) {
                ListCard(title: "Score", items: [
                    Fact(name: "Place", value: "\(row.placeLabel) of \(store.teamLeaderboard(event).count)"),
                    Fact(name: "Team best ball", value: "\(row.total) strokes"),
                    Fact(name: "Compared to par \(event.course.par)", value: Scoring.toPar(row.total, par: event.course.par)),
                ]) { FactRow(fact: $0) }
            } else {
                Text("The team's total counts once every hole is scored and submitted.")
            }
            RoundScorecard(event: event, playerIDs: team.playerIDs)
            ListCard(title: "Scores That Counted", note: "When golfers tie for the lowest score on a hole, it counts for each of them here.", items: counted) { FactRow(fact: $0) }
        }
    }

    private var counted: [Fact] {
        let best = store.bestBall(of: team, in: event)
        return team.playerIDs.map { id in
            let strokes = store.card(event: event, playerID: id).strokes
            let holes = strokes.indices.count { strokes[$0] != nil && strokes[$0] == best[$0] }
            return Fact(name: store.player(id).name, value: holes == 1 ? "1 hole" : "\(holes) holes")
        }
    }
}
