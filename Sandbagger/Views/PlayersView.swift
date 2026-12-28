import SwiftUI

/// Handicaps and how often each golfer plays, open to everyone.
struct PlayerList: View {
    let players: [Player]
    @State private var search = ""

    var body: some View {
        SampleDataNote()
        TextField("Find a player", text: $search, prompt: Text("Find a player").foregroundStyle(.softText))
            .font(.title3)
            .autocorrectionDisabled()
            .card()
        PlayerRows(players: players.filter { search.isEmpty || $0.name.localizedStandardContains(search) })
    }
}

/// Golfers in alphabetical order. Tapping one opens their handicap page.
struct PlayerRows: View {
    let players: [Player]
    @Environment(LeagueStore.self) private var store

    var body: some View {
        ForEach(players.sorted { $0.name < $1.name }) { player in
            NavigationLink(value: player) { row(player) }.buttonStyle(.plain)
        }
        if players.isEmpty { Text("No player with that name.").font(.title3) }
    }

    @ViewBuilder private func row(_ player: Player) -> some View {
        if let record = store.handicaps[player.id] {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name).font(.title3.bold())
                    Text("\(record.roundsThisYear) rounds this year").font(.body).foregroundStyle(.softText)
                }
                Spacer()
                VStack {
                    Text(record.index, format: .number.precision(.fractionLength(1))).font(.title2.bold())
                    Text("handicap").font(.callout)
                }
            }
            .card()
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
    }
}

struct PlayerDetailView: View {
    let player: Player
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Page {
            if let record = store.handicaps[player.id] {
                Text(store.team(for: player.id)?.name ?? "Not in a league").font(.title3)
                VStack(alignment: .leading, spacing: 12) {
                    fact("Handicap", record.index.formatted(.number.precision(.fractionLength(1))))
                    Divider()
                    fact("Lowest this year", record.lowIndex.formatted(.number.precision(.fractionLength(1))))
                    Divider()
                    fact("Rounds this year", "\(record.roundsThisYear)")
                }
                .card()
                Text("Recent rounds").font(.title2.bold())
                ForEach(record.recentRounds) { round in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(round.courseName).font(.title3.bold())
                            Text(round.date.formatted(.dateTime.month().day())).font(.body)
                        }
                        Spacer()
                        Text("\(round.score)  (\(Scoring.toPar(round.score, par: round.par)))").font(.title3.bold())
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }
                SampleDataNote()
            } else {
                Text("No handicap yet").font(.title2.bold())
                Text("Your handicap and recent rounds will show here.").font(.title3)
            }
        }
        .navigationTitle(player.name)
        .navigationBarTitleDisplayMode(.large)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack { Text(label); Spacer(); Text(value).bold() }
            .font(.title3)
            .accessibilityElement(children: .combine)
    }
}

/// Keeps made-up handicaps from being mistaken for real ones.
struct SampleDataNote: View {
    var body: some View {
        Label("Sample handicaps, not from GHIN", systemImage: "info.circle.fill")
            .font(.callout.weight(.semibold))
            .foregroundStyle(.softText)
    }
}
