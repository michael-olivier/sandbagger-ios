import SwiftUI

/// The tournaments this golfer plays in or directs, laid out like the League page: their own round, the leaderboard and who is playing.
struct TournamentsView: View {
    /// Which tournament is on screen. `nil` means the nearest one.
    @Binding var eventID: String?
    /// The pages open on top of it.
    @Binding var pages: NavigationPath

    private enum Section { case mine, manage, leaders, players }

    @Environment(LeagueStore.self) private var store
    @State private var section = Section.mine
    @State private var sheet: TournamentSheet?
    @State private var start: ScoringStart?

    var body: some View {
        let events = store.shownTournaments
        let index = events.firstIndex { $0.id == eventID } ?? 0
        NavigationStack(path: $pages) {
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
            .navigationDestination(for: TournamentPage.self) { TournamentPageView(page: $0) }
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
        let plays = event.playerIDs.contains(store.currentUserID), directs = store.directs(event)
        let options: [(value: Section, title: String)] = (plays ? [(.mine, event.isTeamTournament ? "Your Team" : "Your Round")] : [])
            + (directs ? [(.manage, "Manage")] : []) + [(.leaders, "Leaderboard"), (.players, "Players")]
        let shown = options.contains { $0.value == section } ? section : options[0].value
        TabStrip(options: options, selection: Binding { shown } set: { section = $0 })
        WeekPicker(weeks: events, index: index, noun: "tournament", detail: event.tournamentFormat.summary)
        switch shown {
        case .mine: YourTournamentBoard(event: event, sheet: $sheet) { start = .event(event) }
        case .manage: ManageTournamentBoard(event: event)
        case .leaders: TournamentLeaders(event: event, sheet: $sheet)
        case .players: TournamentPlayers(event: event)
        }
        HStack(spacing: 12) {
            Button("Tournament Rules") { sheet = .rules(event) }
            // Nobody needs to write to themselves.
            if event.director != nil, !directs { Button("Contact Director") { sheet = .contact(event) } }
        }
        .buttonStyle(SmallButtonStyle(isPrimary: false))
        .padding(.top, 8)
    }
}
