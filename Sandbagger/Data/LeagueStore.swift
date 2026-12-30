import Foundation
import Observation

/// Holds everything the screens show. Scores entered here are saved on this device only.
@MainActor @Observable
final class LeagueStore {
    let profile: DemoProfile
    /// The person who signed up, when that is who is using the app.
    private let newGolfer: Player?
    let league = SampleData.league
    let teams = SampleData.teams
    /// With this week's substitutes in place of the golfers who can't play.
    var weeks: [Event] { SampleData.leagueWeeks.map { $0.substituting(substitutions[$0.id] ?? [:]) } }
    var currentUserID: String { profile.playerID }
    let handicaps: [String: HandicapRecord]

    /// Set when saving fails, so the golfer finds out before losing a round.
    private(set) var saveError: String?
    /// Cards entered on this phone, both in progress and submitted.
    private var myCards: [String: Scorecard] = [:]
    private var casualRounds: [CasualRound] = []
    private(set) var membership = LeagueMembership()
    private(set) var favoriteCourses: Set<String> = []
    /// Scores changed on a hole but not saved when the golfer stopped, by event ID and then hole.
    private var drafts: [String: [Int: [String: Int]]] = [:]
    /// The director's answers to people who asked to join, by request ID.
    private(set) var requestAnswers: [String: JoinRequest.Answer] = [:]
    /// Who is filling in for whom: event ID, then the absent golfer's ID, then the substitute's.
    private(set) var substitutions: [String: [String: String]] = [:]
    /// Scores a director changed after they were submitted.
    private(set) var correctionLog = CorrectionLog()
    /// Players, teams and payments this tournament director changed.
    private(set) var desk = TournamentDesk()
    private let fileURL: URL
    private var casualURL: URL { fileURL.deletingLastPathComponent().appending(path: "casual-rounds.json") }
    private var favoritesURL: URL { fileURL.deletingLastPathComponent().appending(path: "favorite-courses.json") }

    private var membershipURL: URL { fileURL.deletingLastPathComponent().appending(path: "league.json") }
    private var draftsURL: URL { fileURL.deletingLastPathComponent().appending(path: "unsaved-holes.json") }
    private var substitutesURL: URL { fileURL.deletingLastPathComponent().appending(path: "substitutes.json") }
    private var correctionsURL: URL { fileURL.deletingLastPathComponent().appending(path: "score-changes.json") }
    private var deskURL: URL { fileURL.deletingLastPathComponent().appending(path: "tournament-desk.json") }
    private var answersURL: URL { fileURL.deletingLastPathComponent().appending(path: "join-requests.json") }

