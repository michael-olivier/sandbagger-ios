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

/// What a golfer has done about joining a league, saved on this phone.
struct LeagueMembership: Codable, Hashable, Sendable {
    var isConnected = false
    var requestedLeagueIDs: Set<String> = []
}
