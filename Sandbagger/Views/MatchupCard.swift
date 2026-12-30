import SwiftUI

/// This golfer's match from first tee to final result: how it stands, who plays whom, and what to do next.
struct MatchupCard: View {
    let event: Event
    let matchup: Matchup
    let onPlay: () -> Void
    @Environment(LeagueStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isShowingScorecard = false

    /// Large text needs the full width, so opponents go one above the other.
    private var isStacked: Bool { typeSize >= .xxLarge }

    var body: some View {
        let status = store.status(of: event)
        VStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                topLine(status)
                VStack(spacing: 4) {
                    Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.heading3).accessibilityAddTraits(.isHeader)
                    if let note = note(status) { Text(note).font(.caption).foregroundStyle(.softText) }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                if let lead = store.holesUp(in: matchup, event: event) { standing(lead, isFinal: status == .done) }
                ForEach(Array(matchup.pairings.enumerated()), id: \.offset) { index, pair in
                    if isStacked {
                        if index > 0 { Divider() }
                        golfer(pair.home)
                        Text("plays").font(.caption).foregroundStyle(.softText)
                        golfer(pair.away)
                    } else {
                        HStack(spacing: 8) {
                            golfer(pair.home)
                            Spacer(minLength: 0)
                            golfer(pair.away, isOnRight: true)
                        }
                    }
                }
            }
            VStack(spacing: 12) {
                if status != .done { EventAction(event: event, onPlay: onPlay) }
                if hasScores {
                    Button("View Scorecard") { isShowingScorecard = true }.buttonStyle(BigButtonStyle(isPrimary: status == .done))
                }
            }
        }
        .padding(24)
        .cardSurface()
        .sheet(isPresented: $isShowingScorecard) { LeagueScorecard(event: event, playerID: matchup.playerIDs[0]) }
    }

    private var hasScores: Bool {
        matchup.playerIDs.contains { store.card(event: event, playerID: $0).strokes.contains { $0 != nil } }
    }

    // MARK: How it stands

    private func topLine(_ status: PlayStatus) -> some View {
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
        return layout {
            switch status {
            case .ready(let open) where !open.contains(store.currentUserID): StatusBadge(title: "Waiting for scores", kind: .neutral)
            case .ready: StatusBadge(title: "Not started", kind: .neutral)
            case .underway: StatusBadge(title: "Live", kind: .success)
            case .done: StatusBadge(title: "Complete", kind: .info)
            }
            if !isStacked { Spacer(minLength: 8) }
            Text(place(status)).font(.caption).foregroundStyle(Color.brandGreen)
        }
        .accessibilityElement(children: .combine)
    }

    /// The hole being played, or when the match is.
    private func place(_ status: PlayStatus) -> String {
        let day = event.date.formatted(.dateTime.weekday().month().day())
        switch status {
        case .underway(let session, let number):
            guard let index = event.holes.firstIndex(where: { $0.number == number }) else { return "Every hole is scored" }
            return "Hole \(event.holes[index].number) \u{2022} \(event.parLabel(index, for: session.playerIDs.map(store.player)))"
        case .ready: return "\(day) \u{2022} \(event.date.formatted(date: .omitted, time: .shortened))"
        case .done: return day
        }
    }

    private func note(_ status: PlayStatus) -> String? {
        if case .underway = status { return "You're keeping score" }
        guard let result = store.result(of: matchup, in: event) else { return nil }
        let home = result.homePoints, away = result.awayPoints
        if home == away { return "Tied, \(Scoring.pointsLabel(home)) points each" }
        return "\(home > away ? matchup.home.name : matchup.away.name) won, \(Scoring.pointsLabel(max(home, away))) points to \(Scoring.pointsLabel(min(home, away)))"
    }

    /// Holes up, on the side of the team that leads. The other team's side says LOST once the match is over.
    private func standing(_ lead: Int, isFinal: Bool) -> some View {
        let leader = lead > 0 ? matchup.home : matchup.away, trailer = lead > 0 ? matchup.away : matchup.home
        let up = ScoreBadge(title: "\(abs(lead))UP", kind: .success), lost = ScoreBadge(title: "LOST", kind: .error)
        return Group {
            if lead == 0 {
                ScoreBadge(title: "EVEN", kind: .neutral).frame(maxWidth: .infinity, alignment: isStacked ? .leading : .center)
            } else if isStacked {
                VStack(alignment: .leading, spacing: 8) {
                    HStack { up; Text(leader.name).font(.body2Bold) }
                    if isFinal { HStack { lost; Text(trailer.name).font(.body2Bold) } }
                }
            } else {
                HStack {
                    if lead > 0 { up } else if isFinal { lost }
                    Spacer()
                    if lead < 0 { up } else if isFinal { lost }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lead == 0
            ? "The teams are even"
            : "\(leader.name) \(isFinal ? "finished" : "are") \(abs(lead)) \(abs(lead) == 1 ? "hole" : "holes") up")
    }

    // MARK: Golfers

    private func golfer(_ id: String, isOnRight: Bool = false) -> some View {
        let player = store.player(id), isSubstitute = store.isSubstitute(id, in: event)
        let dots = event.format == .matchPlay
            ? StrokeDots(count: store.strokesReceived(by: id, in: event).reduce(0, +), name: player.firstName, isSmall: true) : nil
        let photo = Avatar(player: player).overlay(alignment: isOnRight ? .bottomLeading : .bottomTrailing) {
            if isSubstitute { Image("ScoreIcons/substitute").resizable().frame(width: 14, height: 14) }
        }
        return HStack(spacing: 8) {
            if !isOnRight { photo }
            VStack(alignment: isOnRight ? .trailing : .leading, spacing: 0) {
                HStack(spacing: 4) {
                    if isOnRight { dots }
                    Text(player.firstName).font(.body2Bold).foregroundStyle(Color.neutral900)
                    if !isOnRight { dots }
                }
                if let index = store.indexes[id] {
                    let handicap = index.formatted(.number.precision(.fractionLength(1)))
                    Text(isSubstitute ? "Substitute, \(handicap)" : "\(handicap) handicap").font(.caption).foregroundStyle(.softText)
                }
            }
            .lineLimit(isStacked ? nil : 1)
            .minimumScaleFactor(0.8)
            if isOnRight { photo }
        }
        .accessibilityElement(children: .combine)
    }
}

/// What a badge means, in Figma's status colors.
enum BadgeKind {
    case success, warning, error, info, neutral

    var colors: (text: Color, icon: Color, fill: Color) {
        switch self {
        case .success: (.successText, .successIcon, .successFill)
        case .warning: (.warningText, .warningIcon, .warningFill)
        case .error: (.errorText, .errorIcon, .errorFill)
        case .info: (.infoText, .infoIcon, .infoFill)
        case .neutral: (.quietText, .quietIcon, .quietFill)
        }
    }
}

/// Where an event stands, such as Live or Complete.
struct StatusBadge: View {
    let title: String
    let kind: BadgeKind

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(kind.colors.icon).frame(width: 8, height: 8)
            Text(title).font(.caption).foregroundStyle(kind.colors.text)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(kind.colors.fill, in: .capsule)
    }
}

/// How a team is doing: 1UP, LOST or EVEN.
struct ScoreBadge: View {
    let title: String
    let kind: BadgeKind

    var body: some View {
        Text(title).font(.captionMedium).foregroundStyle(kind.colors.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(kind.colors.fill, in: .rect(cornerRadius: 4))
    }
}
