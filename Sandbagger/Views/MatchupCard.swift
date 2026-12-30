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
        VStack(alignment: .leading, spacing: 24) {
            topLine(status)
            VStack(spacing: 4) {
                Text("\(matchup.home.name) vs. \(matchup.away.name)").font(.heading3).accessibilityAddTraits(.isHeader)
                if let note = note(status) { Text(note).font(.caption).foregroundStyle(.softText) }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: isStacked ? 12 : 16) {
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
            buttons(status).padding(.vertical, -SmallButtonStyle.extraReach) // so 24 is measured from what shows
        }
        .padding(24)
        .cardSurface()
        .sheet(isPresented: $isShowingScorecard) { LeagueScorecard(event: event, playerID: matchup.playerIDs[0], showsResult: store.result(of: matchup, in: event) != nil) }
    }

    // MARK: What to do next

    private func buttons(_ status: PlayStatus) -> some View {
        let layout = isStacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 12))
        let play = playTitle(status)
        return layout {
            if let play {
                Button(play, action: onPlay).buttonStyle(SmallButtonStyle())
                    .disabled(!event.isOpenForScoring)
                    .accessibilityLabel("\(play), \(event.name)")
            }
            if hasScores {
                Button("View Scorecard") { isShowingScorecard = true }
                    .buttonStyle(SmallButtonStyle(isPrimary: play == nil, isWide: play == nil || isStacked))
            }
        }
    }

    /// `nil` when there is nothing left to enter.
    private func playTitle(_ status: PlayStatus) -> String? {
        switch status {
        case .done: nil
        case .underway(_, let hole): hole == nil ? "Review and Submit" : "Resume Scoring"
        case .ready(let open): open.contains(store.currentUserID) ? "Start Round" : "Enter Other Scores"
        }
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
        if !event.isOpenForScoring { return "You can enter scores on the day of the round" }
        guard let result = store.result(of: matchup, in: event) else { return nil }
        let home = result.homePoints, away = result.awayPoints
        if home == away { return "Tied, \(Scoring.pointsLabel(home)) points each" }
        return "\(home > away ? matchup.home.name : matchup.away.name) won, \(Scoring.pointsLabel(max(home, away))) points to \(Scoring.pointsLabel(min(home, away)))"
    }

    // MARK: Golfers

    private func golfer(_ id: String, isOnRight: Bool = false) -> some View {
        let player = store.player(id), isSubstitute = store.isSubstitute(id, in: event)
        let dots = event.format == .matchPlay
            ? StrokeDots(count: store.strokesReceived(by: id, in: event).reduce(0, +), name: player.firstName) : nil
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
