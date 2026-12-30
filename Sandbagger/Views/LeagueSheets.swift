import SwiftUI

/// A page that slides up over the League and Tournaments tabs, closed the same way every time.
struct SheetPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Page { content }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Close", systemImage: "xmark") { dismiss() }.tint(.ink)
                    }
                }
        }
        .presentationDragIndicator(.visible)
    }
}

/// A name and a number, such as "Net score 36".
struct Fact: Identifiable {
    let name: String
    let value: String
    var id: String { name }
}

struct FactRow: View {
    let fact: Fact

    var body: some View {
        HStack {
            Text(fact.name)
            Spacer(minLength: 12)
            Text(fact.value).font(.body2Bold).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

/// Everything about one golfer's round in a league week or a tournament.
struct GolferWeekSheet: View {
    let event: Event
    let golfer: Player
    @Environment(LeagueStore.self) private var store

    var body: some View {
        SheetPage(title: event.name) {
            HStack(spacing: 12) {
                Avatar(player: golfer)
                VStack(alignment: .leading, spacing: 2) {
                    Text(golfer.name).font(.heading3).accessibilityAddTraits(.isHeader)
                    Text(role).font(.caption).foregroundStyle(.softText)
                    Text("\(event.date.formatted(.dateTime.weekday(.wide).month().day())) \u{2022} \(event.holesLabel)").font(.caption).foregroundStyle(.softText)
                }
            }
            if let row = store.leaderboard(event).first(where: { $0.playerID == golfer.id }) {
                ListCard(title: "Score", items: score(row)) { FactRow(fact: $0) }
            }
            if let matchup = event.matchup(for: golfer.id), let opponent = matchup.opponent(of: golfer.id) {
                ListCard(title: "Match against \(store.player(opponent).name)", note: explanation(matchup), items: match(matchup)) { FactRow(fact: $0) }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Scorecard").font(.body2Bold).accessibilityAddTraits(.isHeader)
                    ScorecardTable(event: event, matchup: matchup, golfer: golfer.id).padding(16).cardSurface()
                }
                .padding(.top, 8)
            } else {
                RoundScorecard(event: event, playerIDs: [golfer.id])
            }
            ListCard(title: "Hole by Hole", items: tally) { FactRow(fact: $0) }
            let changes = store.corrections(in: event, for: [golfer.id])
            if !changes.isEmpty {
                ListCard(title: "* Changed by the League Director", items: changes) { CorrectionDetails(correction: $0).padding(16) }
            }
        }
    }

    private var role: String {
        if event.kind == .tournament { return store.indexes[golfer.id].map { "\($0.formatted(.number.precision(.fractionLength(1)))) handicap" } ?? "" }
        let team = store.teams.first { store.golfers(of: $0, in: event).contains(golfer.id) }?.name ?? ""
        return store.isSubstitute(golfer.id, in: event) ? "Substitute for \(team)" : team
    }

    private func score(_ row: Scoring.LeaderboardRow) -> [Fact] {
        [Fact(name: "Place", value: "\(row.placeLabel) of \(store.leaderboard(event).count)"),
         Fact(name: "Strokes", value: "\(row.gross) (\(Scoring.toPar(row.gross, par: event.par(for: golfer))))"),
         Fact(name: "Handicap strokes", value: "\u{2212}\(row.handicap)"),
         Fact(name: "Net score", value: "\(row.net)")]
    }

    private func line(_ matchup: Matchup) -> Scoring.PointLine? {
        store.result(of: matchup, in: event)?.lines.first { $0.homePlayerID == golfer.id || $0.awayPlayerID == golfer.id }
    }

    private func explanation(_ matchup: Matchup) -> String {
        line(matchup).map { store.explain($0, in: matchup) } ?? store.missing(from: matchup, in: event)
    }

    private func match(_ matchup: Matchup) -> [Fact] {
        let outcomes = store.outcomes(for: golfer.id, in: event)
        func holes(_ outcome: Scoring.HoleOutcome) -> String { "\(outcomes.count { $0 == outcome })" }
        let points = line(matchup).map { Scoring.pointsLabel($0.homePlayerID == golfer.id ? $0.homePoints : $0.awayPoints) }
        return [Fact(name: "Holes won", value: holes(.won)), Fact(name: "Holes lost", value: holes(.lost)), Fact(name: "Holes tied", value: holes(.tied)),
                Fact(name: "Points for the team", value: points ?? "Waiting")]
    }

    private var tally: [Fact] {
        let strokes = store.card(event: event, playerID: golfer.id).strokes.compactMap { $0 }
        let count = Scoring.tally(strokes, pars: event.holes(for: golfer).map(\.par))
        return [Fact(name: "Birdies or better", value: "\(count.under)"), Fact(name: "Pars", value: "\(count.par)"),
                Fact(name: "Bogeys", value: "\(count.bogey)"), Fact(name: "Double bogeys or more", value: "\(count.more)")]
    }
}

/// A team's season so far, one week at a time.
struct TeamSeasonSheet: View {
    let team: Team
    @Environment(LeagueStore.self) private var store

    var body: some View {
        SheetPage(title: team.name) {
            if let row = store.standings.first(where: { $0.team.id == team.id }) {
                StandingBanner(place: row.place, placeTitle: row.placeTitle, title: "\(Scoring.pointsLabel(row.points)) \(row.points > 0 && row.points <= 1 ? "point" : "points"), \(row.record)")
            }
            ListCard(title: "Every Week", items: store.weeks(through: store.currentWeek)) { week in
                if let matchup = store.matchup(of: team, in: week) { weekRow(week, matchup) }
            }
        }
    }

    private func weekRow(_ week: Event, _ matchup: Matchup) -> some View {
        let isHome = matchup.home.id == team.id
        let result = store.result(of: matchup, in: week), board = store.leaderboard(week)
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(week.name.uppercased()) \u{2022} \(week.date.formatted(.dateTime.month().day()))").font(.caption).foregroundStyle(.softText)
            HStack(alignment: .firstTextBaseline) {
                Text("vs. \(isHome ? matchup.away.name : matchup.home.name)").font(.body2Bold)
                Spacer()
                if let result {
                    let ours = isHome ? result.homePoints : result.awayPoints, theirs = isHome ? result.awayPoints : result.homePoints
                    Text("\(ours > theirs ? "Won" : ours < theirs ? "Lost" : "Tied") \(Scoring.pointsLabel(ours)) to \(Scoring.pointsLabel(theirs))").font(.body2Bold)
                }
            }
            if result == nil { Text(store.missing(from: matchup, in: week)) }
            ForEach(store.golfers(of: team, in: week), id: \.self) { id in
                if let row = board.first(where: { $0.playerID == id }) {
                    HStack {
                        Text(store.player(id).name + (store.isSubstitute(id, in: week) ? " (substitute)" : ""))
                        Spacer()
                        Text("\(row.gross) strokes, \(row.net) net").foregroundStyle(.softText)
                    }
                    .font(.caption)
                    if let adjustment = store.adjustment(of: id, in: week) { Text(adjustment).font(.captionMedium) }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// A postponed match: what happened and what to do about it.
struct MakeupSheet: View {
    let match: PostponedMatch
    let onContact: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        SheetPage(title: "Schedule Makeup") {
            if let (_, event, matchup) = store.postponed.first(where: { $0.match.id == match.id }) {
                StatusBadge(title: "Reschedule", kind: .warning)
                Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.heading3).accessibilityAddTraits(.isHeader)
                Text(match.reason)
                ListCard(title: "The Match", items: [
                    Fact(name: "First planned for", value: "\(event.name), \(event.date.formatted(.dateTime.month().day()))"),
                    Fact(name: "Holes", value: event.holesLabel),
                    Fact(name: "New day", value: "Not picked yet"),
                ] + matchup.pairings.enumerated().map { index, pair in
                    Fact(name: index == 0 ? "A players" : "B players", value: "\(store.player(pair.home).firstName) and \(store.player(pair.away).firstName)")
                }) { FactRow(fact: $0) }
                Text("The two teams agree on a new day, then tell \(store.league.director), the league director. Neither team gets points until the match is played.")
                if matchup.playerIDs.contains(store.currentUserID) {
                    Button("Message \(store.league.director)", action: onContact).buttonStyle(BigButtonStyle())
                }
            }
        }
    }
}

/// Only what this league does its own way. Everything else is in the Rules of Golf.
struct LeagueRulesSheet: View {
    private static let rulesOfGolf = URL(string: "https://www.usga.org/rules-hub.html")!

    var body: some View {
        SheetPage(title: "League Rules") {
            Label("Sample rules. Your league director will add the real ones.", systemImage: "info.circle.fill").font(.captionMedium)
            ListCard(title: "Local Rules", items: SampleData.localRules) { rule in
                VStack(alignment: .leading, spacing: 4) {
                    Text(rule.title).font(.body2Bold)
                    Text(rule.text)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
            Text("For everything else, play by the USGA Rules of Golf.")
            Link(destination: Self.rulesOfGolf) {
                Label("USGA Rules of Golf", systemImage: "arrow.up.right.square").font(.body2Bold).underline()
                    .foregroundStyle(Color.brandGreen)
                    .frame(maxWidth: .infinity, minHeight: 60).contentShape(.rect)
            }
        }
    }
}

/// Starts a message to whoever runs the league or tournament.
struct ContactLeagueSheet: View {
    let title: String
    let director: String
    /// "league director" or "tournament director".
    let role: String
    let way: String
    let topics: [ContactTopic]
    /// The week or tournament on screen.
    let eventName: String
    @State private var topic: ContactTopic?
    @State private var message = ""
    /// What the app filled in, so words the golfer typed are never replaced.
    @State private var filledIn = ""
    @State private var isSent = false
    @State private var cursor: TextSelection?
    @FocusState private var isTyping: Bool
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(league: League, topic: ContactTopic?, week: Event) {
        self.init(title: "Contact League", director: league.director, role: "league director", way: league.contact.title,
                  topics: ContactTopic.allCases, eventName: week.name, topic: topic)
    }

    init(tournament: Event) {
        self.init(title: "Contact Director", director: tournament.director?.name ?? "", role: "tournament director", way: ContactMethod.text.title,
                  topics: ContactTopic.allCases.filter { $0 != .makeup }, eventName: tournament.name, topic: nil)
    }

    private init(title: String, director: String, role: String, way: String, topics: [ContactTopic], eventName: String, topic: ContactTopic?) {
        self.title = title
        self.director = director
        self.role = role
        self.way = way
        self.topics = topics
        self.eventName = eventName
        _topic = State(initialValue: topic)
    }

    var body: some View {
        SheetPage(title: title) {
            if isSent {
                Label("Your message is ready", systemImage: "checkmark.circle.fill").font(.heading3)
                Text("The finished app will send it to \(director) by \(way). This is a demo, so nothing was sent.")
                Text(message).textSelection(.enabled).card()
                Button("Done") { dismiss() }.buttonStyle(BigButtonStyle())
            } else {
                Text("Your message goes to \(director), the \(role), by \(way).")
                Text("What is it about?").font(.body2Bold).accessibilityAddTraits(.isHeader)
                ChoicePicker(options: topics.map { (Optional($0), $0.rawValue) }, selection: $topic, columns: 1)
                if topic != nil {
                    Text("Your message").font(.body2Bold).accessibilityAddTraits(.isHeader)
                    TextField("Your message", text: $message, selection: $cursor, axis: .vertical)
                        .lineLimit(5...)
                        .padding(.vertical, 14)
                        .focused($isTyping)
                        .inputSurface()
                    Button("Send") { isTyping = false; isSent = true }
                        .buttonStyle(BigButtonStyle())
                        .disabled(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onChange(of: topic, initial: true) {
            guard let topic, message == filledIn else { return }
            cursor = nil // it pointed into the old words
            filledIn = topic.message(to: String(director.prefix { $0 != " " }), from: store.me.name, week: eventName)
            message = filledIn
        }
        .onChange(of: isTyping) {
            // Carry on from the words already there. The first tap would otherwise put the cursor before them.
            if isTyping { Task { cursor = TextSelection(insertionPoint: message.endIndex) } }
        }
    }
}
