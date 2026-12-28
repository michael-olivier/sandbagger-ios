import SwiftUI

/// Casual rounds: play alone or with friends. League and tournament play have their own tabs.
struct PlayView: View {
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var start: ScoringStart?

    var body: some View {
        NavigationStack {
            Page {
                if let round = store.unfinishedCasualRound {
                    NextEventCard(event: round) { start = .event(round) }
                    Text("Finish or delete this round to start a new one.").font(.body)
                } else {
                    choice("On Your Own", symbol: "figure.golf", detail: "Just keep my score") {
                        start = .casualRound(withFriends: false)
                    }
                    choice("With Friends", symbol: "person.3.fill", detail: "Keep everyone's score and play a game") {
                        start = .casualRound(withFriends: true)
                    }
                }
                if !store.finishedCasualRounds.isEmpty {
                    Text("Past casual rounds").font(.title2.bold()).padding(.top, 8)
                    ForEach(store.finishedCasualRounds) { round in
                        NavigationLink(value: round) { pastRound(round) }.buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("Play")
            .navigationDestination(for: Event.self) { round in
                Page {
                    EventFacts(event: round)
                    if let game = round.game { GameNote(game: game) }
                    LeaderboardList(rows: store.leaderboard(round, by: .gross), ranking: .gross, event: round)
                }
                .navigationTitle(round.name)
            }
        }
        .scoringCover($start)
    }

    private func choice(_ title: String, symbol: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                if !typeSize.isAccessibilitySize { // the words need the room more
                    Image(systemName: symbol)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(Color.brandGreen, in: .rect(cornerRadius: 16))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.title2.bold())
                    Text(detail).font(.body).foregroundStyle(.softText)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.title3.bold())
            }
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(detail)")
    }

    private func pastRound(_ round: Event) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(round.course.name).font(.title3.bold())
                if let game = round.game { Text(game.title).font(.body.weight(.semibold)) }
                Text("\(round.date.formatted(.dateTime.month().day())), \(round.holeCount) holes").font(.body)
            }
            Spacer()
            if let gross = store.card(event: round, playerID: store.currentUserID).gross {
                Text("\(gross)  (\(Scoring.toPar(gross, par: round.par(for: store.me))))").font(.title3.bold())
            }
            Image(systemName: "chevron.right").font(.headline).accessibilityHidden(true)
        }
        .card()
        .contentShape(.rect)
    }
}
