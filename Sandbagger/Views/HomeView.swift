import SwiftUI

struct HomeView: View {
    @Environment(LeagueStore.self) private var store
    @State private var session: ScoringSession?

    var body: some View {
        NavigationStack {
            Page {
                header
                if let error = store.saveError {
                    Label(error, systemImage: "exclamationmark.triangle.fill").font(.headline).card()
                }
                leagueCard
                tournamentCard
                standingCard
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(item: $session) { ScoreEntryView(session: $0) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image("Logo").resizable().scaledToFit().frame(height: 40)
                .accessibilityLabel("Sandbagger")
            Text("Hi, \(store.player(store.currentUserID).firstName)").font(.title.bold())
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brandDark, in: .rect(cornerRadius: 16))
    }

    @ViewBuilder private var leagueCard: some View {
        let week = store.currentWeek
        if let matchup = week.matchup(for: store.currentUserID) {
            VStack(alignment: .leading, spacing: 12) {
                Text("League: \(week.name)").font(.headline).foregroundStyle(Color.softText)
                Text("\(matchup.home.name) vs \(matchup.away.name)").font(.title2.bold())
                EventFacts(event: week)
                let open = matchup.playerIDs.filter { !store.card(event: week, playerID: $0).isSubmitted }
                if open.isEmpty {
                    Label("All scores are in", systemImage: "checkmark.circle.fill").font(.headline)
                } else {
                    Button("Enter scores for my group") {
                        session = ScoringSession(event: week, playerIDs: open)
                    }
                    .buttonStyle(BigButtonStyle())
                    if open.contains(store.currentUserID), open.count > 1 {
                        Button("Enter only my score") {
                            session = ScoringSession(event: week, playerIDs: [store.currentUserID])
                        }
                        .buttonStyle(BigButtonStyle(isPrimary: false))
                    }
                }
            }
            .card()
        }
    }

    private var tournamentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tournament").font(.headline).foregroundStyle(Color.softText)
            Text(store.tournament.name).font(.title2.bold())
            EventFacts(event: store.tournament)
            if store.card(event: store.tournament, playerID: store.currentUserID).isSubmitted {
                Label("Your score is in", systemImage: "checkmark.circle.fill").font(.headline)
            } else {
                Button("Enter my score") {
                    session = ScoringSession(event: store.tournament, playerIDs: [store.currentUserID])
                }
                .buttonStyle(BigButtonStyle())
            }
        }
        .card()
    }

    @ViewBuilder private var standingCard: some View {
        if let mine = store.standings.first(where: { $0.team.playerIDs.contains(store.currentUserID) }) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your team's season").font(.headline).foregroundStyle(Color.softText)
                Text("\(mine.team.name): place \(mine.place) of \(store.teams.count)").font(.title2.bold())
                Text("\(mine.points) \(mine.points == 1 ? "point" : "points"). \(mine.record).").font(.body)
            }
            .card()
        }
    }
}

struct EventFacts: View {
    let event: Event

    var body: some View {
        Text("\(event.date.formatted(.dateTime.weekday(.wide).month().day()))\n\(event.course.name), \(event.holeCount) holes")
            .font(.body)
    }
}
