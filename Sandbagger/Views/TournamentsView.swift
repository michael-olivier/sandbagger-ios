import SwiftUI

struct TournamentsView: View {
    private enum Section { case leaders, players, rules }

    @Environment(LeagueStore.self) private var store
    @State private var section = Section.leaders
    @State private var ranking = Scoring.Ranking.net

    var body: some View {
        NavigationStack {
            Page {
                if let event = store.myTournament {
                    Text(event.name).font(.heading2)
                    EventFacts(event: event)
                    ChoicePicker(
                        options: [(.leaders, "Leaders"), (.players, "Players"), (.rules, "Rules")],
                        selection: $section, columns: 3)
                    switch section {
                    case .leaders:
                        Text("Rank by").font(.body2Bold)
                        ChoicePicker(options: Scoring.Ranking.allCases.map { ($0, $0.rawValue) }, selection: $ranking)
                        LeaderboardList(rows: store.leaderboard(event, by: ranking), ranking: ranking, event: event)
                    case .players:
                        PlayerList(players: event.playerIDs.map(store.player))
                    case .rules:
                        RulesList(event: event)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("You're not in any tournaments yet").font(.heading3)
                        Text("Ask the tournament director to add you. It will show up here and on Home.").font(.body1)
                    }
                    .card()
                }
            }
            .navigationTitle("Tournaments")
            .navigationDestination(for: Player.self) { PlayerDetailView(player: $0) }
        }
    }
}
