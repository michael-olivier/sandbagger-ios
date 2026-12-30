import Foundation

/// What a tournament director can do: players, teams and payments. Saved on this phone only, and no money moves.
extension LeagueStore {
    /// Every tournament, with the director's changes in place.
    var tournaments: [Event] {
        (SampleData.tournaments + SampleData.comingTournaments).map { sample in
            var event = sample
            if let setup = desk.setups[sample.id] { (event.playerIDs, event.teams) = (setup.playerIDs, setup.teams) }
            return event
        }
    }
    func directs(_ event: Event) -> Bool { event.kind == .tournament && event.director?.id == currentUserID }
    var directedTournaments: [Event] { tournaments.filter(directs) }
    /// The ones on the Tournaments page: playing in them or directing them.
    var shownTournaments: [Event] { tournaments.filter { $0.playerIDs.contains(currentUserID) || directs($0) } }

    /// Players and teams lock once the first score is in, so results can't shift under anyone.
    func canSetUp(_ event: Event) -> Bool {
        directs(event) && event.playerIDs.allSatisfy { card(event: event, playerID: $0).strokes.allSatisfy { $0 == nil } }
    }

    // MARK: Players

    /// Golfers already in Sandbagger who aren't entered, by name.
    func golfersToAdd(to event: Event) -> [Player] {
        (SampleData.everyone + SampleData.substitutes + desk.newGolfers.map(\.player))
            .filter { !event.playerIDs.contains($0.id) }.sorted { $0.name < $1.name }
    }

    func addPlayer(_ id: String, to event: Event) {
        changeSetup(of: event) { if !$0.playerIDs.contains(id) { $0.playerIDs.append(id) } }
    }

