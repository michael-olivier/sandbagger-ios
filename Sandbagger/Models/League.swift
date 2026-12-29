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

    var spotsLabel: String { openSpots == 1 ? "1 open spot" : "\(openSpots) open spots" }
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
