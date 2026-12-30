import SwiftUI

/// The nearest event: a picture of the course, the facts, and one button that always leads to the right place.
struct NextEventCard: View {
    let event: Event
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CoursePhoto(height: 212)
            VStack(alignment: .leading, spacing: 10) {
                Text(event.kindLabel).font(.body2Bold)
                Text(store.title(of: event)).font(.heading3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.timeAndDate)
                    Text(event.courseAndHoles)
                }
                .font(.body2)
                EventAction(event: event, isOnCard: true, onPlay: onPlay)
            }
            .foregroundStyle(.white)
            .padding(24)
            .background { TextShade() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { CardGradient() }
        .clipShape(.rect(cornerRadius: 24))
    }
}

/// A soft dark green behind the white text, so it can be read in bright sun. It starts partway up the photo, so it has no visible edge.
private struct TextShade: View {
    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [0, 0.08, 0.25, 0.42, 0.5].map { .primary900.opacity($0) }, startPoint: .top, endPoint: .bottom)
                .frame(height: 124)
            Color.primary900.opacity(0.5)
        }
        .padding(.top, -100) // Full strength where the text starts.
        .accessibilityHidden(true)
    }
}

/// STAND-IN picture, used for every course until there are real ones. It fades into the card behind it.
struct CoursePhoto: View {
    let height: CGFloat

    var body: some View {
        Color.clear
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .overlay { Image("CoursePhoto").resizable().scaledToFill() }
            .clipped()
            .mask { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom) }
            .accessibilityHidden(true)
    }
}

/// Start, resume or see the event, whichever fits right now.
struct EventAction: View {
    let event: Event
    /// The smaller white button on the large card.
    var isOnCard = false
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        switch store.status(of: event) {
        case .done:
            Label("All scores are in", systemImage: "checkmark.circle.fill").font(.body2Bold)
        case .underway(_, let hole):
            button(PlayStatus.resumeLabel(hole))
        case .ready(let open):
            if !event.isOpenForScoring {
                styled(NavigationLink(value: event) { Text("View Details") })
                    .accessibilityLabel("View Details, \(event.name)")
            } else if open.contains(store.currentUserID) {
                button("Start Round")
            } else {
                Label("Your score is in", systemImage: "checkmark.circle.fill").font(.body2Bold)
                button("Enter Other Scores")
            }
        }
    }

    private func button(_ title: String) -> some View {
        styled(Button(title, action: onPlay)).accessibilityLabel("\(title), \(event.name)")
    }

    @ViewBuilder private func styled(_ control: some View) -> some View {
        if isOnCard { control.buttonStyle(CardButtonStyle()) } else { control.buttonStyle(BigButtonStyle()) }
    }
}

/// A later event: the date on the left, then who, where and what.
struct EventRow: View {
    let event: Event
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: event) {
            // The largest text sizes need the full width, so the date moves on top.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                date
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.title(of: event)).font(.heading3)
                    Text(event.shortFacts).font(.caption).foregroundStyle(.softText)
                    avatars
                }
                .multilineTextAlignment(.leading)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .fixedSize(horizontal: false, vertical: true)
            .cardSurface(cornerRadius: 24)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            "\(event.name), \(store.title(of: event)), \(event.date.formatted(.dateTime.weekday(.wide).month(.wide).day())) at \(event.date.formatted(date: .omitted, time: .shortened)), \(event.shortFacts)")
    }

    private var date: some View {
        VStack(spacing: 0) {
            Text(event.date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(.body2)
            Text(event.date.formatted(.dateTime.day())).font(.heading1)
            Text(event.date.formatted(date: .omitted, time: .shortened)).font(.caption)
        }
        .padding(12)
        .frame(minWidth: 88, maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, maxHeight: .infinity)
        // Rounded only where it meets the edge of the card. The date is on top at the largest text sizes.
        .background(Color.brandLime, in: .rect(
            topLeadingRadius: 24,
            bottomLeadingRadius: typeSize.isAccessibilitySize ? 0 : 24,
            bottomTrailingRadius: 0,
            topTrailingRadius: typeSize.isAccessibilitySize ? 24 : 0))
    }

    private var avatars: some View {
        let ids = event.matchup(for: store.currentUserID)?.playerIDs
            ?? event.team(of: store.currentUserID)?.playerIDs
            ?? [store.currentUserID] + event.playerIDs.filter { $0 != store.currentUserID }
        return HStack(spacing: -3) {
            ForEach(ids.prefix(4), id: \.self) { id in
                Avatar(player: store.player(id)).overlay { Circle().stroke(.white, lineWidth: 2) }
            }
            if ids.count > 4 {
                Text("+\(ids.count - 4)").font(.body2Bold).foregroundStyle(.softText).padding(.leading, 14)
            }
        }
    }
}

