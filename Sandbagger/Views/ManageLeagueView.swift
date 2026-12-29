import SwiftUI

/// The pages that open on top of the League tab.
enum LeaguePage: Hashable {
    case scoring(Event)
    case manage, golfers, requests, scores
    case player(Player)
}

/// Where a director runs the league. Players never see it.
struct ManageLeagueView: View {
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let week = store.currentWeek, waiting = store.waitingRequests.count
        let golfers = SampleData.players.count + store.addedGolfers.count
        Page {
            Text(store.league.name).font(.title3)
            row(.scores, "Scores This Week", "\(week.playerIDs.count - store.owing(week).count) of \(week.playerIDs.count) are in")
            row(.requests, "Join Requests", waiting == 0 ? "None waiting" : "\(waiting) waiting for your answer")
            row(.golfers, "Golfers", "\(golfers) in the league")
        }
        .navigationTitle("Manage League")
        .navigationBarTitleDisplayMode(.large)
    }

    private func row(_ page: LeaguePage, _ title: String, _ detail: String) -> some View {
        NavigationLink(value: page) { LinkRow(title: title, detail: detail) }.buttonStyle(.plain)
    }
}

/// A card that opens another page.
struct LinkRow: View {
    let title: String
    let detail: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title3.bold())
                Text(detail).font(.body).foregroundStyle(.softText)
            }
            .multilineTextAlignment(.leading)
            Spacer()
            Image(systemName: "chevron.right").font(.headline).accessibilityHidden(true)
        }
        .card()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Who still owes scores this week, one match at a time.
struct MissingScoresView: View {
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let week = store.currentWeek, owing = store.owing(week)
        Page {
            Text("\(week.name), \(week.date.formatted(.dateTime.weekday(.wide).month().day()))").font(.title3)
            if owing.isEmpty { Text("Every score is in.").font(.title2.bold()) }
            ForEach(week.matchups) { matchup in
                let missing = matchup.playerIDs.filter(owing.contains)
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.title3.bold())
                    if missing.isEmpty {
                        Label("All scores are in", systemImage: "checkmark.circle.fill").font(.body)
                    }
                    ForEach(missing, id: \.self) { id in
                        HStack(spacing: 12) {
                            Avatar(player: store.player(id), size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.player(id).name).font(.title3)
                                Text(progress(id, in: week)).font(.body).foregroundStyle(.softText)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .card()
            }
        }
        .navigationTitle("Scores This Week")
        .navigationBarTitleDisplayMode(.large)
    }

    private func progress(_ id: String, in week: Event) -> String {
        let saved = store.card(event: week, playerID: id).strokes.count { $0 != nil }
        return switch saved {
        case 0: "No scores yet"
        case week.holeCount: "Every hole scored, not submitted"
        default: "\(saved) of \(week.holeCount) holes scored"
        }
    }
}

/// People asking to join, with the director's answer.
struct JoinRequestsView: View {
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Page {
            Label("Sample requests. Nobody is emailed.", systemImage: "info.circle.fill")
                .font(.callout.weight(.semibold)).foregroundStyle(.softText)
            ForEach(SampleData.joinRequests) { request in
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(request.name).font(.title2.bold())
                        Text("Handicap \(request.handicap.formatted(.number.precision(.fractionLength(1))))").font(.title3)
                        Text("\u{201C}\(request.message)\u{201D}").font(.body)
                    }
                    .accessibilityElement(children: .combine)
                    switch store.requestAnswers[request.id] {
                    case nil:
                        Button("Add to League") { store.answer(request, .added) }
                            .buttonStyle(BigButtonStyle())
                            .accessibilityLabel("Add to League, \(request.name)")
                        Button("Decline") { store.answer(request, .declined) }
                            .buttonStyle(BigButtonStyle(isPrimary: false))
                            .accessibilityLabel("Decline, \(request.name)")
                    case .added:
                        Label("\(request.firstName) is in the league, with no team yet", systemImage: "checkmark.circle.fill").font(.headline)
                        undo(request)
                    case .declined:
                        Text("You declined this request").font(.headline)
                        undo(request)
                    }
                }
                .card()
            }
        }
        .navigationTitle("Join Requests")
        .navigationBarTitleDisplayMode(.large)
    }

    private func undo(_ request: JoinRequest) -> some View {
        Button("Undo") { store.answer(request, nil) }
            .buttonStyle(BigButtonStyle(isPrimary: false))
            .accessibilityLabel("Undo, \(request.name)")
    }
}

/// Everyone in the league, by team.
struct GolferListView: View {
    @Environment(LeagueStore.self) private var store

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 4) {
                Text("League code: \(SampleData.leagueCode)").font(.title3.bold())
                Text("Golfers on this list enter it to connect in the app.").font(.body)
            }
            .card()
            .accessibilityElement(children: .combine)
            if !store.addedGolfers.isEmpty {
                Text("No team yet").font(.title2.bold())
                ForEach(store.addedGolfers) { golfer in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(golfer.name).font(.title3.bold())
                        Text("\(golfer.handicap.formatted(.number.precision(.fractionLength(1)))) handicap").font(.body).foregroundStyle(.softText)
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }
            }
            ForEach(store.teams) { team in
                Text(team.name).font(.title2.bold())
                ForEach(Array(team.playerIDs.enumerated()), id: \.element) { seat, id in
                    let player = store.player(id)
                    NavigationLink(value: LeaguePage.player(player)) {
                        LinkRow(title: player.name, detail: detail(id, seat: seat))
                    }
                    .buttonStyle(.plain)
                }
            }
            SampleDataNote()
        }
        .navigationTitle("Golfers")
        .navigationBarTitleDisplayMode(.large)
    }

    private func detail(_ id: String, seat: Int) -> String {
        let index = (store.handicaps[id]?.index ?? 0).formatted(.number.precision(.fractionLength(1)))
        let facts = "\(seat == 0 ? "A" : "B") player, \(index) handicap"
        return SampleData.notConnected.contains(id) ? facts + "\nHasn't connected in the app yet" : facts
    }
}
