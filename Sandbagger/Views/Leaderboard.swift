import SwiftUI

/// Shows who won each point and why.
struct MatchCard: View {
    let event: Event
    let matchup: Matchup
    @Environment(LeagueStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let result = store.result(of: matchup, in: event) {
                teamLine(matchup.home.name, result.homePoints, won: result.homePoints > result.awayPoints)
                teamLine(matchup.away.name, result.awayPoints, won: result.awayPoints > result.homePoints)
                DisclosureGroup("How the points were won") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(result.lines) { Text(explain($0)).font(.body) }
                        if event.format == .matchPlay {
                            ForEach(store.strokeNotes(for: matchup, in: event), id: \.self) {
                                Text($0).font(.body).foregroundStyle(.softText)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
                }
                .font(.headline)
            } else {
                Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.title3.bold())
                let missing = matchup.playerIDs.filter { !store.card(event: event, playerID: $0).isSubmitted }.map { store.player($0).firstName }
                Text("Waiting for scores from \(missing.formatted(.list(type: .and)))").font(.body)
            }
            let changes = store.corrections(in: event, for: matchup.playerIDs)
            if !changes.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 16) { ForEach(changes) { CorrectionDetails(correction: $0) } }
                        .padding(.top, 8)
                } label: {
                    Label("Score adjusted: see what changed", systemImage: "pencil.circle.fill").multilineTextAlignment(.leading)
                }
                .font(.headline)
            }
        }
        .card()
    }

    private func teamLine(_ name: String, _ points: Double, won: Bool) -> some View {
        HStack {
            Text(name).fontWeight(won ? .bold : .regular)
            if won { Image(systemName: "checkmark.circle.fill").accessibilityLabel("Winner") }
            Spacer()
            Text(Scoring.pointsLabel(points)).bold().monospacedDigit()
        }
        .font(.title3)
        .accessibilityElement(children: .combine)
    }

    private func explain(_ line: Scoring.PointLine) -> String {
        let isTeam = line.homePlayerID == nil
        let home = line.homePlayerID.map { store.player($0).firstName } ?? matchup.home.name
        let away = line.awayPlayerID.map { store.player($0).firstName } ?? matchup.away.name
        let homeWon = line.homePoints > 0, isTied = line.homePoints == line.awayPoints
        let (winner, loser) = homeWon ? (home, away) : (away, home)
        let (best, other) = homeWon ? (line.homeScore, line.awayScore) : (line.awayScore, line.homeScore)
        switch line.format {
        case .matchPlay:
            let inAll = isTeam ? " in all" : ""
            func holes(_ count: Int) -> String { count == 1 ? "1 hole" : "\(count) holes" }
            if isTied { return "\(home) and \(away) each won \(holes(best))\(inAll). Half a point each." }
            return "\(winner) won \(holes(best))\(inAll) and \(loser) won \(other). 1 point."
        case .netTotals:
            let total = isTeam ? " team total" : ""
            if isTied { return "\(home)\(total) and \(away)\(total) tied at \(best). Half a point each." }
            return "\(winner)\(total) (\(best)) beat \(loser)\(total) (\(other)). 1 point."
        }
    }
}

struct LeaderboardList: View {
    let rows: [Scoring.LeaderboardRow]
    let ranking: Scoring.Ranking
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Text(ranking == .net
            ? "Net means total strokes minus handicap strokes. Lowest wins."
            : "Gross means total strokes, with no handicap. Lowest wins.")
            .font(.body)
        if rows.isEmpty {
            Text("No scores have been submitted yet.").font(.title3).card()
        }
        ForEach(rows) { row in
            let score = ranking == .net ? row.net : row.gross
            let par = event.par(for: store.player(row.playerID))
            HStack(spacing: 12) {
                Text(row.placeLabel).font(.title2.bold()).frame(minWidth: 44, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(row.playerID).name).font(.title3.bold())
                    Text(ranking == .net ? "\(row.gross) strokes, \(row.handicap) handicap" : score == par ? "Even par" : "\(Scoring.toPar(score, par: par)) to par")
                        .font(.body).foregroundStyle(.softText)
                    if let adjustment = store.adjustment(of: row.playerID, in: event) {
                        Text(adjustment).font(.body.weight(.semibold))
                    }
                }
                Spacer()
                Text("\(score)").font(.title.bold()).monospacedDigit()
            }
            .padding(14)
            .cardSurface(row.playerID == store.currentUserID ? .brandHighlight : .white)
            .accessibilityElement(children: .combine)
        }
    }
}
