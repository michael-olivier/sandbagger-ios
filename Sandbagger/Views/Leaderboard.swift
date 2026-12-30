import SwiftUI

/// Casual rounds only, ranked by total strokes because guests have no handicap. Tournaments use `TournamentLeaders`.
struct LeaderboardList: View {
    let rows: [Scoring.LeaderboardRow]
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Text("Total strokes, with no handicap. Lowest wins.").font(.body2)
        if rows.isEmpty {
            Text("No scores have been submitted yet.").font(.body1).card()
        }
        ForEach(rows) { row in
            let par = event.par(for: store.player(row.playerID))
            HStack(spacing: 12) {
                Text(row.placeLabel).font(.heading3).frame(minWidth: 44, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(row.playerID).name).font(.body1Bold)
                    Text(row.gross == par ? "Even par" : "\(Scoring.toPar(row.gross, par: par)) to par")
                        .font(.body2).foregroundStyle(.softText)
                }
                Spacer()
                Text("\(row.gross)").font(.heading2).monospacedDigit()
            }
            .padding(14)
            .cardSurface(row.playerID == store.currentUserID ? .brandHighlight : .white)
            .accessibilityElement(children: .combine)
        }
    }
}
