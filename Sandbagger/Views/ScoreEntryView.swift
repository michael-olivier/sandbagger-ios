import SwiftUI

/// One hole at a time. Every score starts at par and counts once the hole is saved.
struct ScoreEntryView: View {
    let session: ScoringSession
    /// Set when the page sits inside a tab instead of covering the screen.
    var onExit: (() -> Void)?

    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var hole = 0
    @State private var strokes: [String: Int] = [:]
    /// Changes left behind by going back a hole. Shown again on return, but not saved yet.
    @State private var drafts: [Int: [String: Int]] = [:]
    @State private var isReviewing = false
    @State private var isConfirming = false
    @State private var isFinished = false
    @State private var isShowingRules = false
    @State private var isDeleting = false
    @State private var isShowingScorecard = false
    @State private var isStopping = false
    /// Runs once the Stop Scoring drawer has closed.
    @State private var afterStopping: (() -> Void)?
    @State private var hasOpened = false

    private var event: Event { session.event }
    private var isLeague: Bool { if case .league = event.kind { true } else { false } }
    /// The par this golfer plays the hole at.
    private func par(_ id: String, at index: Int? = nil) -> Int {
        event.holes(for: store.player(id))[index ?? hole].par
    }
    private func parLabel(_ index: Int) -> String {
        event.parLabel(index, for: session.playerIDs.map(store.player))
    }
    private var cards: [Scorecard] { session.playerIDs.map { store.card(event: event, playerID: $0) } }
    private var unsavedHoles: [Int] {
        event.holes.indices.filter { index in cards.contains { $0.strokes[index] == nil } }
    }
    /// Where the main button leads: the next hole, or `nil` for the review once no other hole is missing.
    private var nextHole: Int? {
        guard let missed = unsavedHoles.first(where: { $0 != hole }) else { return nil }
        return hole < event.holeCount - 1 ? hole + 1 : missed
    }

    var body: some View {
        Group {
            if isLeague {
                Group { if isReviewing { review } else { leagueEntry } }
                    .safeAreaInset(edge: .top, spacing: 0) {
                        LeagueScoringHeader(title: store.league.name, format: event.format) { stop() } onRules: { isShowingRules = true }
                    }
                    .toolbar(.hidden, for: .navigationBar)
            } else {
                NavigationStack {
                    Group {
                        if isFinished { finished } else if isReviewing { review } else { entry }
                    }
                    .navigationTitle(event.name)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Close") { stop() }.font(.body2Bold)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Rules") { isShowingRules = true }.font(.body2Bold)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingRules) { RulesSheet(event: event) }
        .sheet(isPresented: $isStopping) {
            afterStopping?()
            afterStopping = nil
        } content: {
            StopScoringView {
                store.pause(event: event, playerIDs: session.playerIDs, changes: changes)
                // Stay if the phone couldn't save, so the error shows and nothing is lost.
                if store.saveError == nil { afterStopping = close }
                isStopping = false
            } onDelete: {
                store.deleteScores(event: event, playerIDs: session.playerIDs)
                afterStopping = close
                isStopping = false
            }
        }
        .sheet(isPresented: $isShowingScorecard) { LeagueScorecard(event: event, playerID: session.playerIDs[0]) }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            // Coming back from another tab must not reset the hole being scored.
            guard !hasOpened else { return }
            hasOpened = true
            if event.kind != .casual { drafts = store.drafts(for: event) }
            if let next = unsavedHoles.first { show(next) } else { isReviewing = true }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    /// What saving a hole now would start from: its saved scores, or par.
    private func startingStrokes(_ index: Int) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: cards.map { ($0.playerID, $0.strokes[index] ?? par($0.playerID, at: index)) })
    }

    /// Every hole changed since it was last saved, the one on screen included.
    private var changes: [Int: [String: Int]] {
        var all = drafts
        if !isReviewing { all[hole] = strokes }
        return all.filter { $0.value != startingStrokes($0.key) }
    }

    /// Asks before leaving a round, unless there is nothing to keep.
    private func stop() {
        let hasScores = cards.contains { $0.strokes.contains { $0 != nil } } || !changes.isEmpty
        if event.kind != .casual, hasScores, !cards.allSatisfy(\.isSubmitted) { isStopping = true } else { close() }
    }

    private func close() {
        if let onExit { onExit() } else { dismiss() }
    }

    // MARK: Entering a league hole

