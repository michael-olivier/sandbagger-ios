import Foundation

struct Hole: Hashable, Sendable {
    let number: Int
    let par: Int
}

struct Course: Hashable, Sendable {
    let name: String
    let tee: String
    let rating: Double
    let slope: Double
    let holes: [Hole]

    var par: Int { holes.reduce(0) { $0 + $1.par } }
}

struct Team: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let playerIDs: [String]
}

struct Player: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let ghinNumber: String

    var firstName: String { String(name.split(separator: " ").first ?? "") }
    var initials: String { name.split(separator: " ").compactMap(\.first).map(String.init).joined() }
}

/// Two teams facing each other in one league week.
struct Matchup: Identifiable, Hashable, Sendable {
    let id: String
    let home: Team
    let away: Team

    /// Players in the order they face each other: home[0] plays away[0], and so on.
    var pairings: [(home: String, away: String)] {
        zip(home.playerIDs, away.playerIDs).map { (home: $0, away: $1) }
    }
    var playerIDs: [String] { home.playerIDs + away.playerIDs }
}

/// Something golfers play in: a league week or a tournament.
struct Event: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case league(week: Int)
        case tournament
    }

    let id: String
    let name: String
    let kind: Kind
    let date: Date
    let course: Course
    let holeCount: Int
    let playerIDs: [String]
    var matchups: [Matchup] = []

    var holes: [Hole] { Array(course.holes.prefix(holeCount)) }
    var par: Int { holes.reduce(0) { $0 + $1.par } }

    func matchup(for playerID: String) -> Matchup? {
        matchups.first { $0.playerIDs.contains(playerID) }
    }
}

struct Scorecard: Codable, Hashable, Sendable {
    let eventID: String
    let playerID: String
    /// One entry per hole. `nil` means the golfer has not saved that hole yet.
    var strokes: [Int?]
    var submittedAt: Date?

    init(eventID: String, playerID: String, holeCount: Int) {
        self.eventID = eventID
        self.playerID = playerID
        strokes = Array(repeating: nil, count: holeCount)
    }

    var isComplete: Bool { !strokes.isEmpty && !strokes.contains(nil) }
    var isSubmitted: Bool { submittedAt != nil }
    /// Total strokes, available only once every hole is saved.
    var gross: Int? { isComplete ? strokes.compactMap { $0 }.reduce(0, +) : nil }
}
