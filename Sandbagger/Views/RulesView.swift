import SwiftUI

/// Placeholder wording. League directors will supply the real rules.
struct RulesView: View {
    private struct Topic: Identifiable {
        let title: String
        let lines: [String]
        var id: String { title }
    }

    private let topics = [
        Topic(title: "Keeping score", lines: [
            "Count every swing at the ball, plus any penalty strokes.",
            "Each hole starts at par. Tap + or \u{2212} to match what you made.",
            "After the last hole, check your card and submit it.",
        ]),
        Topic(title: "How league points work", lines: [
            "You play 9 holes against one golfer from the other team.",
            "Lower net score wins 1 point. Net means your strokes minus your handicap strokes.",
            "The team with the lower net total wins 1 more point.",
            "If a score is tied, nobody gets that point.",
        ]),
        Topic(title: "How the tournament works", lines: [
            "Everyone plays 18 holes on their own score.",
            "Net uses your handicap. Gross does not. The lowest score leads each list.",
        ]),
        Topic(title: "What is a handicap?", lines: [
            "It is a number that lets golfers of different skill play a fair match.",
            "A higher handicap gets more strokes taken off its score.",
            "Tap Players to see anyone's handicap and how often they play.",
        ]),
    ]

    var body: some View {
        NavigationStack {
            Page {
                ForEach(topics) { topic in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(topic.title).font(.title2.bold())
                        ForEach(topic.lines, id: \.self) { Text($0).font(.title3) }
                    }
                    .card()
                }
            }
            .navigationTitle("Rules")
        }
    }
}