    init(
        profile: DemoProfile = .leagueAndTournament,
        name: String = "",
        service: HandicapService = MockHandicapService(),
        fileURL: URL = .applicationSupportDirectory.appending(path: "scorecards.json")
    ) {
        self.profile = profile
        newGolfer = profile == .signedUp ? Player(id: profile.playerID, name: name, ghinNumber: "") : nil
        self.fileURL = fileURL
        handicaps = Dictionary(uniqueKeysWithValues: SampleData.everyone.map { ($0.id, service.record(for: $0)) })
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                myCards = try JSONDecoder().decode([String: Scorecard].self, from: Data(contentsOf: fileURL))
            }
            if FileManager.default.fileExists(atPath: casualURL.path) {
                casualRounds = try JSONDecoder().decode([CasualRound].self, from: Data(contentsOf: casualURL))
            }
            if FileManager.default.fileExists(atPath: favoritesURL.path) {
                favoriteCourses = try JSONDecoder().decode(Set<String>.self, from: Data(contentsOf: favoritesURL))
            }
            if FileManager.default.fileExists(atPath: membershipURL.path) {
                membership = try JSONDecoder().decode(LeagueMembership.self, from: Data(contentsOf: membershipURL))
            }
            if FileManager.default.fileExists(atPath: draftsURL.path) {
                drafts = try JSONDecoder().decode([String: [Int: [String: Int]]].self, from: Data(contentsOf: draftsURL))
            }
            if FileManager.default.fileExists(atPath: substitutesURL.path) {
                substitutions = try JSONDecoder().decode([String: [String: String]].self, from: Data(contentsOf: substitutesURL))
            }
            if FileManager.default.fileExists(atPath: correctionsURL.path) {
                correctionLog = try JSONDecoder().decode(CorrectionLog.self, from: Data(contentsOf: correctionsURL))
            }
            if FileManager.default.fileExists(atPath: deskURL.path) {
                desk = try JSONDecoder().decode(TournamentDesk.self, from: Data(contentsOf: deskURL))
            }
            if FileManager.default.fileExists(atPath: answersURL.path) {
                requestAnswers = try JSONDecoder().decode([String: JoinRequest.Answer].self, from: Data(contentsOf: answersURL))
            }
        } catch {
            saveError = "Your saved scores could not be opened."
        }
    }

    var currentWeek: Event { weeks[weeks.count - 1] }
    var indexes: [String: Double] { handicaps.mapValues(\.index).merging(SampleData.substituteIndexes) { own, _ in own }
        .merging(desk.newGolfers.compactMap { new in new.handicap.map { (new.player.id, $0) } }) { own, _ in own } }

    func player(_ id: String) -> Player {
        if let newGolfer, newGolfer.id == id { return newGolfer }
        return (SampleData.everyone + [SampleData.director, SampleData.tournamentDirector] + SampleData.possibleSubstitutes
            + desk.newGolfers.map(\.player) + casualRounds.flatMap(\.players)).first { $0.id == id }!
    }
    func team(for playerID: String) -> Team? { teams.first { $0.playerIDs.contains(playerID) } }

    /// Their team, or their role when they don't play.
    func place(of playerID: String) -> String {
        if substitutes.contains(where: { $0.id == playerID }) { return "Substitute" }
        if playerID == SampleData.tournamentDirector.id { return "Tournament director" }
        return team(for: playerID)?.name ?? (SampleData.directorsOf[league.id]?.contains(playerID) == true ? "League director" : "Not in a league")
    }

    var me: Player { player(currentUserID) }

    // MARK: Belonging

    /// What this person does in a league. Each role belongs to one league.
    func roles(in league: League) -> Set<LeagueRole> {
        var roles: Set<LeagueRole> = []
        if league.id == self.league.id, profile.startsInLeague || membership.isConnected { roles.insert(.player) }
        if SampleData.directorsOf[league.id]?.contains(currentUserID) == true { roles.insert(.director) }
        return roles
    }
    /// In the league in any role.
    var isInLeague: Bool { !roles(in: league).isEmpty }
    var playsInLeague: Bool { roles(in: league).contains(.player) }
    var isDirector: Bool { roles(in: league).contains(.director) }
    /// This week's league match, only for golfers who play in the league.
    var myWeek: Event? { playsInLeague ? currentWeek : nil }
    /// Nothing to play yet: brand new, or still looking for a league.
    var isNew: Bool { !isInLeague && shownTournaments.isEmpty }
    var requestedLeagues: [League] { SampleData.localLeagues.filter { membership.requestedLeagueIDs.contains($0.id) } }

    /// Everyone this golfer plays with, in the league or a tournament. A tournament director sees everyone entered.
    var players: [Player] {
        let entrants = myTournaments.flatMap(\.playerIDs), directed = directedTournaments.flatMap(\.playerIDs)
        if !directed.isEmpty { return Set(entrants + directed).sorted().map(player) }
        return SampleData.everyone.filter {
            entrants.contains($0.id) || isInLeague && SampleData.players.contains($0)
        }
    }

    /// Whether the league's director has this golfer on the list.
    var isOnRoster: Bool { SampleData.players.contains(me) }

    func connectToLeague() {
        guard isOnRoster else { return }
        membership.isConnected = true
        save()
    }

    func toggleRequest(_ league: League) {
        if membership.requestedLeagueIDs.remove(league.id) == nil { membership.requestedLeagueIDs.insert(league.id) }
        save()
    }

    func deleteSavedData() {
        for url in [fileURL, casualURL, favoritesURL, membershipURL, draftsURL, answersURL, substitutesURL, correctionsURL, deskURL] { try? FileManager.default.removeItem(at: url) }
    }

    /// The tournaments this golfer is entered in, nearest first.
    var myTournaments: [Event] { tournaments.filter { $0.playerIDs.contains(currentUserID) } }

    // MARK: Home

    /// Everything left to play: a round already underway first, then the nearest date.
    var upcoming: [Event] {
        let casual = Features.casualPlay ? unfinishedCasualRound : nil
        let all = [casual, myWeek].compactMap { $0 } + myTournaments + (playsInLeague ? SampleData.comingWeeks : [])
        let open = all.filter { status(of: $0) != .done }.sorted { $0.date < $1.date }
        func isUnderway(_ event: Event) -> Bool {
            if case .underway = status(of: event) { true } else { false }
        }
        return open.filter(isUnderway) + open.filter { !isUnderway($0) }
    }

    /// The next event this golfer still has to play, by date.
    var nextRound: Event? {
        upcoming.filter { !card(event: $0, playerID: currentUserID).isSubmitted }.min { $0.date < $1.date }
    }

    /// This golfer's newest finished round, from the app or their handicap record.
    var lastRound: (score: Int, date: Date)? {
        let events = (playsInLeague ? weeks : []) + myTournaments + finishedCasualRounds
        let played = events.compactMap { event -> (score: Int, date: Date)? in
            let card = card(event: event, playerID: currentUserID)
            guard let date = card.submittedAt, let gross = card.gross else { return nil }
            return (gross, date)
        }
        let recorded = handicaps[currentUserID]?.recentRounds.map { (score: $0.score, date: $0.date) } ?? []
        return (played + recorded).max { $0.date < $1.date }
    }

    /// Whose scores this golfer still has to enter, and how far along they are.
    func status(of event: Event) -> PlayStatus {
        let group = switch event.kind {
        case .league: event.matchup(for: currentUserID)?.playerIDs ?? []
        case .tournament: event.team(of: currentUserID)?.playerIDs ?? event.playerIDs.filter { $0 == currentUserID }
        case .casual: event.playerIDs
        }
        let open = group.map { card(event: event, playerID: $0) }.filter { !$0.isSubmitted }
        if open.isEmpty { return .done }
        let started = event.kind == .casual ? open : open.filter { card in
            card.strokes.contains { $0 != nil } || drafts[event.id]?.values.contains { $0[card.playerID] != nil } == true
        }
        if started.isEmpty { return .ready(playerIDs: open.map(\.playerID)) }
        let next = event.holes.indices.first { hole in started.contains { $0.strokes[hole] == nil } }
        return .underway(
            ScoringSession(event: event, playerIDs: started.map(\.playerID)),
            nextHole: next.map { event.holes[$0].number })
    }

    // MARK: Directing

    /// People still waiting for the director's answer.
    var waitingRequests: [JoinRequest] { SampleData.joinRequests.filter { requestAnswers[$0.id] == nil } }
    /// In the league with no team: the regular substitutes, and anyone the director let in.
    var substitutes: [Player] {
        SampleData.possibleSubstitutes.filter { SampleData.substitutes.contains($0) || requestAnswers[$0.id] == .added }
    }

    /// `nil` takes an answer back.
    func answer(_ request: JoinRequest, _ answer: JoinRequest.Answer?) {
        guard isDirector, golferReplaced(by: request.id) == nil else { return }
        requestAnswers[request.id] = answer
        save()
    }

    /// The absent golfer someone is filling in for this week.
    func golferReplaced(by substituteID: String) -> String? {
        substitutions[currentWeek.id]?.first { $0.value == substituteID }?.key
    }
    func isSubstitute(_ playerID: String, in event: Event) -> Bool { substitutions[event.id]?.values.contains(playerID) == true }
    /// Who is filling in for this golfer this week.
    func substitute(for playerID: String) -> Player? { substitutions[currentWeek.id]?[playerID].map(player) }

    /// Once a golfer has a score this week, their place can't change hands.
    func canChangeSubstitute(for playerID: String) -> Bool {
        let week = currentWeek, id = substitutions[week.id]?[playerID] ?? playerID
        return card(event: week, playerID: id).strokes.allSatisfy { $0 == nil }
            && drafts[week.id]?.values.contains { $0[id] != nil } != true
    }

    /// Puts a substitute in for this week only. `nil` gives the golfer their place back.
    func setSubstitute(_ substitute: Player?, for playerID: String) {
        guard isDirector, canChangeSubstitute(for: playerID) else { return }
        if let substitute, !substitutes.contains(substitute) || golferReplaced(by: substitute.id) != nil { return }
        substitutions[currentWeek.id, default: [:]][playerID] = substitute?.id
        save()
    }

    /// Changes one hole on a submitted league card, and keeps a record both teams can see.
    func correctScore(of playerID: String, hole: Int, to strokes: Int, reason: ScoreCorrection.Reason, in event: Event) {
        var card = card(event: event, playerID: playerID)
        guard isDirector, event.matchup(for: playerID) != nil, card.isSubmitted, card.strokes.indices.contains(hole),
              let old = card.strokes[hole], old != strokes,
              1...Scoring.leagueMaximum(par: event.holes(for: player(playerID))[hole].par) ~= strokes else { return }
        card.strokes[hole] = strokes
        myCards[key(event.id, playerID)] = card
        correctionLog.corrections.append(ScoreCorrection(
            id: UUID().uuidString, eventID: event.id, playerID: playerID, hole: hole, from: old, to: strokes,
            reason: reason, directorID: currentUserID, date: .now))
        save()
    }

    func markRead(_ correction: ScoreCorrection) {
        correctionLog.readIDs.insert(correction.id)
        save()
    }

    /// Golfers whose scores are not in yet.
    func owing(_ event: Event) -> [String] {
        event.playerIDs.filter { !card(event: event, playerID: $0).isSubmitted }
    }

    // MARK: Courses

    /// Courses from casual rounds, most recently played first.
    var recentCourses: [Course] {
        casualEvents.reversed().map(\.course).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    func toggleFavorite(_ course: Course) {
        if favoriteCourses.remove(course.name) == nil { favoriteCourses.insert(course.name) }
        save()
    }

    // MARK: Casual rounds

    private var casualEvents: [Event] {
        casualRounds.compactMap { round in
            SampleData.courses.first { $0.name == round.courseName }.map {
                Event(id: round.id, name: round.game?.title ?? "Casual Round", kind: .casual, date: round.date, course: $0,
                      holeCount: round.holeCount, playerIDs: round.players.map(\.id), game: round.game)
            }
        }
    }
    var unfinishedCasualRound: Event? { casualEvents.last { status(of: $0) != .done } }
    /// Newest first.
    var finishedCasualRounds: [Event] { casualEvents.filter { status(of: $0) == .done }.reversed() }

    func startCasualRound(course: Course, holeCount: Int, players: [Player], game: Game? = nil) -> ScoringSession? {
        let round = CasualRound(
            id: "casual-\(UUID().uuidString)", date: .now, courseName: course.name,
            holeCount: holeCount, players: players, game: game)
        casualRounds.append(round)
        save()
        return casualEvents.last.map { ScoringSession(event: $0, playerIDs: $0.playerIDs) }
    }

    func deleteCasualRound(_ event: Event) {
        guard event.kind == .casual else { return }
        casualRounds.removeAll { $0.id == event.id }
        myCards = myCards.filter { $0.value.eventID != event.id }
        save()
    }

    // MARK: Scorecards

    func card(event: Event, playerID: String) -> Scorecard {
        myCards[key(event.id, playerID)]
            ?? (SampleData.isOpen(event, playerID, for: currentUserID) ? nil : SampleData.finishedCards[key(event.id, playerID)])
            ?? Scorecard(eventID: event.id, playerID: playerID, holeCount: event.holeCount)
    }

    /// Saves one hole for several golfers. Submitted cards are locked.
    func saveHole(_ hole: Int, strokes: [String: Int], event: Event) {
        for (playerID, value) in strokes {
            var card = card(event: event, playerID: playerID)
            guard !card.isSubmitted, card.strokes.indices.contains(hole) else { continue }
            card.strokes[hole] = value
            myCards[key(event.id, playerID)] = card
        }
        drafts[event.id]?[hole] = nil
        save()
    }

    /// Scores left unsaved the last time this round was stopped, by hole.
    func drafts(for event: Event) -> [Int: [String: Int]] { drafts[event.id] ?? [:] }

    /// Keeps a round for later. A changed hole that hasn't been saved comes back as it was, still unsaved.
    func pause(event: Event, playerIDs: [String], changes: [Int: [String: Int]]) {
        let fixes = changes.filter { hole, _ in playerIDs.allSatisfy { card(event: event, playerID: $0).strokes[hole] != nil } }
        drafts[event.id] = changes.filter { fixes[$0.key] == nil }
        for (hole, strokes) in fixes { saveHole(hole, strokes: strokes, event: event) }
        save()
    }

    /// Clears a round started by mistake. Submitted cards stay.
    func deleteScores(event: Event, playerIDs: [String]) {
        for id in playerIDs where !card(event: event, playerID: id).isSubmitted { myCards[key(event.id, id)] = nil }
        drafts[event.id] = nil
        save()
    }

    /// Submits everyone's card together, or nothing if any hole is missing.
    @discardableResult
    func submit(event: Event, playerIDs: [String]) -> Bool {
        let cards = playerIDs.map { card(event: event, playerID: $0) }.filter { !$0.isSubmitted }
        guard !cards.isEmpty, cards.allSatisfy(\.isComplete) else { return false }
        for var card in cards {
            card.submittedAt = .now
            myCards[key(event.id, card.playerID)] = card
        }
        drafts[event.id] = nil
        save()
        return true
    }

    func updateDesk(_ change: (inout TournamentDesk) -> Void) {
        change(&desk)
        save()
    }

    // MARK: Results

    func leaderboard(_ event: Event, by ranking: Scoring.Ranking = .net) -> [Scoring.LeaderboardRow] {
        let cards = event.playerIDs.map { card(event: event, playerID: $0) }
        return Scoring.leaderboard(event: event, cards: cards, indexes: indexes, by: ranking)
    }

    func teamLeaderboard(_ event: Event) -> [Scoring.TeamRow] {
        Scoring.teamLeaderboard(event: event, cards: event.playerIDs.map { card(event: event, playerID: $0) })
    }

    /// The team's score on each hole so far.
    func bestBall(of team: Team, in event: Event) -> [Int?] {
        Scoring.bestBall(team.playerIDs.map { card(event: event, playerID: $0).strokes })
    }

    /// Strokes taken off this golfer's total.
    func handicapStrokes(of playerID: String, in event: Event) -> Int {
        Scoring.courseHandicap(index: indexes[playerID] ?? 0, course: event.course, holeCount: event.holeCount)
    }

    /// `nil` until all four golfers have submitted. `undoing` works out how it stood before some changes, listed oldest first.
    func result(of matchup: Matchup, in event: Event, undoing changes: [ScoreCorrection] = []) -> Scoring.MatchResult? {
        let cards = matchup.playerIDs.map { id in
            var card = card(event: event, playerID: id)
            for change in changes.reversed() where change.playerID == id { card.strokes[change.hole] = change.from }
            return card
        }
        return Scoring.result(
            for: matchup, event: event, cards: cards, indexes: indexes,
            holes: { event.holes(for: self.player($0)) })
    }

    /// How this golfer did on each hole against their league opponent.
    func outcomes(for playerID: String, in event: Event) -> [Scoring.HoleOutcome] {
        let opponent = event.matchup(for: playerID)?.opponent(of: playerID)
        return Scoring.holeOutcomes(
            card(event: event, playerID: playerID).strokes,
            against: opponent.map { card(event: event, playerID: $0).strokes },
            myStrokes: strokesReceived(by: playerID, in: event),
            theirStrokes: opponent.map { strokesReceived(by: $0, in: event) } ?? [])
    }

    /// Handicap strokes this golfer gets from their league opponent, hole by hole.
    func strokesReceived(by playerID: String, in event: Event) -> [Int] {
        guard let opponent = event.matchup(for: playerID)?.opponent(of: playerID) else {
            return Array(repeating: 0, count: event.holeCount)
        }
        func handicap(_ id: String) -> Int {
            Scoring.courseHandicap(index: indexes[id] ?? 0, course: event.course, holeCount: event.holeCount)
        }
        return Scoring.strokesReceived(
            handicap: handicap(playerID), against: handicap(opponent), holes: event.holes(for: player(playerID)))
    }

    /// "Carlos gets a stroke from Michael on holes 2, 3, and 5." One sentence for each pair of golfers.
    func strokeNotes(for matchup: Matchup, in event: Event) -> [String] {
        matchup.pairings.map { pair in
            for (id, other) in [(pair.home, pair.away), (pair.away, pair.home)] {
                let strokes = strokesReceived(by: id, in: event)
                guard let most = strokes.max(), most > 0 else { continue }
                func list(_ count: Int) -> String {
                    let numbers = event.holes.indices.filter { strokes[$0] == count }.map { "\(event.holes[$0].number)" }
                    return (numbers.count == 1 ? "hole " : "holes ") + numbers.formatted(.list(type: .and))
                }
                let names = "\(player(id).firstName) gets", from = "from \(player(other).firstName)"
                if strokes.allSatisfy({ $0 == most }) {
                    return "\(names) \(most == 1 ? "a stroke" : "\(most) strokes") \(from) on every hole."
                }
                if most == 1 { return "\(names) a stroke \(from) on \(list(1))." }
                return "\(names) \(most) strokes \(from) on \(list(most)), and \(most - 1) on the other holes."
            }
            return "\(player(pair.home).firstName) and \(player(pair.away).firstName) play even. Nobody gets a stroke."
        }
    }

    var standings: [Scoring.Standing] { standings(through: currentWeek) }

    /// How the teams stood once this week was played.
    func standings(through last: Event) -> [Scoring.Standing] {
        Scoring.standings(teams: teams, results: weeks.filter { $0.date <= last.date }.flatMap { week in
            week.matchups.compactMap { matchup in self.result(of: matchup, in: week).map { (matchup, $0) } }
        })
    }

    private func key(_ eventID: String, _ playerID: String) -> String { "\(eventID)/\(playerID)" }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(membership).write(to: membershipURL, options: .atomic)
            try JSONEncoder().encode(favoriteCourses).write(to: favoritesURL, options: .atomic)
            try JSONEncoder().encode(drafts).write(to: draftsURL, options: .atomic)
            try JSONEncoder().encode(substitutions).write(to: substitutesURL, options: .atomic)
            try JSONEncoder().encode(correctionLog).write(to: correctionsURL, options: .atomic)
            try JSONEncoder().encode(desk).write(to: deskURL, options: .atomic)
            try JSONEncoder().encode(requestAnswers).write(to: answersURL, options: .atomic)
            try JSONEncoder().encode(casualRounds).write(to: casualURL, options: .atomic)
            try JSONEncoder().encode(myCards).write(to: fileURL, options: .atomic)
            saveError = nil
        } catch {
            saveError = "Your scores could not be saved on this phone."
        }
    }
}
