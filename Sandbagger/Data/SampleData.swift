import Foundation

/// Made-up league used until there is a real backend.
enum SampleData {
    /// The league everyone in the sample data plays in.
    static let league = League(
        id: "oakmont", name: "Sandbagger League", director: "Pat Morgan", course: course,
        schedule: "Weekly", format: "9 holes, match play, two-player teams", openSpots: 0)
    static let leagueCode = "GOLF26"

    /// PLACEHOLDER rules. The league director will supply the real ones.
    static let localRules: [LocalRule] = [
        ("Lost ball or out of bounds", "Drop where the ball was lost or went out, add 2 strokes and play on. You don't go back to hit again (stroke and distance)."),
        ("Most strokes on a hole", "Pick up once you reach double par. That is the highest score that counts."),
        ("Short putts", "A putt inside the length of the putter grip is good. Pick it up and add 1 stroke."),
        ("Moving the ball", "In the fairway you may lift, clean and place the ball within one club length, no closer to the hole."),
        ("Points", "Each match is worth 3 points: 1 for each golfer who wins more holes than their opponent, and 1 for the team that wins more holes in all. A tie is worth half a point each."),
        ("Can't play?", "Tell the league director, who can name a substitute. The points still go to your team."),
        ("Rain", "If the course closes, the match is postponed. The two teams agree on a new day."),
    ].map { LocalRule(title: $0.0, text: $0.1) }

    /// One match rained out in week 1, to show what a makeup looks like. It has no scores.
    static let postponed = [PostponedMatch(eventID: "week1", matchupID: "w1-0-1", reason: "Rain closed the course.")]

    /// Made-up leagues for golfers who are looking for one.
    static let localLeagues: [League] = [
        ("Lakewood Nine and Dine", "Chris Dunn", 1, "Tuesdays, 5:30 PM", "9 holes, two-player teams", 4),
        ("Aurora After Work", "Sam Ortiz", 2, "Wednesdays, 5:00 PM", "9 holes, play your own score", 6),
        ("Foothills Early Birds", "Lee Harmon", 3, "Fridays, 7:30 AM", "18 holes, ages 55 and up", 2),
        ("Prairie Wind New Golfers", "Robin Vance", 4, "Mondays, 6:00 PM", "9 holes, beginners welcome", 8),
        ("Boulder Bend Scramble", "Alex Kim", 5, "Thursdays, 5:15 PM", "9 holes, four-player teams", 1),
    ].map {
        League(id: $0.0, name: $0.0, director: $0.1, course: courses[$0.2], schedule: $0.3, format: $0.4, openSpots: $0.5)
    }

