import SwiftUI

struct ScoringSession: Identifiable {
    let event: Event
    let playerIDs: [String]
    var id: String { event.id + playerIDs.joined() }
}

/// One hole at a time. Every score starts at par and counts once the hole is saved.
struct ScoreEntryView: View {
    let session: ScoringSession

    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var hole = 0
    @State private var strokes: [String: Int] = [:]
    @State private var isReviewing = false
    @State private var isConfirming = false

    private var event: Event { session.event }
    private var par: Int { event.holes[hole].par }
    private var cards: [Scorecard] { session.playerIDs.map { store.card(event: event, playerID: $0) } }
    private var firstUnsavedHole: Int? {
        event.holes.indices.first { index in cards.contains { $0.strokes[index] == nil } }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isReviewing { review } else { entry }
            }
            .navigationTitle(event.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }.font(.headline)
                }
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            if let next = firstUnsavedHole { show(next) } else { isReviewing = true }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    // MARK: Entering a hole

    private var entry: some View {
        Page {
            VStack(spacing: 2) {
                Text("Hole \(event.holes[hole].number)").font(.largeTitle.bold())
                Text("Par \(par)").font(.title2.weight(.semibold)).foregroundStyle(Color.softText)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            ForEach(session.playerIDs, id: \.self) { id in
                StrokeRow(name: store.player(id).name, par: par, strokes: binding(for: id))
            }
            Text("Scores start at par. Tap + or \u{2212} to change them.")
                .font(.callout).foregroundStyle(Color.softText)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                if let error = store.saveError { Text(error).font(.headline).foregroundStyle(.red) }
                Button(hole == event.holeCount - 1 ? "Save and review" : "Save and go to hole \(event.holes[hole].number + 1)") {
                    saveHole()
                }
                .buttonStyle(BigButtonStyle())
                if hole > 0 {
                    Button("Back to hole \(event.holes[hole].number - 1)") { show(hole - 1) }
                        .buttonStyle(BigButtonStyle(isPrimary: false))
                }
            }
            .padding(16)
            .background(Color.pageBackground)
        }
    }

    private func binding(for id: String) -> Binding<Int> {
        Binding { strokes[id] ?? par } set: { strokes[id] = $0 }
    }

    private func show(_ index: Int) {
        hole = index
        strokes = Dictionary(uniqueKeysWithValues: cards.map {
            ($0.playerID, $0.strokes[index] ?? event.holes[index].par)
        })
        isReviewing = false
    }

    private func saveHole() {
        store.saveHole(hole, strokes: strokes, event: event)
        guard let missed = firstUnsavedHole else {
            isReviewing = true
            return
        }
        show(hole < event.holeCount - 1 ? hole + 1 : missed)
    }

    // MARK: Review and submit

    private var review: some View {
        Page {
            Text("Check your scores").font(.largeTitle.bold())
            VStack(alignment: .leading, spacing: 10) {
                ForEach(cards, id: \.playerID) { card in
                    HStack {
                        Text(store.player(card.playerID).name)
                        Spacer()
                        if let gross = card.gross {
                            Text("\(gross)  (\(Scoring.toPar(gross, par: event.par)))").bold().monospacedDigit()
                        }
                    }
                    .font(.title3)
                    .accessibilityElement(children: .combine)
                }
            }
            .card()

            Text("Tap a hole to fix it").font(.headline)
            ForEach(event.holes.indices, id: \.self) { index in
                Button { show(index) } label: { reviewRow(index) }.buttonStyle(.plain)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Submit final scores") { isConfirming = true }
                .buttonStyle(BigButtonStyle())
                .disabled(firstUnsavedHole != nil)
                .padding(16)
                .background(Color.pageBackground)
        }
        .alert("Submit final scores?", isPresented: $isConfirming) {
            Button("Submit") {
                if store.submit(event: event, playerIDs: session.playerIDs), store.saveError == nil { dismiss() }
            }
            Button("Keep checking", role: .cancel) {}
        } message: {
            Text("Everyone will see them on the leaderboard. You can't change them after this.")
        }
    }

    private func reviewRow(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Hole \(event.holes[index].number)").bold()
                Text("Par \(event.holes[index].par)").foregroundStyle(Color.softText)
                Spacer()
                Image(systemName: "pencil").accessibilityHidden(true)
            }
            .font(.title3)
            Text(cards.map { card in
                "\(store.player(card.playerID).firstName) \(card.strokes[index].map(String.init) ?? "–")"
            }.joined(separator: "   "))
            .font(.body.weight(.semibold))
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
                Text(name).font(.title3.bold())
                Text(Scoring.holeName(strokes: strokes, par: par)).font(.body).foregroundStyle(Color.softText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) {
                step("minus", by: -1, label: "One less stroke for \(name)")
                Text("\(strokes)")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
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
