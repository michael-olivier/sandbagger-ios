import Foundation

/// What a group of friends is playing for. Everyone's strokes are kept whichever game is chosen.
enum Game: String, Codable, CaseIterable, Identifiable, Sendable {
    case strokePlay, matchPlay, wolf, skins, bingoBangoBongo, sixSixSix

    static let otherGames: [Game] = [.wolf, .skins, .bingoBangoBongo, .sixSixSix]

    var id: Self { self }

    var title: String {
        switch self {
        case .strokePlay: "Stroke Play"
        case .matchPlay: "Match Play"
        case .wolf: "Wolf"
        case .skins: "Skins"
        case .bingoBangoBongo: "Bingo Bango Bongo"
        case .sixSixSix: "Six-Six-Six"
        }
    }

    var summary: String {
        switch self {
        case .strokePlay: "Fewest total strokes wins"
        case .matchPlay: "Win the most holes"
        case .wolf: "Pick a partner or go it alone"
        case .skins: "Win a hole outright to win a skin"
        case .bingoBangoBongo: "Three points up for grabs on every hole"
        case .sixSixSix: "New partner every six holes"
        }
    }

    /// Placeholder wording. House rules vary, so these cover only the basics.
    var rules: [String] {
        switch self {
        case .strokePlay: [
            "Count every stroke on every hole.",
            "The fewest total strokes wins.",
        ]
        case .matchPlay: [
            "The lowest score on a hole wins that hole. A tie means nobody wins it.",
            "Whoever wins the most holes wins the match.",
            "With four players, play two against two and use each team's best score.",
        ]
        case .wolf: [
            "Players take turns being the Wolf, one hole at a time.",
            "After each tee shot, the Wolf can choose that player as a partner, or play alone against everyone.",
            "The side with the lowest score wins the hole. Going alone is worth more.",
        ]
        case .skins: [
            "Each hole is worth one skin.",
            "The lowest score wins it, but only if nobody ties.",
            "If there is a tie, the skin carries over to the next hole.",
        ]
        case .bingoBangoBongo: [
            "Bingo: 1 point for the first ball on the green.",
            "Bango: 1 point for the ball closest to the hole once everyone is on the green.",
            "Bongo: 1 point for the first ball in the hole.",
            "The player farthest from the hole always goes first.",
        ]
        case .sixSixSix: [
            "Play two against two, and change partners every six holes.",
            "By the end, everyone has been partners with everyone else.",
            "Each six holes is its own match.",
        ]
        }
    }

    /// What the group still has to do by hand, until the app works out each game.
    var trackingNote: String? {
        switch self {
        case .strokePlay: nil
        case .wolf, .bingoBangoBongo: "For now, keep track of \(title) points yourselves."
        case .matchPlay, .skins, .sixSixSix: "For now, use everyone's hole scores to work out who won."
        }
    }

    private var playerCounts: [Int] {
        switch self {
        case .strokePlay, .skins, .bingoBangoBongo: [2, 3, 4]
        case .matchPlay: [2, 4]
        case .wolf, .sixSixSix: [4]
        }
    }

    /// Why this game can't be played with this group, or `nil` when it can.
    func unavailableReason(players: Int, holes: Int) -> String? {
        if !playerCounts.contains(players) {
            let needed = playerCounts == [2, 3, 4] ? "at least 2"
                : playerCounts.map(String.init).joined(separator: " or ")
            return "Needs \(needed) players"
        }
        if self == .sixSixSix, holes != 18 { return "Needs 18 holes" }
        return nil
    }
}