    /// The A player is listed first, then the B player.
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
        20.3, 17.5, // golfers outside the league
    ]

    static let players: [Player] = roster.flatMap(\.players).enumerated().map {
        // In this made-up league, every B player plays women's par.
        Player(id: "p\($0.offset)", name: $0.element, ghinNumber: "101270\(10 + $0.offset)",
               chosenTees: $0.offset % 2 == 1 ? .womens : .mens)
    }

    /// Golfers who are not in the league.
    static let outsiders = [
        Player(id: "p16", name: "Walt Hayes", ghinNumber: "10127026"),
        Player(id: "p17", name: "Jordan Ellis", ghinNumber: "10127027"),
    ]
    static let everyone = players + outsiders

    /// Runs the league but doesn't play, so there is no team, handicap or scorecard. Not part of `everyone`.
    static let director = Player(id: "p18", name: "Pat Morgan", ghinNumber: "")

    /// Runs tournaments, and isn't in the league or playing.
    static let tournamentDirector = Player(id: "p21", name: "Maria Santos", ghinNumber: "")

    /// Who runs which league, by player ID and then league ID. Playing in a league comes from its golfer list.
    static let directorsOf: [String: Set<String>] = [league.id: ["p0", "p18"]]

    /// On the golfer list, but hasn't connected in the app yet.
    static let notConnected: Set<String> = ["p7"]

    /// In the league without a team. They fill in when someone can't play.
    static let substitutes = [
        Player(id: "p19", name: "Dana Cole", ghinNumber: "", chosenTees: .womens),
        Player(id: "p20", name: "Ray Simmons", ghinNumber: ""),
    ]
    /// Everyone who could ever fill in, including people still asking to join.
    static let possibleSubstitutes = substitutes
        + joinRequests.map { Player(id: $0.id, name: $0.name, ghinNumber: "", chosenTees: $0.tees) }
    static let substituteIndexes: [String: Double] = ["p19": 10.5, "p20": 17.0]
        .merging(joinRequests.map { ($0.id, $0.handicap) }) { first, _ in first }

    static let joinRequests = [
        JoinRequest(id: "nina", name: "Nina Patel", handicap: 14.2, message: "I can play every week.", tees: .womens),
        JoinRequest(id: "greg", name: "Greg Holt", handicap: 21.6, message: "I played here two summers ago."),
    ]

    static let teams: [Team] = roster.enumerated().map {
        Team(id: "t\($0.offset)", name: $0.element.team,
             playerIDs: ["p\($0.offset * 2)", "p\($0.offset * 2 + 1)"])
    }

    static let course = courses[0]

    /// Made-up courses placed in real Colorado cities, so distances behave realistically.
    static let courses: [Course] = [
        ("Oakmont Valley GC", "Denver", 39.7190, -104.9560, 71.2, 132),
        ("Pinehurst Links", "Lakewood", 39.7047, -105.0814, 70.4, 128),
        ("Cottonwood Creek GC", "Aurora", 39.7294, -104.8319, 69.8, 124),
        ("Foothills Ridge GC", "Golden", 39.7555, -105.2211, 71.9, 135),
        ("Prairie Wind GC", "Broomfield", 39.9205, -105.0867, 70.1, 121),
        ("Boulder Bend GC", "Boulder", 40.0150, -105.2705, 70.8, 127),
        ("Longs View GC", "Longmont", 40.1672, -105.1019, 69.5, 119),
        ("Timber Hollow GC", "Castle Rock", 39.3722, -104.8561, 72.0, 136),
        ("Poudre River GC", "Fort Collins", 40.5853, -105.0844, 70.6, 125),
        ("Pikes Shadow GC", "Colorado Springs", 38.8339, -104.8214, 71.4, 130),
    ].map {
        Course(name: $0.0, city: $0.1, state: "CO", latitude: $0.2, longitude: $0.3,
               tee: "Blue", rating: $0.4, slope: $0.5, holes: holes)
    }

    /// As on most courses, the odd stroke indexes are on the front nine and the even ones on the back.
    private static let strokeIndexes = [7, 3, 11, 15, 1, 9, 17, 5, 13, 8, 16, 2, 10, 4, 18, 6, 12, 14]
    private static let womensPars = [4, 4, 4, 3, 4, 4, 3, 4, 4, 4, 3, 5, 4, 4, 3, 4, 4, 4]
    private static let holes = [4, 5, 4, 3, 4, 4, 3, 5, 4, 4, 3, 5, 4, 4, 3, 4, 5, 4].enumerated().map {
        Hole(number: $0.offset + 1, par: $0.element, strokeIndex: strokeIndexes[$0.offset],
             womensPar: womensPars[$0.offset], womensStrokeIndex: strokeIndexes[$0.offset])
    }

    /// Weeks 1 to 3 are finished, apart from one postponed match. Week 4 is the one to score.
    static let leagueWeeks: [Event] = [
        [(0, 1), (2, 3), (4, 5), (6, 7)],
        [(0, 2), (1, 3), (4, 6), (5, 7)],
        [(0, 3), (1, 2), (4, 7), (5, 6)],
        [(0, 4), (1, 5), (2, 6), (3, 7)],
    ].enumerated().map { offset, pairs in
        let week = offset + 1
        return Event(
            id: "week\(week)", name: "Week \(week)", kind: .league(week: week),
            date: day((week - 4) * 7, hour: 16, minute: 10), course: course, holeCount: 9,
            playerIDs: players.map(\.id),
            matchups: pairs.map { Matchup(id: "w\(week)-\($0.0)-\($0.1)", home: teams[$0.0], away: teams[$0.1]) })
    }

    /// Matches still to come. Kept apart from `leagueWeeks`, which count toward the standings.
    static let comingWeeks: [Event] = [
        ([(0, 5), (1, 4), (2, 7), (3, 6)], true, "Closest to the Pin on 11 & 15"),
        ([(0, 6), (1, 7), (2, 4), (3, 5)], false, "Longest Drive on 8"),
        ([(0, 7), (1, 6), (2, 5), (3, 4)], true, "Fewest Putts"),
    ].enumerated().map { offset, plan in
        let (pairs, isBackNine, sideGame) = plan
        let week = leagueWeeks.count + offset + 1
        return Event(
            id: "week\(week)", name: "Week \(week)", kind: .league(week: week),
            date: day((week - 4) * 7, hour: 16, minute: 10), course: course, holeCount: 9,
            playerIDs: players.map(\.id),
            matchups: pairs.map { Matchup(id: "w\(week)-\($0.0)-\($0.1)", home: teams[$0.0], away: teams[$0.1]) },
            isBackNine: isBackNine, sideGame: sideGame)
    }

    /// A true tournament: everyone plays their own round, and handicaps count.
    static let classic = Event(
        id: "classic", name: "Sandbagger Classic", kind: .tournament,
        date: day(0, hour: 17, minute: 30), course: course, holeCount: 18,
        // Tom and Kate play only in the league. Walt plays only in this.
        playerIDs: players.map(\.id).filter { !["p2", "p7"].contains($0) } + ["p16"],
        tournamentFormat: .net, director: tournamentDirector, entryFee: 40)

    /// A fundraiser: teams of four, and no handicaps.
    static let fundraiser: Event = {
        let teams = [
            ("The Fairway Four", ["p0", "p1", "p4", "p5"]),
            ("Main Street Hardware", ["p3", "p6", "p8", "p19"]),
            ("Sand Trap Cafe", ["p9", "p10", "p11", "p12"]),
            ("Par-Tee People", ["p13", "p14", "p15", "p20"]),
        ].enumerated().map { Team(id: "f\($0.offset)", name: $0.element.0, playerIDs: $0.element.1) }
        return Event(
            id: "kids", name: "Fore the Kids", kind: .tournament,
            date: day(0, hour: 18, minute: 0), course: course, holeCount: 18, playerIDs: teams.flatMap(\.playerIDs),
            tournamentFormat: .bestBall, teams: teams, director: tournamentDirector, entryFee: 100, cause: "Junior golf lessons")
    }()

    /// Still being set up: two players have no team, and three haven't paid. None of the demo golfers play in it.
    static let comingFundraiser = Event(
        id: "shelter", name: "Swing for Shelter", kind: .tournament,
        date: day(21, hour: 9, minute: 0), course: course, holeCount: 18, playerIDs: ["p3", "p6", "p9", "p10", "p11", "p12", "p13", "p14", "p15"],
        tournamentFormat: .bestBall,
        teams: [Team(id: "s0", name: "Rough Riders", playerIDs: ["p3", "p6", "p9", "p10"]), Team(id: "s1", name: "Bogey Bunch", playerIDs: ["p11", "p12", "p13"])],
        director: tournamentDirector, entryFee: 100, cause: "The animal shelter")

    /// Made-up entry fees. Everyone has paid except these golfers.
    static let payments: [Payment] = [(classic, ["p16"]), (fundraiser, ["p20"]), (comingFundraiser, ["p12", "p13", "p15"])].flatMap { event, owing in
        event.playerIDs.filter { !owing.contains($0) }.enumerated().map { offset, id in
            Payment(id: "sample/\(event.id)/\(id)", eventID: event.id, playerID: id, kind: .payment, amount: event.entryFee,
                    method: Payment.Method.allCases[offset % 3], directorID: tournamentDirector.id, date: day(-3 - offset % 4, hour: 12, minute: 0))
        }
    }

    static let tournaments = [classic, fundraiser]
    /// Not played yet, so they have no scores.
    static let comingTournaments = [comingFundraiser]
    static let events = leagueWeeks + tournaments

    /// A finished card for every golfer in every event. See `isOpen` for the ones left to enter.
    static let finishedCards: [String: Scorecard] = Dictionary(uniqueKeysWithValues: events.flatMap { event in
        event.playerIDs.map { ("\(event.id)/\($0)", card(event, $0)) }
    })

    /// One change from last week, so every demo golfer can see what an adjusted match looks like. James's card already includes it.
    static let corrections = [
        ScoreCorrection(
            id: "sample", eventID: "week3", playerID: "p4", hole: 1, from: 5, to: 6,
            reason: .penalty, directorID: director.id, date: day(-6, hour: 9, minute: 0)),
    ]

    /// Cards this golfer still has to enter: their own match this week, their own tournament score, and their fundraiser team's.
    /// One other league match is always missing Kelly's card, and a postponed match has none.
    static func isOpen(_ event: Event, _ playerID: String, for userID: String) -> Bool {
        if postponed.contains(where: { $0.eventID == event.id && $0.matchupID == event.matchup(for: playerID)?.id }) { return true }
        return switch event.id {
        case "week4": playerID == "p11" || leagueWeeks.last?.matchup(for: userID)?.playerIDs.contains(playerID) == true
        case "classic": playerID == userID
        case "kids": event.team(of: userID)?.playerIDs.contains(playerID) == true
        default: false
        }
    }

    private static func card(_ event: Event, _ playerID: String) -> Scorecard {
        let golfers = everyone + substitutes
        let seat = golfers.firstIndex { $0.id == playerID } ?? 0
        let eventNumber = events.firstIndex(of: event) ?? 0
        // A small repeatable number generator, so sample scores never change between launches.
        var state = UInt64(seat * 31 + eventNumber * 101 + 7)
        func next(_ limit: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(limit))
        }
        let handicap = Scoring.courseHandicap(
            index: seat < handicapIndexes.count ? handicapIndexes[seat] : substituteIndexes[playerID] ?? 0, course: event.course, holeCount: event.holeCount)
        var strokes = event.holes(for: golfers[seat]).map(\.par)
        for _ in 0..<max(0, handicap + next(7) - 2) { strokes[next(strokes.count)] += 1 }

        var card = Scorecard(eventID: event.id, playerID: playerID, holeCount: event.holeCount)
        card.strokes = strokes
        card.submittedAt = event.date
        return card
    }

    private static func day(_ offset: Int, hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: offset, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
}
