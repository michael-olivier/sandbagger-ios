import SwiftUI

/// The whole match on one card, opened from the scoring page.
struct LeagueScorecard: View {
    let event: Event
    /// Anyone in the match.
    let playerID: String
    /// Adds when it was played, the points and how they were won. Used for matches on the League page.
    var showsResult = false
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                if let matchup = event.matchup(for: playerID) {
                    VStack(spacing: 24) {
                        VStack(spacing: 4) {
                            Text("\(matchup.home.name) vs. \(matchup.away.name)")
                                .font(.body1Bold)
                                .accessibilityAddTraits(.isHeader)
                            if showsResult {
                                Text("\(event.date.formatted(.dateTime.weekday(.wide).month().day())) \u{2022} \(event.holesLabel)").font(.caption)
                            }
                        }
                        .multilineTextAlignment(.center)
                        if showsResult {
                            if store.result(of: matchup, in: event) != nil {
                                MatchPoints(event: event, matchup: matchup)
                            } else {
                                Text(store.missing(from: matchup, in: event)).font(.body2Bold).multilineTextAlignment(.center)
                            }
                        }
                        if typeSize.isAccessibilitySize {
                            // Side by side, the largest text would break the names apart.
                            StrokeNotes(event: event, matchup: matchup)
                        } else {
                            teams(matchup)
                        }
                        ScorecardTable(event: event, matchup: matchup)
                        if showsResult, let result = store.result(of: matchup, in: event) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("How the points were won").font(.body2Bold).accessibilityAddTraits(.isHeader)
                                ForEach(result.lines) { Text(store.explain($0, in: matchup)) }
                                if event.format == .matchPlay, !typeSize.isAccessibilitySize {
                                    ForEach(store.strokeNotes(for: matchup, in: event), id: \.self) { Text($0).foregroundStyle(.softText) }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        let changes = store.corrections(in: event, for: matchup.playerIDs)
                        if !changes.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("* Changed by the league director").font(.body2Bold)
                                ForEach(changes) { CorrectionDetails(correction: $0) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 30)
                    .padding(.bottom, 24)
                }
            }
            .foregroundStyle(Color.ink)
            .background(.white)
            .navigationTitle(showsResult ? event.name : "Scorecard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", systemImage: "xmark") { dismiss() }.tint(.ink)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    // MARK: Teams

    private func teams(_ matchup: Matchup) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text(matchup.home.name)
                Spacer()
                Text(matchup.away.name)
            }
            .fontWeight(.semibold)
            ForEach(matchup.pairings, id: \.home) { pair in
                let home = store.strokesReceived(by: pair.home, in: event).reduce(0, +)
                let away = store.strokesReceived(by: pair.away, in: event).reduce(0, +)
                let showsStrokes = event.format == .matchPlay
                HStack(spacing: 6) {
                    Text(nameAndHandicap(pair.home))
                    if showsStrokes { StrokeDots(count: home, name: store.player(pair.home).firstName) }
                    Spacer(minLength: 12)
                    if showsStrokes { StrokeDots(count: away, name: store.player(pair.away).firstName) }
                    Text(nameAndHandicap(pair.away)).multilineTextAlignment(.trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(nameAndHandicap(pair.home)) plays \(nameAndHandicap(pair.away)). "
                        + (home + away == 0 ? "No strokes" : "\(store.player(home > 0 ? pair.home : pair.away).firstName) gets \(count(home + away))"))
            }
        }
        .font(.smallPrint)
    }

    private func count(_ strokes: Int) -> String { strokes == 1 ? "1 Stroke" : "\(strokes) Strokes" }

    private func nameAndHandicap(_ id: String) -> String {
        let name = store.player(id).firstName
        guard let index = store.indexes[id] else { return name }
        return "\(name) (\(index.formatted(.number.precision(.fractionLength(1)))))"
    }
}

/// Hole by hole scores for a whole match, or for one golfer and their opponent.
struct ScorecardTable: View {
    let event: Event
    let matchup: Matchup
    var golfer: String?
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Everything on the card grows together with the text size chosen in iOS Settings.
    @ScaledMetric(relativeTo: .caption) private var unit = 1.0

    var body: some View {
        // Larger text needs more room than the phone has, so the card scrolls sideways.
        if typeSize > .large {
            ScrollView(.horizontal) { table.frame(width: 346 * unit) }
        } else {
            table
        }
    }

    private var table: some View {
        let pairings = matchup.pairings.filter { golfer == nil || golfer == $0.home || golfer == $0.away }
        return VStack(spacing: 0) {
            line("HOLE", event.holes.map { "\($0.number)" }, total: "Total").fontWeight(.bold)
            ForEach(Array(pairings.enumerated()), id: \.offset) { index, pair in
                let before = index == 0 ? [] : tees(pairings[index - 1])
                ForEach(tees(pair).filter { !before.contains($0) }, id: \.self) { parLines($0) }
                scores(pair.home)
                scores(pair.away).padding(.bottom, 8 * unit)
            }
        }
        .monospacedDigit()
    }

    /// Whose par to print above a pair: usually one, or both when they play different tees.
    private func tees(_ pair: (home: String, away: String)) -> [Tees] {
        let (home, away) = (store.player(pair.home).tees, store.player(pair.away).tees)
        return home == away ? [home] : [home, away]
    }

