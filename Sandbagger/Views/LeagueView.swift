import SwiftUI

/// Everything about the league in one place: this golfer's team, every result and the standings.
struct LeagueView: View {
    /// What is open on top of the league page, such as the match being scored.
    @Binding var pages: [LeaguePage]
    let onScore: (Event) -> Void
    let onFinishScoring: () -> Void

    private enum Section { case team, results, standings }

    @Environment(LeagueStore.self) private var store
    @State private var section = Section.team
    /// `nil` means the current week.
    @State private var week: Int?
    @State private var sheet: LeagueSheet?

    private var weekIndex: Int { week ?? store.weeks.count - 1 }

    var body: some View {
        NavigationStack(path: $pages) {
            Page {
                if store.isInLeague {
                    leaguePage
                } else {
                    Text("You're not in a league yet").font(.heading3)
                    JoinLeagueCards()
                }
            }
            .navigationTitle("League")
            .navigationBarTitleDisplayMode(store.isInLeague ? .inline : .large)
            .toolbar {
                if store.isInLeague {
                    // The league's own name is the title, on the page, where a long one has room.
                    ToolbarItem(placement: .principal) { Text("").accessibilityHidden(true) }
                }
                if store.isDirector {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink(value: LeaguePage.manage) {
                            Image("ScoreIcons/director").resizable().frame(width: 24, height: 24).foregroundStyle(.white)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        .tint(.brandGreen)
                        .accessibilityLabel("Manage League")
                    }
                }
            }
            .navigationDestination(for: LeaguePage.self) { page in
                switch page {
                case .scoring(let event): LeagueScoringView(event: event, store: store, onExit: onFinishScoring)
                case .manage: ManageLeagueView()
                case .golfers: GolferListView()
                case .requests: JoinRequestsView()
                case .scores: MissingScoresView()
                case .substitutes: SubstitutesView()
                case .pickScore: PickScoreView()
                case .correctScore(let event, let golfer): CorrectScoreView(event: event, golfer: golfer)
                case .pickSubstitute(let golfer): PickSubstituteView(golfer: golfer)
                case .player(let player): PlayerDetailView(player: player)
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .match(let event, let matchup): LeagueScorecard(event: event, playerID: matchup.playerIDs[0], showsResult: true)
            case .golfer(let event, let id): GolferWeekSheet(event: event, golfer: store.player(id))
            case .team(let team): TeamSeasonSheet(team: team)
            case .makeup(let match): MakeupSheet(match: match) { self.sheet = .contact(.makeup) }
            case .rules: LeagueRulesSheet()
            case .contact(let topic): ContactLeagueSheet(league: store.league, topic: topic, week: store.season[weekIndex])
            }
        }
    }

    @ViewBuilder private var leaguePage: some View {
        let event = store.season[weekIndex], team = store.myTeam
        // A director who doesn't play has no team to show.
        let shown = team == nil && section == .team ? .results : section
        Text(store.league.name).font(.pageTitle).foregroundStyle(Color.neutral900).accessibilityAddTraits(.isHeader)
        TabStrip(
            options: (team == nil ? [] : [(.team, "Your Team")]) + [(.results, "Results"), (.standings, "Standings")],
            selection: Binding { shown } set: { section = $0 })
        if shown != .standings {
            WeekPicker(weeks: store.season, index: Binding { weekIndex } set: { week = $0 })
        }
        switch shown {
        case .team: if let team { YourTeamBoard(team: team, event: event, sheet: $sheet) { onScore(event) } }
        case .results: ResultsBoard(event: event, sheet: $sheet)
        case .standings: StandingsBoard(sheet: $sheet)
        }
        HStack(spacing: 12) {
            Button("League Rules") { sheet = .rules }
            // Nobody needs to write to themselves.
            if store.me.name != store.league.director { Button("Contact League") { sheet = .contact(nil) } }
        }
        .buttonStyle(SmallButtonStyle(isPrimary: false))
        .padding(.top, 8)
    }
}

/// The week on screen, with a button on each side to move through the season. Tournaments use it too.
struct WeekPicker: View {
    let weeks: [Event]
    @Binding var index: Int
    var noun = "week"
    /// One more line under the date.
    var detail: String?

    var body: some View {
        HStack {
            if weeks.count > 1 { button("chevron.left", by: -1, label: "Previous \(noun)") }
            VStack {
                Text(weeks[index].name).font(.heading3).accessibilityAddTraits(.isHeader)
                Text(weeks[index].date.formatted(.dateTime.month().day())).font(.caption)
                if let detail { Text(detail).font(.caption) }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            if weeks.count > 1 { button("chevron.right", by: 1, label: "Next \(noun)") }
        }
    }

    private func button(_ symbol: String, by amount: Int, label: String) -> some View {
        Button { index += amount } label: {
            Image(systemName: symbol).font(.heading3).frame(width: 60, height: 60)
        }
        .disabled(!weeks.indices.contains(index + amount))
        .opacity(weeks.indices.contains(index + amount) ? 1 : 0.2)
        .accessibilityLabel(label)
    }
}
