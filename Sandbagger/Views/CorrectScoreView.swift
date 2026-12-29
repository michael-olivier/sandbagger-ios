import SwiftUI

/// Every submitted league score, one week at a time, for the director to pick the one that is wrong.
struct PickScoreView: View {
    @Environment(LeagueStore.self) private var store
    /// `nil` means the latest week.
    @State private var week: Int?

    var body: some View {
        let index = week ?? store.weeks.count - 1, event = store.weeks[index]
        Page {
            Text("Tap the golfer whose score is wrong.").font(.heading3)
            Text("Only a league director can change a submitted score. Both teams are told what changed and why.").font(.body2)
            WeekPicker(weeks: store.weeks, index: Binding { index } set: { week = $0 })
            ForEach(event.matchups) { matchup in
                let submitted = matchup.playerIDs.filter { store.card(event: event, playerID: $0).isSubmitted }
                if !submitted.isEmpty {
                    Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.body1Bold)
                    ForEach(submitted, id: \.self) { id in
                        NavigationLink(value: LeaguePage.correctScore(event, store.player(id))) {
                            LinkRow(title: store.player(id).name, detail: detail(id, in: event))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Scores that aren't submitted yet aren't listed. Golfers can still change those.").font(.body2).foregroundStyle(.softText)
        }
        .navigationTitle("Correct a Score")
        .navigationBarTitleDisplayMode(.large)
    }

    private func detail(_ id: String, in event: Event) -> String {
        let total = "\(store.card(event: event, playerID: id).gross ?? 0) strokes"
        return store.adjustment(of: id, in: event).map { "\(total)\n\($0)" } ?? total
    }
}

/// Changes one hole on a submitted card.
struct CorrectScoreView: View {
    let event: Event
    let golfer: Player
    @Environment(LeagueStore.self) private var store
    @State private var hole: Int?
    @State private var strokes = 0
    @State private var reason: ScoreCorrection.Reason?
    @State private var isConfirming = false

    var body: some View {
        let card = store.card(event: event, playerID: golfer.id)
        let changes = store.corrections(in: event, for: [golfer.id])
        Page {
            Text("\(event.name), \(card.gross ?? 0) strokes in all").font(.body1)
            if let error = store.saveError {
                Label(error, systemImage: "exclamationmark.triangle.fill").font(.body2Bold).card()
            }
            Text("Which hole is wrong?").font(.heading3)
            ChoicePicker(
                options: event.holes.indices.map { (Optional($0), "Hole \(event.holes[$0].number): \(card.strokes[$0] ?? 0)") },
                selection: Binding { hole } set: { hole = $0; strokes = $0.flatMap { card.strokes[$0] } ?? 0 },
                columns: 3)
            if let hole {
                Text("What should hole \(event.holes[hole].number) be?").font(.heading3)
                LeagueStrokeRow(
                    player: golfer, outcomes: store.outcomes(for: golfer.id, in: event), current: hole,
                    received: store.strokesReceived(by: golfer.id, in: event)[hole],
                    maximum: Scoring.leagueMaximum(par: event.holes(for: golfer)[hole].par), strokes: $strokes)
                Text("Why is it changing?").font(.heading3)
                ChoicePicker(options: ScoreCorrection.Reason.allCases.map { (Optional($0), $0.rawValue) }, selection: $reason, columns: 1)
                Button("Change Score") { isConfirming = true }
                    .buttonStyle(BigButtonStyle())
                    .disabled(reason == nil || strokes == card.strokes[hole])
                if strokes == card.strokes[hole] {
                    Text("Tap + or \u{2212} to set the right score first.").font(.body2)
                } else if reason == nil {
                    Text("Pick a reason first. Both teams will see it.").font(.body2)
                }
            }
            if !changes.isEmpty {
                Text("Changes so far").font(.heading3)
                ForEach(changes) { CorrectionDetails(correction: $0).card() }
            }
        }
        .navigationTitle(golfer.name)
        .navigationBarTitleDisplayMode(.large)
        .alert("Change \(golfer.firstName)'s score?", isPresented: $isConfirming) {
            Button("Change Score", action: change)
            Button("Cancel", role: .cancel) {}
        } message: {
            if let hole, let old = card.strokes[hole], let gross = card.gross {
                Text("Hole \(event.holes[hole].number) goes from \(old) to \(strokes), and the total from \(gross) to \(gross + strokes - old). Both teams will be told.")
            }
        }
    }

    private func change() {
        guard let hole, let reason else { return }
        store.correctScore(of: golfer.id, hole: hole, to: strokes, reason: reason, in: event)
        self.hole = nil
        self.reason = nil
    }
}

/// Who changed what, why, and what it did to the match.
struct CorrectionDetails: View {
    let correction: ScoreCorrection
    @Environment(LeagueStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.summary(of: correction)).font(.body2Bold)
            Text("Reason: \(correction.reason.rawValue)").font(.body2)
            Text(store.effect(of: correction)).font(.body2)
            Text("Changed \(correction.date.formatted(.dateTime.weekday(.wide).month().day()))").font(.body2).foregroundStyle(.softText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Tells a golfer about a change to their match. It stays on Home until they have read it.
struct CorrectionNotice: View {
    let correction: ScoreCorrection
    @Environment(LeagueStore.self) private var store
    @State private var isShowingScorecard = false

    var body: some View {
        if let (event, matchup) = store.match(of: correction) {
            VStack(alignment: .leading, spacing: 12) {
                Label("A score in your match was changed", systemImage: "pencil.circle.fill").font(.body1Bold)
                Text("\(event.name), \(matchup.home.name) vs. \(matchup.away.name)").font(.body2)
                CorrectionDetails(correction: correction)
                Button("View Scorecard") { isShowingScorecard = true }.buttonStyle(BigButtonStyle(isPrimary: false))
                Button("OK, Got It") { store.markRead(correction) }.buttonStyle(BigButtonStyle())
            }
            .padding(16)
            .cardSurface(.brandHighlight)
            .sheet(isPresented: $isShowingScorecard) { LeagueScorecard(event: event, playerID: correction.playerID) }
        }
    }
}