/// Every event still to play, opened with View All.
struct UpcomingView: View {
    /// Opened by value like the events inside it. Mixing the two kinds of link stops the inner ones from opening.
    struct Link: Hashable {}

    @Environment(LeagueStore.self) private var store

    var body: some View {
        Page {
            ForEach(store.upcoming) { EventRow(event: $0) }
        }
        .navigationTitle("Upcoming")
    }
}

/// One event in full: when, where and who. The rules are one tap away.
struct EventDetailView: View {
    let event: Event
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store
    @State private var isShowingDetails = false

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 8) {
                Text(event.kindLabel).font(.body2Bold).foregroundStyle(.softText)
                Text(store.title(of: event)).font(.heading2)
                Text(event.timeAndDate)
                Text(event.courseAndHoles)
                if event.holeCount == 9 { Text(event.holesLabel) }
                if event.kind == .tournament { Text(event.tournamentFormat.title) }
                if let cause = event.cause { Text("Raises money for \(cause.lowercased())") }
                if let game = event.sideGame { Text(game) }
            }
            .font(.body1)
            if event.isOpenForScoring {
                EventAction(event: event, onPlay: onPlay)
            } else {
                Label("You can enter scores on the day of the round.", systemImage: "info.circle.fill").font(.body2Bold)
            }
            if let matchup = event.matchup(for: store.currentUserID) {
                ForEach([matchup.home, matchup.away]) { group($0.name, $0.playerIDs, matchup: matchup) }
            } else if event.isTeamTournament {
                ForEach(event.teams) { group($0.name, $0.playerIDs) }
            } else {
                group("Players", event.playerIDs)
            }
            Button("View Details") { isShowingDetails = true }
                .buttonStyle(BigButtonStyle(isPrimary: false))
        }
        .navigationTitle(event.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isShowingDetails) {
            RulesSheet(event: event, title: "Details", matchup: event.matchup(for: store.currentUserID))
        }
    }

    private func group(_ title: String, _ playerIDs: [String], matchup: Matchup? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.heading3)
            ForEach(playerIDs, id: \.self) { id in
                HStack(spacing: 12) {
                    Avatar(player: store.player(id), size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(store.player(id).name).font(.body1)
                            if matchup != nil, event.format == .matchPlay {
                                StrokeDots(count: store.strokesReceived(by: id, in: event).reduce(0, +), name: store.player(id).firstName)
                            }
                        }
                        if let seat = matchup?.seat(of: id), let index = store.indexes[id] {
                            Text("\(seat) player, \(index.formatted(.number.precision(.fractionLength(1)))) handicap")
                                .font(.body2).foregroundStyle(.softText)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }
}

/// Who gets handicap strokes in a match, and on which holes.
struct StrokeNotes: View {
    let event: Event
    let matchup: Matchup
    @Environment(LeagueStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Handicap strokes").font(.heading3)
            ForEach(store.strokeNotes(for: matchup, in: event), id: \.self) { Text($0).font(.body1) }
        }
        .card()
    }
}

extension LeagueStore {
    /// "Aces vs. Fairway Finders" for a league match, or the event's own name.
    func title(of event: Event) -> String {
        if let matchup = event.matchup(for: currentUserID) {
            return "\(matchup.home.name) vs. \(matchup.away.name)"
        }
        guard event.kind == .casual else { return event.name }
        let others = event.playerIDs.filter { $0 != currentUserID }.map { player($0).firstName }
        return "With " + (others.isEmpty ? "just you" : others.formatted(.list(type: .and)))
    }
}

extension Event {
    var timeAndDate: String {
        "\(date.formatted(date: .omitted, time: .shortened)) • \(date.formatted(.dateTime.weekday(.wide).month().day()))"
    }
    var courseAndHoles: String { "\(course.name), \(holeCount) holes" }
    var holesLabel: String { holeCount == 9 ? (isBackNine ? "Back 9" : "Front 9") : "\(holeCount) holes" }
    /// "Par 4", or both when men's and women's par differ and the group plays both.
    func parLabel(_ hole: Int, for players: [Player]) -> String {
        let pars = [Tees.mens, .womens].filter { tees in players.contains { $0.tees == tees } }.map { (tees: $0, par: holes[hole].played(from: $0).par) }
        if Set(pars.map(\.par)).count <= 1 { return "Par \(pars.first?.par ?? holes[hole].par)" }
        return "Par " + pars.map { "\($0.par) (\($0.tees.letter))" }.joined(separator: ", ")
    }
    var shortFacts: String { "\(holesLabel) • \(sideGame ?? course.name)" }
}
