import Foundation

/// Which par and hole handicaps a golfer plays by. Courses print both on the scorecard.
enum Tees: String, Codable, Sendable {
    case mens, womens

    /// As printed on a scorecard.
    var letter: String { self == .mens ? "M" : "F" }
}

struct Hole: Hashable, Sendable {
    let number: Int
    let par: Int
    /// How hard the hole plays on this course: 1 is the hardest, 18 the easiest.
    let strokeIndex: Int
    let womensPar: Int
    let womensStrokeIndex: Int

    /// The same hole with the par and stroke index for these tees.
    func played(from tees: Tees) -> Hole {
        guard tees == .womens else { return self }
        return Hole(number: number, par: womensPar, strokeIndex: womensStrokeIndex,
                    womensPar: womensPar, womensStrokeIndex: womensStrokeIndex)
    }
}

struct Course: Hashable, Sendable {
    let name: String
    let city: String
    let state: String
    let latitude: Double
    let longitude: Double
    let tee: String
    let rating: Double
    let slope: Double
    let holes: [Hole]

    var par: Int { holes.reduce(0) { $0 + $1.par } }
}

struct Team: Identifiable, Hashable, Codable, Sendable {
    let id: String
    var name: String
    /// The A player first, then the B player.
    var playerIDs: [String]
}

struct Player: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let ghinNumber: String
    /// `nil` in rounds saved before this existed, and for guests. They play men's par.
    var chosenTees: Tees?

    var tees: Tees { chosenTees ?? .mens }

    /// Someone outside the league, added by name to a casual round.
    static func guest(named name: String) -> Player {
        Player(id: "guest-\(UUID().uuidString)", name: name, ghinNumber: "")
    }

    var firstName: String { String(name.split(separator: " ").first ?? "") }
    var initials: String { name.split(separator: " ").compactMap(\.first).map(String.init).joined() }
}

/// Two teams facing each other in one league week.
struct Matchup: Identifiable, Hashable, Sendable {
    let id: String
    var home: Team
    var away: Team

    /// The two A players face each other, and so do the two B players.
    var pairings: [(home: String, away: String)] {
        zip(home.playerIDs, away.playerIDs).map { (home: $0, away: $1) }
    }
    var playerIDs: [String] { home.playerIDs + away.playerIDs }

    /// "A" or "B".
    func seat(of playerID: String) -> String? {
        for team in [home, away] {
            if let seat = team.playerIDs.firstIndex(of: playerID), seat < 2 { return ["A", "B"][seat] }
        }
        return nil
    }

    func opponent(of playerID: String) -> String? {
        for pair in pairings {
            if pair.home == playerID { return pair.away }
            if pair.away == playerID { return pair.home }
        }
        return nil
    }
}

/// How a league's matches are won. Every league picks its own.
enum LeagueFormat: Hashable, Sendable {
    /// Hole by hole, with handicap strokes on the hardest holes.
    case matchPlay
    /// Total strokes minus handicap.
    case netTotals

    var title: String {
        switch self {
        case .matchPlay: "Match Play"
        case .netTotals: "Net Stroke Play"
        }
    }

    var pointsSummary: String {
        switch self {
        case .matchPlay: "1 for each golfer who wins more holes than their opponent, and 1 for the team that wins more holes in all."
        case .netTotals: "1 for each head-to-head win and 1 for the lower team total."
        }
    }
}

/// How a tournament is won. A true tournament evens things out with handicaps. A fundraiser is team play that anyone can join.
enum TournamentFormat: Hashable, Sendable {
    /// Everyone for themselves: strokes minus handicap.
    case net
    /// Teams, no handicaps: only the team's lowest score on each hole counts.
    case bestBall

    var title: String { self == .net ? "Net score" : "Team best ball" }
    var summary: String { self == .net ? "Net score with handicaps" : "Fundraiser, team best ball" }
}

/// Something golfers play in: a league week, a tournament or a casual round.
struct Event: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case league(week: Int)
        case tournament
        case casual
    }

    let id: String
    let name: String
    let kind: Kind
    let date: Date
    let course: Course
    let holeCount: Int
    var playerIDs: [String]
    var matchups: [Matchup] = []
    /// League weeks only.
    var format = LeagueFormat.matchPlay
    /// Tournaments only.
    var tournamentFormat = TournamentFormat.net
    /// Only in team tournaments.
    var teams: [Team] = []
    /// Who runs the tournament.
    var director: Player?
    /// Whole dollars for each golfer.
    var entryFee = 0
    /// What a fundraiser raises money for.
    var cause: String?
    /// Set only for casual rounds with friends.
    var game: Game?
    var isBackNine = false
    /// The extra contest that week, such as closest to the pin.
    var sideGame: String?

    var holes: [Hole] { Array(isBackNine ? course.holes.suffix(holeCount) : course.holes.prefix(holeCount)) }
    /// Scores can be entered from the day of the round onward.
    var isOpenForScoring: Bool { Calendar.current.startOfDay(for: date) <= .now }
    func holes(for player: Player) -> [Hole] { holes.map { $0.played(from: player.tees) } }
    func par(for player: Player) -> Int { holes(for: player).reduce(0) { $0 + $1.par } }

    func team(of playerID: String) -> Team? { teams.first { $0.playerIDs.contains(playerID) } }
    var isTeamTournament: Bool { kind == .tournament && tournamentFormat == .bestBall }

    func matchup(for playerID: String) -> Matchup? {
        matchups.first { $0.playerIDs.contains(playerID) }
    }
}

/// A round with friends, saved on this phone.
struct CasualRound: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let date: Date
    let courseName: String
    let holeCount: Int
    let players: [Player]
    /// `nil` when playing alone.
    var game: Game?
}

/// Who is being scored, and in which event.
struct ScoringSession: Hashable, Sendable {
    let event: Event
    let playerIDs: [String]
}

/// Where the golfer stands with an event, which decides what the main button says.
enum PlayStatus: Hashable, Sendable {
    /// Nobody has a saved hole yet. Lists whose cards are still needed.
    case ready(playerIDs: [String])
    /// `nextHole` is `nil` when every hole is saved and only the review is left.
    case underway(ScoringSession, nextHole: Int?)
    case done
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

extension Event {
    /// The same event with substitutes in the absent golfers' places, by player ID.
    func substituting(_ substitutes: [String: String]) -> Event {
        guard !substitutes.isEmpty else { return self }
        func swap(_ ids: [String]) -> [String] { ids.map { substitutes[$0] ?? $0 } }
        var event = self
        event.playerIDs = swap(playerIDs)
        for i in event.matchups.indices {
            event.matchups[i].home.playerIDs = swap(matchups[i].home.playerIDs)
            event.matchups[i].away.playerIDs = swap(matchups[i].away.playerIDs)
        }
        return event
    }
}
