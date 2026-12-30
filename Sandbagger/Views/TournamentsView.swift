import SwiftUI

/// The tournaments this golfer is in, laid out like the League page: their own round, the leaderboard and who is playing.
struct TournamentsView: View {
    /// Which tournament is on screen. `nil` means the nearest one.
    @Binding var eventID: String?

    private enum Section { case mine, leaders, players }

    @Environment(LeagueStore.self) private var store
    @State private var section = Section.mine
    @State private var sheet: TournamentSheet?
    @State private var start: ScoringStart?

    var body: some View {
        let events = store.myTournaments
        let index = events.firstIndex { $0.id == eventID } ?? 0
        NavigationStack {
            Page {
                if events.indices.contains(index) {
                    page(events, Binding { index } set: { eventID = events[$0].id })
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
        .scoringCover($start)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .golfer(let event, let id): GolferWeekSheet(event: event, golfer: store.player(id))
            case .team(let event, let team): TeamRoundSheet(event: event, team: team)
            case .rules(let event): RulesSheet(event: event, title: "Tournament Rules")
            case .contact(let event): ContactLeagueSheet(tournament: event)
            }
        }
    }

    @ViewBuilder private func page(_ events: [Event], _ index: Binding<Int>) -> some View {
        let event = events[index.wrappedValue]
        TabStrip(
            options: [(.mine, event.isTeamTournament ? "Your Team" : "Your Round"), (.leaders, "Leaderboard"), (.players, "Players")],
            selection: $section)
        WeekPicker(weeks: events, index: index, noun: "tournament", detail: event.tournamentFormat.summary)
        switch section {
        case .mine: YourTournamentBoard(event: event, sheet: $sheet) { start = .event(event) }
        case .leaders: TournamentLeaders(event: event, sheet: $sheet)
        case .players: TournamentPlayers(event: event)
        }
        HStack(spacing: 12) {
            Button("Tournament Rules") { sheet = .rules(event) }
            // Nobody needs to write to themselves.
            if let director = event.director, director != store.me.name { Button("Contact Director") { sheet = .contact(event) } }
        }
        .buttonStyle(SmallButtonStyle(isPrimary: false))
        .padding(.top, 8)
    }
}