    /// Returns what is wrong, or nil once they are entered.
    func addNewPlayer(name: String, tees: Tees, handicap: Double?, to event: Event) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return "Type the player's name." }
        let known = event.playerIDs.map(player) + golfersToAdd(to: event)
        if known.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            return "\(name) is already in Sandbagger. Look under Add From Sandbagger."
        }
        if event.tournamentFormat == .net, handicap.map({ !(-10...54).contains($0) }) ?? true { return "Type a handicap from 0 to 54." }
        guard canSetUp(event) else { return "Scores are in, so players can't change." }
        let new = Player(id: "new-\(UUID().uuidString)", name: name, ghinNumber: "", chosenTees: tees)
        updateDesk { $0.newGolfers.append(.init(player: new, handicap: event.isTeamTournament ? nil : handicap)) }
        addPlayer(new.id, to: event)
        return nil
    }

    /// Anything they paid stays on the record as a refund to give.
    func removePlayer(_ id: String, from event: Event) {
        changeSetup(of: event) { setup in
            setup.playerIDs.removeAll { $0 == id }
            for i in setup.teams.indices { setup.teams[i].playerIDs.removeAll { $0 == id } }
        }
    }

    // MARK: Teams

    func playersWithoutTeam(in event: Event) -> [Player] {
        event.isTeamTournament ? event.playerIDs.filter { event.team(of: $0) == nil }.map(player) : []
    }

    /// `id` is nil for a new team. Returns what is wrong, or nil once it is saved.
    func saveTeam(_ id: String?, name: String, playerIDs: [String], in event: Event) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return "Type a name for the team." }
        if event.teams.contains(where: { $0.id != id && $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            return "Another team is already called \(name)."
        }
        let isFree = playerIDs.allSatisfy { event.playerIDs.contains($0) && (event.team(of: $0) == nil || event.team(of: $0)?.id == id) }
        guard canSetUp(event), event.isTeamTournament, isFree, playerIDs.count <= TournamentDesk.teamSize else { return "This team can't be saved." }
        changeSetup(of: event) { setup in
            if let i = setup.teams.firstIndex(where: { $0.id == id }) {
                setup.teams[i].name = name
                setup.teams[i].playerIDs = playerIDs
            } else {
                setup.teams.append(Team(id: id ?? "team-\(UUID().uuidString)", name: name, playerIDs: playerIDs))
            }
        }
        return nil
    }

    /// Its players stay in the tournament, without a team.
    func deleteTeam(_ id: String, in event: Event) {
        changeSetup(of: event) { $0.teams.removeAll { $0.id == id } }
    }

    /// Always starts from the tournament as it is now, not as it was when a screen opened.
    private func changeSetup(of event: Event, _ change: (inout TournamentDesk.Setup) -> Void) {
        guard let now = tournaments.first(where: { $0.id == event.id }), canSetUp(now) else { return }
        var setup = TournamentDesk.Setup(playerIDs: now.playerIDs, teams: now.teams)
        change(&setup)
        updateDesk { $0.setups[event.id] = setup }
    }

    // MARK: Payments

    /// Oldest first.
    func payments(of playerID: String, in event: Event) -> [Payment] {
        (SampleData.payments + desk.payments).filter { $0.eventID == event.id && $0.playerID == playerID }
    }
    func paid(by playerID: String, in event: Event) -> Int { payments(of: playerID, in: event).reduce(0) { $0 + $1.change } }
    func owed(by playerID: String, in event: Event) -> Int {
        event.playerIDs.contains(playerID) ? max(0, event.entryFee - paid(by: playerID, in: event)) : 0
    }
    /// Paid, but no longer playing.
    func refundsToGive(in event: Event) -> [Player] {
        let payers = Set((SampleData.payments + desk.payments).filter { $0.eventID == event.id }.map(\.playerID))
        return payers.filter { !event.playerIDs.contains($0) && paid(by: $0, in: event) > 0 }.map(player).sorted { $0.name < $1.name }
    }
    func stillOwing(in event: Event) -> [Player] {
        event.playerIDs.filter { owed(by: $0, in: event) > 0 }.map(player).sorted { $0.name < $1.name }
    }
    /// Money in hand, including any refunds still to give.
    func collected(in event: Event) -> Int {
        (SampleData.payments + desk.payments).filter { $0.eventID == event.id }.reduce(0) { $0 + $1.change }
    }

    /// Records what each of these golfers still owes. One person can pay for a whole team.
    func recordPayment(for playerIDs: [String], by method: Payment.Method, in event: Event) {
        guard directs(event) else { return }
        let new = playerIDs.map { ($0, owed(by: $0, in: event)) }.filter { $0.1 > 0 }.map {
            Payment(id: UUID().uuidString, eventID: event.id, playerID: $0.0, kind: .payment, amount: $0.1, method: method,
                    directorID: currentUserID, date: .now)
        }
        updateDesk { $0.payments += new }
    }

    /// Takes back everything this golfer has paid: a refund, or a payment that never happened.
    func takeBack(_ kind: Payment.Kind, from playerID: String, in event: Event) {
        let amount = paid(by: playerID, in: event)
        guard directs(event), kind != .payment, amount > 0 else { return }
        updateDesk {
            $0.payments.append(Payment(
                id: UUID().uuidString, eventID: event.id, playerID: playerID, kind: kind, amount: amount,
                directorID: currentUserID, date: .now))
        }
    }

    /// What the director still has to sort out, such as "2 players need a team".
    func toDo(for event: Event) -> [String] {
        let teamless = playersWithoutTeam(in: event).count, owing = stillOwing(in: event).count, refunds = refundsToGive(in: event).count
        return [
            teamless == 0 ? nil : teamless == 1 ? "1 player needs a team" : "\(teamless) players need a team",
            owing == 0 ? nil : owing == 1 ? "1 player owes the entry fee" : "\(owing) players owe the entry fee",
            refunds == 0 ? nil : refunds == 1 ? "1 refund to give" : "\(refunds) refunds to give",
        ].compactMap { $0 }
    }
}
