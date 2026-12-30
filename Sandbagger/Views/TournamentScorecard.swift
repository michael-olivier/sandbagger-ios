import SwiftUI

/// Hole by hole scores for a whole round, nine holes at a time. A team's shows which score counted.
struct RoundScorecard: View {
    let event: Event
    let playerIDs: [String]
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Everything on the card grows together with the text size chosen in iOS Settings.
    @ScaledMetric(relativeTo: .caption) private var unit = 1.0

    private var isTeam: Bool { event.isTeamTournament }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Scorecard").font(.body2Bold).accessibilityAddTraits(.isHeader)
                if isTeam { Text("Green is the lowest score on the hole, the one that counts.").font(.caption).foregroundStyle(.softText) }
            }
            Group {
                // Larger text needs more room than the phone has, so the card scrolls sideways.
                if typeSize > .large {
                    ScrollView(.horizontal) { table.frame(width: 346 * unit) }
                } else {
                    table
                }
            }
            .padding(16)
            .cardSurface()
        }
        .padding(.top, 8)
    }

    private var table: some View {
        let nines = stride(from: 0, to: event.holeCount, by: 9).map { $0..<min($0 + 9, event.holeCount) }
        let cards = playerIDs.map { store.card(event: event, playerID: $0).strokes }, best = Scoring.bestBall(cards)
        return VStack(spacing: 20 * unit) {
            ForEach(nines, id: \.lowerBound) { nine in
                VStack(spacing: 0) {
                    line("HOLE", nine.map { "\(event.holes[$0].number)" }, total: nine.lowerBound == 0 ? "Out" : "In").fontWeight(.bold)
                    ForEach(tees, id: \.self) { tees in
                        let pars = nine.map { event.holes[$0].played(from: tees).par }
                        line("Par (\(tees.letter))", pars.map(String.init), total: "\(pars.reduce(0, +))")
                    }
                    ForEach(Array(playerIDs.enumerated()), id: \.element) { index, id in
                        scores(id, nine.map { cards[index][$0] }, best: nine.map { best[$0] }, nine)
                    }
                    if isTeam {
                        let team = nine.map { best[$0] }
                        line("Team", team.map { $0.map(String.init) ?? "" }, total: total(team)).fontWeight(.bold)
                    }
                }
            }
        }
        .monospacedDigit()
        .foregroundStyle(Color.ink)
    }

    /// Men's and women's par can differ, so each is printed when someone plays it.
    private var tees: [Tees] { [.mens, .womens].filter { tees in playerIDs.contains { store.player($0).tees == tees } } }

    private func total(_ strokes: [Int?]) -> String {
        let saved = strokes.compactMap { $0 }
        return saved.isEmpty ? "" : "\(saved.reduce(0, +))"
    }

    private func line(_ title: String, _ values: [String], total: String) -> some View {
        ScorecardLine(title: Text(title), unit: unit) {
            ForEach(values.indices, id: \.self) { Text(values[$0]).frame(maxWidth: .infinity) }
        } total: {
            Text(total).fontWeight(.bold)
        }
        .frame(height: 32 * unit)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.neutral300).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }

    private func scores(_ id: String, _ strokes: [Int?], best: [Int?], _ nine: Range<Int>) -> some View {
        let pars = nine.map { event.holes(for: store.player(id))[$0].par }
        let counts = strokes.indices.map { isTeam && strokes[$0] != nil && strokes[$0] == best[$0] }
        let spoken = strokes.indices.compactMap { hole in
            strokes[hole].map { "hole \(event.holes[nine.lowerBound + hole].number), \($0)" + (counts[hole] ? ", counted" : "") }
        }
        return ScorecardLine(title: Text(store.player(id).firstName), unit: unit) {
            ForEach(strokes.indices, id: \.self) { hole in
                ScoreMark(strokes: strokes[hole], par: pars[hole], isWon: counts[hole], unit: unit).frame(maxWidth: .infinity)
            }
        } total: {
            Text(total(strokes))
        }
        .fontWeight(.bold)
        .padding(.vertical, 6 * unit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(store.player(id).firstName): " + (spoken.isEmpty ? "no scores yet" : spoken.joined(separator: "; ") + ". Total \(total(strokes))"))
    }
}
