import Foundation

/// Made-up league used until there is a real backend.
enum SampleData {
    static let currentUserID = "p0"

    private static let roster: [(team: String, players: [String])] = [
        ("Aces", ["Michael Olivier", "Sarah Chen"]),
        ("Birdie Hunters", ["Tom Bradley", "Anna Reyes"]),
        ("Pin Seekers", ["James Park", "Lisa Morgan"]),
        ("Green Jackets", ["Dave Wilson", "Kate Nguyen"]),
        ("Fairway Finders", ["Carlos Rivera", "Megan Brooks"]),
        ("Mulligan Crew", ["Brian Stone", "Kelly Watts"]),
        ("Cart Path Only", ["Sean Walsh", "Erin Doyle"]),
        ("Tin Cup", ["Cole Bennett", "Sienna Flores"]),
    ]

    static let handicapIndexes = [
        4.1, 12.4, 8.1, 15.2, 6.8, 18.3, 11.0, 22.5, 9.4, 14.0, 16.7, 25.1, 7.7, 19.6, 13.2, 28.4,
    ]

    static let players: [Player] = roster.flatMap(\.players).enumerated().map {
        Player(id: "p\($0.offset)", name: $0.element, ghinNumber: "101270\(10 + $0.offset)")
    }

    static let teams: [Team] = roster.enumerated().map {
        Team(id: "t\($0.offset)", name: $0.element.team,
             playerIDs: ["p\($0.offset * 2)", "p\($0.offset * 2 + 1)"])
    }

    static let course = Course(
        name: "Oakmont Valley GC", tee: "Blue", rating: 71.2, slope: 132,
        holes: [4, 5, 4, 3, 4, 4, 3, 5, 4, 4, 3, 5, 4, 4, 3, 4, 5, 4].enumerated().map {
            Hole(number: $0.offset + 1, par: $0.element)
        })

    /// Weeks 1 to 3 are finished. Week 4 is the one to score.
    static let leagueWeeks: [Event] = [
        [(0, 1), (2, 3), (4, 5), (6, 7)],
        [(0, 2), (1, 3), (4, 6), (5, 7)],
        [(0, 3), (1, 2), (4, 7), (5, 6)],
        [(0, 4), (1, 5), (2, 6), (3, 7)],
    ].enumerated().map { offset, pairs in
        let week = offset + 1
        return Event(
            id: "week\(week)", name: "Week \(week)", kind: .league(week: week),
            date: day((week - 4) * 7), course: course, holeCount: 9,
            playerIDs: players.map(\.id),
            matchups: pairs.map { Matchup(id: "w\(week)-\($0.0)-\($0.1)", home: teams[$0.0], away: teams[$0.1]) })
    }

    static let tournament = Event(
        id: "classic", name: "Sandbagger Classic", kind: .tournament,
        date: day(0), course: course, holeCount: 18, playerIDs: players.map(\.id))

    static let events = leagueWeeks + [tournament]

    /// Everyone's finished cards, except the ones left for you to enter.
    static let submittedCards: [Scorecard] = events.flatMap { event in
        event.playerIDs.filter { !isOpen(event, $0) }.map { card(event, $0) }
    }

    /// Week 4: your match is open and one other match is missing a card.
    private static func isOpen(_ event: Event, _ playerID: String) -> Bool {
        switch event.id {
        case "week4": ["p0", "p1", "p8", "p9", "p11"].contains(playerID)
        case "classic": playerID == currentUserID
        default: false
        }
    }

    private static func card(_ event: Event, _ playerID: String) -> Scorecard {
        let seat = players.firstIndex { $0.id == playerID } ?? 0
        let eventNumber = events.firstIndex(of: event) ?? 0
        // A small repeatable number generator, so sample scores never change between launches.
        var state = UInt64(seat * 31 + eventNumber * 101 + 7)
        func next(_ limit: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(limit))
        }
        let handicap = Scoring.courseHandicap(
            index: handicapIndexes[seat], course: event.course, holeCount: event.holeCount)
        var strokes = event.holes.map(\.par)
        for _ in 0..<max(0, handicap + next(7) - 2) { strokes[next(strokes.count)] += 1 }

        var card = Scorecard(eventID: event.id, playerID: playerID, holeCount: event.holeCount)
        card.strokes = strokes
        card.submittedAt = event.date
        return card
    }

    private static func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: Calendar.current.startOfDay(for: .now)) ?? .now
    }
}
