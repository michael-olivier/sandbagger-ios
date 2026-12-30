import Foundation

/// A league someone can connect to or ask to join.
struct League: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let director: String
    let course: Course
    let schedule: String
    let format: String
    let openSpots: Int
    /// How messages reach the director.
    var contact = ContactMethod.text

    var spotsLabel: String { openSpots == 1 ? "1 open spot" : "\(openSpots) open spots" }
}

/// How a league wants to hear from its golfers. Each league picks one.
enum ContactMethod: Hashable, Sendable {
    case text, email

    var title: String { self == .text ? "text message" : "email" }
}

/// What golfers write to their director about. Each starts the message for them.
enum ContactTopic: String, CaseIterable, Hashable, Sendable {
    case score = "Update a score"
    case conflict = "Report a conflict"
    case makeup = "Schedule a makeup"
    case other = "Something else"

    func message(to director: String, from golfer: String, week: String) -> String {
        let start = "Hi \(director), this is \(golfer)."
        return switch self {
        case .score: "\(start) A score needs to be updated.\n\(week)\nGolfer:\nHole:\nCorrect score:"
        case .conflict: "\(start) I have a conflict and can't play on "
        case .makeup: "\(start) Our match still has to be made up. We can play on "
        case .other: "\(start) "
        }
    }
}

/// A rule this league plays by, where it differs from the Rules of Golf or adds to them.
struct LocalRule: Identifiable, Hashable, Sendable {
    let title: String
    let text: String
    var id: String { title }
}

/// A league match that couldn't be played and needs a new day.
struct PostponedMatch: Identifiable, Hashable, Sendable {
    let eventID: String
    let matchupID: String
    let reason: String
    var id: String { matchupID }
}

enum LeagueCode {
    /// Ignores case, spaces and dashes, so a code works however it is typed.
    static func matches(_ typed: String, _ code: String) -> Bool { clean(typed) == clean(code) }
    private static func clean(_ text: String) -> String { text.uppercased().filter { $0.isLetter || $0.isNumber } }
}

/// What someone does in one league. The same person can have several, such as player and director.
enum LeagueRole: String, CaseIterable, Hashable, Sendable {
    case player, director

    var title: String { rawValue.capitalized }
}

/// Someone asking the director to let them into the league.
struct JoinRequest: Identifiable, Hashable, Sendable {
    enum Answer: String, Codable, Sendable { case added, declined }

    let id: String
    let name: String
    let handicap: Double
    let message: String
    var tees = Tees.mens

    var firstName: String { String(name.split(separator: " ").first ?? "") }
}

/// What a golfer has done about joining a league, saved on this phone.
struct LeagueMembership: Codable, Hashable, Sendable {
    var isConnected = false
    var requestedLeagueIDs: Set<String> = []
}
