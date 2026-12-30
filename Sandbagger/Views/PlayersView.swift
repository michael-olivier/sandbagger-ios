import SwiftUI

struct PlayerDetailView: View {
    let player: Player
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Page {
            if let record = store.handicaps[player.id] {
                Text(store.place(of: player.id)).font(.body1)
                VStack(alignment: .leading, spacing: 12) {
                    fact("Handicap", record.index.formatted(.number.precision(.fractionLength(1))))
                    Divider()
                    fact("Lowest this year", record.lowIndex.formatted(.number.precision(.fractionLength(1))))
                    Divider()
                    fact("Rounds this year", "\(record.roundsThisYear)")
                }
                .card()
                Text("Recent rounds").font(.heading3)
                ForEach(record.recentRounds) { round in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(round.courseName).font(.body1Bold)
                            Text(round.date.formatted(.dateTime.month().day())).font(.body2)
                        }
                        Spacer()
                        Text("\(round.score)  (\(Scoring.toPar(round.score, par: round.par)))").font(.body1Bold)
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }
                SampleDataNote()
            } else {
                Text("No handicap yet").font(.heading3)
                Text("Your handicap and recent rounds will show here.").font(.body1)
            }
        }
        .navigationTitle(player.name)
        .navigationBarTitleDisplayMode(.large)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack { Text(label); Spacer(); Text(value).bold() }
            .font(.body1)
            .accessibilityElement(children: .combine)
    }
}

/// Keeps made-up handicaps from being mistaken for real ones.
struct SampleDataNote: View {
    var body: some View {
        Label("Sample handicaps, not from GHIN", systemImage: "info.circle.fill")
            .font(.body2Bold)
            .foregroundStyle(.softText)
    }
}
