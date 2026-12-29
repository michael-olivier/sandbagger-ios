import SwiftUI

/// Everything about the league in one place: results, standings and rules.
struct LeagueView: View {
    /// What is open on top of the league page, such as the match being scored.
    @Binding var pages: [LeaguePage]
    let onScore: (Event) -> Void
    let onFinishScoring: () -> Void

    private enum Section { case results, standings, rules }

    @Environment(LeagueStore.self) private var store
    @State private var section = Section.results
    /// `nil` means the latest week.
    @State private var week: Int?

    private var weekIndex: Int { week ?? store.weeks.count - 1 }

    var body: some View {
        NavigationStack(path: $pages) {
            Page {
                if store.isInLeague {
                    Text(store.league.name).font(.title3)
                    if let match = store.myWeek, store.status(of: match) != .done { thisWeek(match) }
                    if store.playsInLeague, let substitute = store.substitute(for: store.currentUserID) {
                        Label("\(substitute.name) is playing for you this week", systemImage: "info.circle.fill").font(.headline).card()
                    }
                    if store.isDirector {
                        NavigationLink("Manage League", value: LeaguePage.manage).buttonStyle(BigButtonStyle(isPrimary: false))
                    }
                    ChoicePicker(
                        options: [(.results, "Results"), (.standings, "Standings"), (.rules, "Rules")],
                        selection: $section, columns: 3)
                    switch section {
                    case .results: weekBoard
                    case .standings: seasonBoard
                    case .rules: RulesList(event: store.currentWeek)
                    }
                } else {
                    Text("You're not in a league yet").font(.title2.bold())
                    JoinLeagueCards()
                }
            }
            .navigationTitle("League")
            .navigationDestination(for: LeaguePage.self) { page in
                switch page {
                case .scoring(let event): LeagueScoringView(event: event, store: store, onExit: onFinishScoring)
                case .manage: ManageLeagueView()
                case .golfers: GolferListView()
                case .requests: JoinRequestsView()
                case .scores: MissingScoresView()
                case .substitutes: SubstitutesView()
                case .pickSubstitute(let golfer): PickSubstituteView(golfer: golfer)
                case .player(let player): PlayerDetailView(player: player)
                }
            }
        }
    }

    /// This golfer's own match, until every score is in.
    private func thisWeek(_ match: Event) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your match this week").font(.headline).foregroundStyle(.softText)
                Text(store.title(of: match)).font(.title2.bold())
                Text("\(match.date.formatted(.dateTime.hour().minute())) \u{2022} \(match.date.formatted(.dateTime.weekday(.wide).month().day()))").font(.body)
            }
            .accessibilityElement(children: .combine)
            EventAction(event: match) { onScore(match) }
        }
        .card()
    }

    // MARK: Week

    @ViewBuilder private var weekBoard: some View {
        let event = store.weeks[weekIndex]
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
        ForEach(event.matchups) { MatchCard(event: event, matchup: $0) }
        Text("Best scores").font(.title2.bold())
        LeaderboardList(rows: rows, ranking: .net, event: event)
    }

    private func weekButton(_ symbol: String, by amount: Int, label: String) -> some View {
        Button { week = weekIndex + amount } label: {
            Image(systemName: symbol).font(.title2.bold()).frame(width: 60, height: 60)
        }
        .disabled(!store.weeks.indices.contains(weekIndex + amount))
        .opacity(store.weeks.indices.contains(weekIndex + amount) ? 1 : 0.2)
        .accessibilityLabel(label)
    }

    // MARK: Season

    @ViewBuilder private var seasonBoard: some View {
        Text("Teams are ranked by points. A match is worth up to 3 points: \(store.currentWeek.format.pointsSummary) A tie is worth half a point each.")
            .font(.body)
        ForEach(store.standings) { row in
            HStack(spacing: 14) {
                Text("\(row.place)").font(.title.bold()).frame(minWidth: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.team.name).font(.title3.bold())
                    Text(row.record).font(.body).foregroundStyle(.softText)
                }
                Spacer()
                VStack {
                    Text(Scoring.pointsLabel(row.points)).font(.title.bold()).monospacedDigit()
                    Text(row.points > 0 && row.points <= 1 ? "point" : "points").font(.callout)
                }
            }
            .card()
            .accessibilityElement(children: .combine)
        }
    }
}