    /// Golfers listed next to the opponent they are playing.
    private var groups: [[String]] {
        guard let matchup = session.playerIDs.first.flatMap(event.matchup(for:)) else { return [session.playerIDs] }
        return matchup.pairings
            .map { [$0.home, $0.away].filter(session.playerIDs.contains) }
            .filter { !$0.isEmpty }
    }

    private var leagueEntry: some View {
        Page {
            HoleSwitcher(
                number: event.holes[hole].number, par: parLabel(hole),
                previous: hole > 0 ? event.holes[hole - 1].number : nil,
                next: nextHole.map { event.holes[$0].number },
                onPrevious: goBack, onNext: saveHole)
            .padding(.top, 16)
            .padding(.bottom, 17)
            if let error = store.saveError { Text(error).font(.body2Bold).foregroundStyle(.red) }
            ForEach(groups, id: \.self) { group in
                if group != groups.first { Divider().padding(.horizontal, 24) }
                VStack(spacing: 8) {
                    ForEach(group, id: \.self) { id in
                        LeagueStrokeRow(
                            player: store.player(id), outcomes: store.outcomes(for: id, in: event), current: hole,
                            received: event.format == .matchPlay ? store.strokesReceived(by: id, in: event)[hole] : 0,
                            maximum: Scoring.leagueMaximum(par: par(id)), strokes: binding(for: id))
                    }
                }
            }
            Button { isShowingScorecard = true } label: {
                Label { Text("View Scorecard") } icon: { Image("ScoreIcons/scorecard").resizable().frame(width: 20, height: 20) }
                    .font(.body2)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .contentMargins(.horizontal, 8, for: .scrollContent) // 24 from the edges, as designed
    }

    private func goBack() {
        drafts[hole] = strokes
        show(hole - 1)
    }

    // MARK: Entering a hole

    private var entry: some View {
        Page {
            VStack(spacing: 2) {
                Text("Hole \(event.holes[hole].number)").font(.heading1)
                Text(parLabel(hole)).font(.heading3).foregroundStyle(.softText)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            ForEach(session.playerIDs, id: \.self) { id in
                StrokeRow(name: store.player(id).name, par: par(id), strokes: binding(for: id))
            }
            if event.isTeamTournament, let best = session.playerIDs.map({ strokes[$0] ?? par($0) }).min() {
                HStack {
                    Text("Team score on this hole").font(.body1)
                    Spacer()
                    Text("\(best)").font(.heading2).monospacedDigit()
                }
                .padding(16)
                .cardSurface(.brandHighlight)
                .accessibilityElement(children: .combine)
            }
            Text("Scores start at par. Tap + or \u{2212} to change them.")
                .font(.body2).foregroundStyle(.softText)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            if event.kind == .casual {
                Button("Delete this round", role: .destructive) { isDeleting = true }
                    .font(.body2Bold)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
        }
        .alert("Delete this round?", isPresented: $isDeleting) {
            Button("Delete", role: .destructive) {
                store.deleteCasualRound(event)
                dismiss()
            }
            Button("Keep playing", role: .cancel) {}
        } message: {
            Text("All scores from this round will be gone for good.")
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                if let error = store.saveError { Text(error).font(.body2Bold).foregroundStyle(.red) }
                if typeSize >= .xxLarge {
                    nextButton
                    previousButton
                } else {
                    HStack(spacing: 10) {
                        previousButton
                        nextButton
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
            }
            .padding(16)
            .background(Color.pageBackground)
        }
    }

    private var nextButton: some View {
        Button(nextHole.map { "Go to Hole \(event.holes[$0].number)" } ?? "Review Scores") { saveHole() }
            .buttonStyle(BigButtonStyle())
    }

    @ViewBuilder private var previousButton: some View {
        if hole > 0 {
            Button("Previous Hole (\(event.holes[hole - 1].number))", action: goBack)
            .buttonStyle(BigButtonStyle(isPrimary: false))
        }
    }

    private func binding(for id: String) -> Binding<Int> {
        Binding { strokes[id] ?? par(id) } set: { strokes[id] = $0 }
    }

    private func show(_ index: Int) {
        hole = index
        strokes = startingStrokes(index).merging(drafts[index] ?? [:]) { _, draft in draft }
        isReviewing = false
    }

    private func saveHole() {
        let next = nextHole
        store.saveHole(hole, strokes: strokes, event: event)
        drafts[hole] = nil
        if let next { show(next) } else { isReviewing = true }
    }

    // MARK: Review and submit

    private var review: some View {
        Page {
            Text("Check your scores").font(.heading1)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(cards, id: \.playerID) { card in
                    HStack {
                        Text(store.player(card.playerID).name)
                        Spacer()
                        if let gross = card.gross {
                            Text("\(gross)  (\(Scoring.toPar(gross, par: event.par(for: store.player(card.playerID)))))").bold().monospacedDigit()
                        }
                    }
                    .font(.body1)
                    .accessibilityElement(children: .combine)
                }
                if event.isTeamTournament, unsavedHoles.isEmpty {
                    Divider()
                    HStack {
                        Text("Team best ball")
                        Spacer()
                        Text("\(Scoring.bestBall(cards.map(\.strokes)).compactMap { $0 }.reduce(0, +))").monospacedDigit()
                    }
                    .font(.body1Bold)
                    .accessibilityElement(children: .combine)
                }
            }
            .card()

            Text("Tap a hole to fix it").font(.body2Bold)
            ForEach(event.holes.indices, id: \.self) { index in
                Button { show(index) } label: { reviewRow(index) }.buttonStyle(.plain)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Submit final scores") { isConfirming = true }
                .buttonStyle(BigButtonStyle())
                .disabled(!unsavedHoles.isEmpty)
                .padding(16)
                .background(Color.pageBackground)
        }
        .alert("Submit final scores?", isPresented: $isConfirming) {
            Button("Submit") {
                if store.submit(event: event, playerIDs: session.playerIDs), store.saveError == nil {
                    if event.kind == .casual { isFinished = true } else { close() }
                }
            }
            Button("Keep checking", role: .cancel) {}
        } message: {
            Text(event.kind == .casual
                ? "This finishes your round. You can't change scores after this."
                : "Everyone will see them on the leaderboard. "
                    + (event.matchups.isEmpty ? "You can't change them after this." : "After this, only your league director can change them."))
        }
    }

    private var finished: some View {
        Page {
            Text("Round finished").font(.heading1)
            if let game = event.game { GameNote(game: game) }
            LeaderboardList(rows: store.leaderboard(event, by: .gross), event: event)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Done") { dismiss() }
                .buttonStyle(BigButtonStyle())
                .padding(16)
                .background(Color.pageBackground)
        }
    }

    private func reviewRow(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Hole \(event.holes[index].number)").bold()
                Text(parLabel(index)).foregroundStyle(.softText)
                Spacer()
                Image(systemName: "pencil").accessibilityHidden(true)
            }
            .font(.body1)
            Text(cards.map { card in
                "\(store.player(card.playerID).firstName) \(card.strokes[index].map(String.init) ?? "–")"
            }.joined(separator: "   "))
            .font(.body2Bold)
        }
        .card()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// A golfer's name and score with one big button on each side of the number.
struct StrokeRow: View {
    let name: String
    let par: Int
    @Binding var strokes: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body1Bold)
                Text(Scoring.holeName(strokes: strokes, par: par)).font(.body2).foregroundStyle(.softText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) {
                step("minus", by: -1, label: "One less stroke for \(name)")
                Text("\(strokes)")
                    .font(.interFixed(40, .bold))
                    .monospacedDigit()
                    .frame(minWidth: 52)
                    .accessibilityLabel("\(name), \(strokes) strokes")
                step("plus", by: 1, label: "One more stroke for \(name)")
            }
        }
        .card()
        .sensoryFeedback(.selection, trigger: strokes)
    }

    private func step(_ symbol: String, by amount: Int, label: String) -> some View {
        Button { strokes += amount } label: {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(Color.brandGreen, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(!Scoring.strokeRange.contains(strokes + amount))
        .accessibilityLabel(label)
    }
}

/// What to do with the scores when a golfer leaves a round before submitting it.
private struct StopScoringView: View {
    let onFinishLater: () -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirming = false

    var body: some View {
        Page {
            Text("Stop scoring?").font(.heading1).padding(.top, 16)
            Text("Finish later keeps every score. You can pick up at the same hole.").font(.body1)
            Button("Keep Scoring") { dismiss() }.buttonStyle(BigButtonStyle())
            Button("Finish Later", action: onFinishLater).buttonStyle(BigButtonStyle(isPrimary: false))
            Button("Delete These Scores", role: .destructive) { isConfirming = true }
                .font(.body1)
                .foregroundStyle(Color.deleteRed)
                .frame(maxWidth: .infinity, minHeight: 60)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .alert("Delete these scores?", isPresented: $isConfirming) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Keep Them", role: .cancel) {}
        } message: {
            Text("Every score entered for this round will be erased. It cannot be undone.")
        }
    }
}