    @ViewBuilder private func parLines(_ tees: Tees) -> some View {
        let holes = event.holes.map { $0.played(from: tees) }
        line(tees == .mens ? "HCP" : "HCP (F)", holes.map { "\($0.strokeIndex)" }, total: "")
        line("Par (\(tees.letter))", holes.map { "\($0.par)" }, total: "\(holes.reduce(0) { $0 + $1.par })")
    }

    private func line(_ title: String, _ values: [String], total: String) -> some View {
        row(title: Text(title)) {
            ForEach(values.indices, id: \.self) { Text(values[$0]).frame(maxWidth: .infinity) }
        } total: {
            Text(total).fontWeight(.bold)
        }
        .frame(height: 32 * unit)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.neutral300).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }

    private func scores(_ id: String) -> some View {
        let card = store.card(event: event, playerID: id)
        let pars = event.holes(for: store.player(id)).map(\.par)
        let outcomes = store.outcomes(for: id, in: event)
        let received = event.format == .matchPlay
            ? store.strokesReceived(by: id, in: event) : pars.map { _ in 0 }
        let saved = card.strokes.compactMap { $0 }
        let changed = Set(store.corrections(in: event, for: [id]).map(\.hole))
        return row(title: Text(store.player(id).firstName)) {
            ForEach(card.strokes.indices, id: \.self) { hole in
                ScoreMark(strokes: card.strokes[hole], par: pars[hole], isWon: outcomes[hole] == .won, unit: unit)
                    .overlay(alignment: .topTrailing) { if changed.contains(hole) { Text("*").font(.interFixed(18 * unit, .heavy)).offset(x: 7 * unit, y: -6 * unit) } }
                    .overlay(alignment: .bottom) { dots(received[hole]).offset(y: 8 * unit) }
                    .frame(maxWidth: .infinity)
            }
        } total: {
            Text(saved.isEmpty ? "" : "\(saved.reduce(0, +))\(changed.isEmpty ? "" : "*")")
        }
        .fontWeight(.bold)
        .padding(.top, 8 * unit)
        .padding(.bottom, 14 * unit) // room for a dot under every score, so they all line up
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary(id, card: card, outcomes: outcomes, received: received, changed: changed))
    }

    private func dots(_ count: Int) -> some View {
        HStack(spacing: 2 * unit) {
            ForEach(0..<count, id: \.self) { _ in Circle().fill(Color.strokeGreen).frame(width: 4 * unit, height: 4 * unit) }
        }
        .frame(height: 4 * unit)
    }

    private func row(
        title: Text, @ViewBuilder cells: () -> some View, @ViewBuilder total: () -> some View
    ) -> some View {
        ScorecardLine(title: title, unit: unit, cells: cells, total: total)
    }

    private func count(_ strokes: Int) -> String { strokes == 1 ? "1 Stroke" : "\(strokes) Strokes" }

    private func summary(
        _ id: String, card: Scorecard, outcomes: [Scoring.HoleOutcome], received: [Int], changed: Set<Int>
    ) -> String {
        let holes = event.holes.indices.compactMap { hole -> String? in
            guard let strokes = card.strokes[hole] else { return nil }
            return "hole \(event.holes[hole].number), \(strokes)"
                + (received[hole] > 0 ? " with \(count(received[hole]))" : "") + (outcomes[hole] == .won ? ", won" : "")
                + (changed.contains(hole) ? ", changed by the director" : "")
        }
        let total = card.strokes.compactMap { $0 }.reduce(0, +)
        return "\(store.player(id).firstName): " + (holes.isEmpty ? "no scores yet" : holes.joined(separator: "; ") + ". Total \(total)")
    }
}

/// One line of a scorecard: a name, nine holes and a total.
struct ScorecardLine<Cells: View, Total: View>: View {
    let title: Text
    let unit: Double
    @ViewBuilder let cells: Cells
    @ViewBuilder let total: Total

    var body: some View {
        HStack(spacing: 0) {
            title.lineLimit(1).minimumScaleFactor(0.7).frame(width: 62 * unit, alignment: .leading)
            cells
            total.lineLimit(1).minimumScaleFactor(0.7).frame(width: 32 * unit)
        }
        .font(.interFixed(12 * unit, .regular))
    }
}

/// A score the way golfers write it: circled under par, boxed over par, doubled for two or more. Green when it won the hole, or counted for the team.
struct ScoreMark: View {
    let strokes: Int?
    let par: Int
    let isWon: Bool
    let unit: Double

    var body: some View {
        let over = (strokes ?? par) - par
        let shape = over < 0 ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: 4 * unit))
        Text(strokes.map(String.init) ?? "")
            .frame(width: 24 * unit, height: 24 * unit)
            .background(isWon ? Color.wonGreen : .clear, in: shape)
            .overlay { if over != 0 { shape.stroke(Self.outline, lineWidth: 1) } }
            .overlay { if abs(over) > 1 { shape.stroke(Self.outline, lineWidth: 1).padding(2.5 * unit) } }
    }

    private static let outline = Color.quietText
}
