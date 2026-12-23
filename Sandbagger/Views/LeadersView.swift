import SwiftUI

struct LeadersView: View {
    private enum Board: String, CaseIterable, Identifiable {
        case week = "Week", season = "Season", tournament = "Tournament"
        var id: Self { self }
    }

    @Environment(LeagueStore.self) private var store
    @State private var board = Board.week
    @State private var week = 3
    @State private var ranking = Scoring.Ranking.net

    var body: some View {
        NavigationStack {
            Page {
                Picker("Leaderboard", selection: $board) {
                    ForEach(Board.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .controlSize(.large)

                switch board {
                case .week: weekBoard
                case .season: seasonBoard
                case .tournament: tournamentBoard
                }
            }
            .navigationTitle("Leaders")
        }
    }

    // MARK: Week

    @ViewBuilder private var weekBoard: some View {
        let event = store.weeks[week]
        let rows = store.leaderboard(event)
        HStack {
            weekButton("chevron.left", by: -1, label: "Previous week")
            VStack {
                Text(event.name).font(.title.bold())
                Text(event.date.formatted(.dateTime.month().day())).font(.body)
            }
            .frame(maxWidth: .infinity)
            weekButton("chevron.right", by: 1, label: "Next week")
        }
        Text("Team matches").font(.title2.bold())
        ForEach(event.matchups) { MatchCard(matchup: $0, rows: rows) }
        Text("Best scores").font(.title2.bold())
        LeaderboardList(rows: rows, ranking: .net, par: event.par)
    }

    private func weekButton(_ symbol: String, by amount: Int, label: String) -> some View {
        Button { week += amount } label: {
            Image(systemName: symbol).font(.title2.bold()).frame(width: 60, height: 60)
        }
        .disabled(!store.weeks.indices.contains(week + amount))
        .opacity(store.weeks.indices.contains(week + amount) ? 1 : 0.2)
        .accessibilityLabel(label)
    }

    // MARK: Season

    @ViewBuilder private var seasonBoard: some View {
        Text("Teams are ranked by points. A match is worth up to 3 points: 1 for each head-to-head win and 1 for the lower team total.")
            .font(.body)
        ForEach(store.standings) { row in
            HStack(spacing: 14) {
                Text("\(row.place)").font(.title.bold()).frame(minWidth: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.team.name).font(.title3.bold())
                    Text(row.record).font(.body).foregroundStyle(Color.softText)
                }
                Spacer()
                VStack {
                    Text("\(row.points)").font(.title.bold()).monospacedDigit()
                    Text(row.points == 1 ? "point" : "points").font(.callout)
                }
            }
            .card()
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Tournament

    @ViewBuilder private var tournamentBoard: some View {
        Text(store.tournament.name).font(.title.bold())
        Picker("Ranking", selection: $ranking) {
            ForEach(Scoring.Ranking.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        LeaderboardList(
            rows: store.leaderboard(store.tournament, by: ranking),
            ranking: ranking, par: store.tournament.par)
    }
}

/// Shows who won each point and why.
struct MatchCard: View {
    let matchup: Matchup
    let rows: [Scoring.LeaderboardRow]
    @Environment(LeagueStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let result = Scoring.result(for: matchup, leaderboard: rows) {
                teamLine(matchup.home.name, result.homePoints, won: result.homePoints > result.awayPoints)
                teamLine(matchup.away.name, result.awayPoints, won: result.awayPoints > result.homePoints)
                DisclosureGroup("How the points were won") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(result.lines) { Text(explain($0)).font(.body) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
                }
                .font(.headline)
            } else {
                Text("\(matchup.home.name) vs \(matchup.away.name)").font(.title3.bold())
                let submitted = Set(rows.map(\.playerID))
                let missing = matchup.playerIDs.filter { !submitted.contains($0) }.map { store.player($0).firstName }
                Text("Waiting for scores from \(missing.formatted(.list(type: .and)))").font(.body)
            }
        }
        .card()
    }

    private func teamLine(_ name: String, _ points: Int, won: Bool) -> some View {
        HStack {
            Text(name).fontWeight(won ? .bold : .regular)
            if won { Image(systemName: "checkmark.circle.fill").accessibilityLabel("Winner") }
            Spacer()
            Text("\(points)").bold().monospacedDigit()
        }
        .font(.title3)
        .accessibilityElement(children: .combine)
    }

    private func explain(_ line: Scoring.PointLine) -> String {
        let home = line.homePlayerID.map { store.player($0).firstName } ?? "\(matchup.home.name) team total"
        let away = line.awayPlayerID.map { store.player($0).firstName } ?? "\(matchup.away.name) team total"
        if line.homeNet == line.awayNet { return "\(home) and \(away) tied at \(line.homeNet). No point." }
        return line.homeNet < line.awayNet
            ? "\(home) (\(line.homeNet)) beat \(away) (\(line.awayNet)). 1 point."
            : "\(away) (\(line.awayNet)) beat \(home) (\(line.homeNet)). 1 point."
    }
}

struct LeaderboardList: View {
    let rows: [Scoring.LeaderboardRow]
    let ranking: Scoring.Ranking
    let par: Int
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Text(ranking == .net
            ? "Net means total strokes minus handicap strokes. Lowest wins."
            : "Gross means total strokes, with no handicap. Lowest wins.")
            .font(.body)
        if rows.isEmpty {
            Text("No scores have been submitted yet.").font(.title3).card()
        }
        ForEach(rows) { row in
            let score = ranking == .net ? row.net : row.gross
            HStack(spacing: 12) {
                Text(row.placeLabel).font(.title2.bold()).frame(minWidth: 44, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(row.playerID).name).font(.title3.bold())
                    Text(ranking == .net ? "\(row.gross) strokes, \(row.handicap) handicap" : "\(Scoring.toPar(score, par: par)) to par")
                        .font(.body).foregroundStyle(Color.softText)
                }
                Spacer()
                Text("\(score)").font(.title.bold()).monospacedDigit()
            }
            .padding(14)
            .background(row.playerID == store.currentUserID ? Color.brandHighlight : .white, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.brandDark.opacity(0.18)) }
            .accessibilityElement(children: .combine)
        }
    }
}
