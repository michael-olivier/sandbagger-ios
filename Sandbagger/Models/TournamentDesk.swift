import Foundation

/// Money recorded by a tournament director. Entries are never changed or erased: a refund or a mistake adds another one.
struct Payment: Identifiable, Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable { case payment, refund, mistake }
    enum Method: String, Codable, CaseIterable, Sendable {
        case cash, check, card
        var title: String { rawValue.capitalized }
    }

    let id: String
    let eventID: String
    let playerID: String
    let kind: Kind
    /// Whole dollars, always above zero.
    let amount: Int
    /// Only for money coming in.
    var method: Method?
    let directorID: String
    let date: Date

    /// What this does to the total collected.
    var change: Int { kind == .payment ? amount : -amount }

    var title: String {
        switch kind {
        case .payment: "Paid $\(amount)" + (method.map { " by \($0.rawValue)" } ?? "")
        case .refund: "Refunded $\(amount)"
        case .mistake: "Took back $\(amount), recorded by mistake"
        }
    }
}

/// Everything a tournament director has changed.
struct TournamentDesk: Codable, Sendable {
    /// Who is entered and on which team, once a director has changed it.
    struct Setup: Codable, Sendable {
        var playerIDs: [String]
        var teams: [Team]
    }
    /// Someone the director typed in, who isn't in Sandbagger yet.
    struct NewGolfer: Codable, Sendable {
        let player: Player
        /// Only net tournaments need one.
        let handicap: Double?
    }

    static let teamSize = 4

    /// By event ID.
    var setups: [String: Setup] = [:]
    /// Kept after they leave a tournament, so their payments still have a name.
    var newGolfers: [NewGolfer] = []
    /// Oldest first.
    var payments: [Payment] = []
}
