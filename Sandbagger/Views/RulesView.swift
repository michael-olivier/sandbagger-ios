import SwiftUI

/// Placeholder wording. League directors will supply the real rules.
struct RulesList: View {
    let event: Event

    private struct Topic: Identifiable {
        let title: String
        let lines: [String]
        var id: String { title }
    }

    private static let keepingScore = Topic(title: "Keeping score", lines: [
        "Count every swing at the ball, plus any penalty strokes.",
        "Each hole starts at par. Tap + or \u{2212} to match what you made.",
        "After the last hole, check your card and submit it.",
    ])
    private static let leagueDots = Topic(title: "What the circles mean", lines: [
        "The row under each golfer's name has one circle for every hole.",
        "Green check: won the hole. Red X: lost the hole. Gray dash: tied. Solid gray: being played.",
        "Handicap strokes are already counted.",
        "The highest score you can enter on a hole is double par.",
    ])
    private static let scorecard = Topic(title: "Reading the scorecard", lines: [
        "Green: that golfer won the hole.",
        "Circle: 1 under par. Two circles: 2 or more under.",
        "Square: 1 over par. Two squares: 2 or more over.",
        "A small dot under a score: that golfer gets a handicap stroke there.",
        "A star (*): the league director changed that score. The reason is below the card.",
        "HCP ranks the holes from hardest (1) to easiest (18). M and F are men's and women's par.",
    ])
    private static let matchPlay = Topic(title: "How match play works", lines: [
        "Each team has an A player and a B player. The A players play each other, and so do the B players.",
        "The lower score on a hole wins that hole. The score on every other hole doesn't matter.",
        "Whoever wins more holes wins the match and 1 point.",
        "The team that wins more holes in all, adding both golfers together, gets 1 more point.",
        "If either one is tied, each side gets half a point.",
        "If a golfer can't play, the league director can name a substitute, who uses their own handicap. The points still go to the team.",
    ])
    private static let corrections = Topic(title: "If a submitted score is wrong", lines: [
        "Tell your league director. Only a director can change a score after it's submitted.",
        "Both teams are told who changed it, what changed and why.",
        "Everyone in the league sees that the match was adjusted, with the score before and after.",
    ])
    private static let handicapStrokes = Topic(title: "How handicap strokes work", lines: [
        "The golfer with the higher handicap gets strokes from their opponent.",
        "For 9 holes, it is about half the difference between their handicaps. With 12.1 and 8.3, the 12.1 golfer gets 2 strokes.",
        "The strokes go on the hardest holes. Every course ranks its holes from hardest to easiest, called the stroke index.",
        "On a stroke hole, 1 is taken off that golfer's score. A 5 counts as a 4.",
        "A small green dot beside a name is one handicap stroke. More than 5 show as one dot and a number.",
        "While you score, the dot shows only on the holes where that golfer gets a stroke.",
    ])
    private static let netTotals = Topic(title: "How league points work", lines: [
        "You play 9 holes against one golfer from the other team.",
        "Lower net score wins 1 point. Net means your strokes minus your handicap strokes.",
        "The team with the lower net total wins 1 more point.",
        "If a score is tied, each side gets half a point.",
    ])
    private static let netTournament = Topic(title: "How the tournament works", lines: [
        "Everyone plays 18 holes and keeps their own score.",
        "Your net score is your strokes minus your handicap strokes. With 90 strokes and 12 handicap strokes, your net score is 78.",
        "The lowest net score wins. Equal scores share a place.",
    ])
    private static let bestBall = Topic(title: "How the fundraiser works", lines: [
        "You play in a team of four. Everyone plays their own ball for 18 holes.",
        "On each hole, only the team's lowest score counts. That is called best ball.",
        "Handicaps aren't used, so anyone can play, even without one.",
        "The team with the lowest total wins. Equal totals share a place.",
        "One person can keep score for the whole team.",
        "On the scorecard, green is the score that counted.",
    ])
    private static let handicap = Topic(title: "What is a handicap?", lines: [
        "It is a number that lets golfers of different skill play a fair match.",
        "A higher handicap gets more strokes taken off its score.",
        "Tap Search to see anyone's handicap and how often they play.",
    ])

    private var topics: [Topic] {
        switch event.kind {
        case .league where event.format == .matchPlay:
            [Self.matchPlay, Self.handicapStrokes, Self.keepingScore, Self.corrections, Self.leagueDots, Self.scorecard, Self.handicap]
        case .league: [Self.keepingScore, Self.corrections, Self.leagueDots, Self.scorecard, Self.netTotals, Self.handicap]
        case .tournament where event.isTeamTournament: [Self.bestBall, Self.keepingScore]
        case .tournament: [Self.netTournament, Self.keepingScore, Self.handicap]
        case .casual: (event.game.map { [Topic(title: $0.title, lines: $0.rules)] } ?? []) + [Self.keepingScore]
        }
    }

    var body: some View {
        ForEach(topics) { topic in
            VStack(alignment: .leading, spacing: 10) {
                Text(topic.title).font(.heading3)
                ForEach(topic.lines, id: \.self) { Text($0).font(.body1) }
            }
            .card()
        }
    }
}

/// All the rules in one place, opened from the scoring screen or an event's page.
struct RulesSheet: View {
    let event: Event
    var title = "Rules"
    /// Starts with who gets handicap strokes in this match.
    var matchup: Matchup?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Page {
                if let matchup, event.format == .matchPlay { StrokeNotes(event: event, matchup: matchup) }
                RulesList(event: event)
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.body2Bold)
                }
            }
        }
    }
}
