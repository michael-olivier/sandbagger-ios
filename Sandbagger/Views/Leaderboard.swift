import SwiftUI

struct LeaderboardList: View {
    let rows: [Scoring.LeaderboardRow]
    let ranking: Scoring.Ranking
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Text(ranking == .net
            ? "Net means total strokes minus handicap strokes. Lowest wins."
            : "Gross means total strokes, with no handicap. Lowest wins.")
            .font(.body2)
        if rows.isEmpty {
            Text("No scores have been submitted yet.").font(.body1).card()
        }
        ForEach(rows) { row in
            let score = ranking == .net ? row.net : row.gross
            let par = event.par(for: store.player(row.playerID))
            HStack(spacing: 12) {
                Text(row.placeLabel).font(.heading3).frame(minWidth: 44, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(row.playerID).name).font(.body1Bold)
                    Text(ranking == .net ? "\(row.gross) strokes, \(row.handicap) handicap" : score == par ? "Even par" : "\(Scoring.toPar(score, par: par)) to par")
                        .font(.body2).foregroundStyle(.softText)
                    if let adjustment = store.adjustment(of: row.playerID, in: event) {
                        Text(adjustment).font(.body2Bold)
                    }
                }
                Spacer()
                Text("\(score)").font(.heading2).monospacedDigit()
            }
            .padding(14)
            .cardSurface(row.playerID == store.currentUserID ? .brandHighlight : .white)
            .accessibilityElement(children: .combine)
        }
    }
}
