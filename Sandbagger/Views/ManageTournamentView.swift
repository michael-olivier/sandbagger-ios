import SwiftUI

/// The pages a tournament director opens from the Manage tab.
struct TournamentPage: Hashable {
    enum Kind: Hashable {
        case players, addPlayers, newPlayer, teams, payments
        /// One golfer's place in the tournament and what they paid.
        case player(String)
        /// `nil` makes a new team.
        case team(String?)
    }

    let eventID: String
    let kind: Kind
}

/// Opens the right page, always with the tournament as it is now.
struct TournamentPageView: View {
    let page: TournamentPage
    @Environment(LeagueStore.self) private var store

    var body: some View {
        if let event = store.tournaments.first(where: { $0.id == page.eventID }) {
            switch page.kind {
            case .players: ManagePlayersView(event: event)
            case .addPlayers: AddPlayersView(event: event)
            case .newPlayer: NewPlayerView(event: event)
            case .teams: ManageTeamsView(event: event)
            case .payments: PaymentsView(event: event)
            case .player(let id): ManagePlayerView(event: event, player: store.player(id))
            case .team(let id): TeamEditorView(event: event, team: event.teams.first { $0.id == id })
            }
        }
    }
}

// MARK: Manage tab

/// What the director runs, and what still needs doing.
struct ManageTournamentBoard: View {
    let event: Event
    @Environment(LeagueStore.self) private var store

    private struct Row: Identifiable {
        let kind: TournamentPage.Kind
        let title: String
        let detail: String
        /// Something the director still has to do.
        var toDo: String?
        var id: String { title }
    }

    var body: some View {
        ListCard(title: "Run This Tournament", note: store.canSetUp(event) ? nil : SetupLock.reason, items: rows) { row in
            NavigationLink(value: TournamentPage(eventID: event.id, kind: row.kind)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.title).font(.body2Bold)
                    Text(row.detail).font(.caption).foregroundStyle(.softText)
                    if let toDo = row.toDo { WarningLabel(text: toDo) }
                }
                .multilineTextAlignment(.leading)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(RowButtonStyle(needsAttention: row.toDo != nil))
        }
        ListCard(title: "Details", items: facts) { FactRow(fact: $0) }
    }

    private var rows: [Row] {
        let teamless = store.playersWithoutTeam(in: event).count, owing = store.stillOwing(in: event).count
        let refunds = store.refundsToGive(in: event).count
        let toPay = [
            owing == 0 ? nil : "\(owing) still to pay",
            refunds == 0 ? nil : refunds == 1 ? "1 refund to give" : "\(refunds) refunds to give",
        ].compactMap { $0 }
        var rows = [Row(kind: .players, title: "Players", detail: "\(event.playerIDs.count) entered")]
        if event.isTeamTournament {
            rows.append(Row(kind: .teams, title: "Teams", detail: event.teams.count == 1 ? "1 team" : "\(event.teams.count) teams",
                            toDo: teamless == 0 ? nil : teamless == 1 ? "1 player needs a team" : "\(teamless) players need a team"))
        }
        rows.append(Row(kind: .payments, title: "Payments", detail: "$\(store.collected(in: event).formatted()) collected",
                        toDo: toPay.isEmpty ? nil : toPay.joined(separator: ", ")))
        return rows
    }

    private var facts: [Fact] {
        [Fact(name: "Date", value: event.date.formatted(.dateTime.weekday().month().day())),
         Fact(name: "Start", value: event.date.formatted(date: .omitted, time: .shortened)),
         Fact(name: "Course", value: event.course.name),
         Fact(name: "Scoring", value: event.tournamentFormat.title),
         Fact(name: "Entry fee", value: "$\(event.entryFee) a player")]
            + (event.cause.map { [Fact(name: "Raises money for", value: $0)] } ?? [])
    }
}

private enum SetupLock {
    static let reason = "Scores are in, so players and teams can't change. You can still record payments."
}

/// Leads the director from Home to each tournament they run.
struct DirectedTournaments: View {
    let onOpen: (Event) -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let events = store.directedTournaments
        if !events.isEmpty {
            ListCard(title: "Tournaments You Direct", items: events) { event in
                let toDo = store.toDo(for: event)
                Button { onOpen(event) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.name).font(.body2Bold)
                        Text(event.date.formatted(.dateTime.weekday().month().day())).font(.caption).foregroundStyle(.softText)
                        Text(toDo.isEmpty ? "Nothing left to do" : toDo.joined(separator: "\n")).font(.caption)
                    }
                    .multilineTextAlignment(.leading)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(RowButtonStyle())
            }
        }
    }
}

// MARK: Players

/// A golfer in a list, with one line about them.
private struct PlayerLine: View {
    let player: Player
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Avatar(player: player)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.name).font(.body2Bold)
                Text(detail).font(.caption).foregroundStyle(.softText)
            }
            .multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Tap to choose, tap again to undo.
private struct PickRow: View {
    let player: Player
    let detail: String
    let isPicked: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                PlayerLine(player: player, detail: detail)
                Spacer(minLength: 0)
                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle").font(.heading3)
                    .foregroundStyle(isPicked ? Color.brandGreen : .softText).accessibilityHidden(true)
            }
            .listRow()
            .background(isPicked ? Color.brandHighlight : .white)
            .contentShape(.rect)
            .animation(nil, value: isPicked) // otherwise the row slides as its mark changes
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

private extension LeagueStore {
    func handicapNote(_ player: Player) -> String {
        indexes[player.id].map { "\($0.formatted(.number.precision(.fractionLength(1)))) handicap" } ?? "No handicap"
    }
    /// "Bogey Bunch, owes $100"
    func entryNote(_ player: Player, in event: Event) -> String {
        let owed = owed(by: player.id, in: event)
        let place = event.isTeamTournament ? event.team(of: player.id)?.name ?? "No team yet" : handicapNote(player)
        return "\(place), \(owed > 0 ? "owes $\(owed)" : "paid")"
    }
}

private struct ManagePlayersView: View {
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let players = event.playerIDs.map(store.player).sorted { $0.name < $1.name }
        Page {
            Text(event.name).font(.body1)
            if store.canSetUp(event) {
                NavigationLink("Add From Sandbagger", value: TournamentPage(eventID: event.id, kind: .addPlayers)).buttonStyle(BigButtonStyle())
                NavigationLink("Add Someone New", value: TournamentPage(eventID: event.id, kind: .newPlayer)).buttonStyle(BigButtonStyle(isPrimary: false))
            } else {
                Text(SetupLock.reason)
            }
            ListCard(title: "\(players.count) Entered", note: "Tap a player for their payment, or to take them out.", items: players) { player in
                NavigationLink(value: TournamentPage(eventID: event.id, kind: .player(player.id))) {
                    PlayerLine(player: player, detail: store.entryNote(player, in: event))
                }
                .buttonStyle(RowButtonStyle())
            }
        }
        .navigationTitle("Players")
        .navigationBarTitleDisplayMode(.large)
    }
}

/// Golfers who already use the app. Each tap is saved right away.
private struct AddPlayersView: View {
    let event: Event
    @Environment(LeagueStore.self) private var store
    /// Who could be added when this page opened, so nobody jumps out of the list when tapped.
    @State private var golfers: [Player]?

    var body: some View {
        let golfers = golfers ?? store.golfersToAdd(to: event)
        Page {
            Text("Tap everyone who is playing in \(event.name).").font(.body1)
            if golfers.isEmpty {
                Text("Everyone in Sandbagger is already entered.").font(.body1Bold)
            } else {
                ListCard(title: "Golfers", items: golfers) { golfer in
                    let isAdded = event.playerIDs.contains(golfer.id)
                    PickRow(player: golfer, detail: isAdded ? "Added" : store.handicapNote(golfer), isPicked: isAdded) {
                        if isAdded { store.removePlayer(golfer.id, from: event) } else { store.addPlayer(golfer.id, to: event) }
                    }
                }
            }
        }
        .navigationTitle("Add Players")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { if self.golfers == nil { self.golfers = golfers } }
    }
}

/// Someone who isn't in Sandbagger, such as a sponsor's guest.
private struct NewPlayerView: View {
    let event: Event
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var tees = Tees.mens
    @State private var handicap = ""
    @State private var problem: String?

    var body: some View {
        Page {
            Text("Name").font(.body1Bold)
            TextField("Name", text: $name, prompt: Text("First and last name").foregroundStyle(.softText))
                .textInputAutocapitalization(.words).autocorrectionDisabled().submitLabel(.done).accessibilityLabel("Name").inputSurface()
            Text("Which tees do they play?").font(.body1Bold)
            ChoicePicker(options: [(.mens, "Men's"), (.womens, "Women's")], selection: $tees)
            if event.tournamentFormat == .net {
                Text("Handicap").font(.body1Bold)
                TextField("Handicap", text: $handicap, prompt: Text("Such as 14.2").foregroundStyle(.softText))
                    .keyboardType(.decimalPad).accessibilityLabel("Handicap").inputSurface()
            } else {
                Text("No handicap needed. This tournament doesn't use them.").foregroundStyle(.softText)
            }
            if let problem { WarningLabel(text: problem) }
            Button("Add Player") {
                let typed = Double(handicap.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
                problem = store.addNewPlayer(name: name, tees: tees, handicap: typed, to: event)
                if problem == nil { dismiss() }
            }
            .buttonStyle(BigButtonStyle())
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Add Someone New")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: One player

/// Where one golfer stands: their team, their entry fee, and every payment on record.
private struct ManagePlayerView: View {
    let event: Event
    let player: Player
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var method: Payment.Method?
    @State private var paysForTeam = false
    @State private var question: Question?

    private enum Question { case refund, mistake, remove }

    var body: some View {
        let paid = store.paid(by: player.id, in: event), owed = store.owed(by: player.id, in: event)
        let isEntered = event.playerIDs.contains(player.id), history = store.payments(of: player.id, in: event)
        Page {
            Text(event.name).font(.body1)
            if let error = store.saveError { WarningLabel(text: error) }
            ListCard(title: "Entry", items: facts(paid: paid, owed: owed, isEntered: isEntered)) { FactRow(fact: $0) }
            if owed > 0 { recordPayment(owed) }
            if !history.isEmpty {
                ListCard(title: "Payment History", note: "Nothing here is ever erased.", items: history) { payment in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(payment.title).font(.body2Bold)
                        Text("\(payment.date.formatted(.dateTime.month().day())), recorded by \(store.player(payment.directorID).name)")
                            .font(.caption).foregroundStyle(.softText)
                    }
                    .listRow()
                    .accessibilityElement(children: .combine)
                }
            }
            if paid > 0 {
                Button("Record a Refund") { question = .refund }.buttonStyle(BigButtonStyle(isPrimary: !isEntered))
                Button("Payment Was a Mistake") { question = .mistake }.buttonStyle(BigButtonStyle(isPrimary: false))
            }
            if isEntered, store.canSetUp(event) {
                Button("Take Out of Tournament") { question = .remove }.buttonStyle(BigButtonStyle(isPrimary: false))
            }
        }
        .navigationTitle(player.name)
        .navigationBarTitleDisplayMode(.large)
        .alert(title(paid), isPresented: Binding { question != nil } set: { if !$0 { question = nil } }, presenting: question) { question in
            switch question {
            case .refund: Button("Record Refund") { store.takeBack(.refund, from: player.id, in: event) }
            case .mistake: Button("Take It Back") { store.takeBack(.mistake, from: player.id, in: event) }
            case .remove:
                Button("Take Out", role: .destructive) {
                    store.removePlayer(player.id, from: event)
                    if paid == 0 { dismiss() }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { question in
            switch question {
            case .refund: Text("Give \(player.firstName) the money yourself. Sandbagger only keeps the record.")
            case .mistake: Text("Use this if \(player.firstName) never paid. The history will show both entries.")
            case .remove:
                Text(paid > 0 ? "They paid $\(paid), so they'll stay under Payments until you record a refund." : "You can add them again later.")
            }
        }
    }

    private func title(_ paid: Int) -> String {
        switch question {
        case .refund: "Record a $\(paid) refund?"
        case .mistake: "Take back the $\(paid) payment?"
        default: "Take \(player.firstName) out of \(event.name)?"
        }
    }

    private func facts(paid: Int, owed: Int, isEntered: Bool) -> [Fact] {
        guard isEntered else { return [Fact(name: "Status", value: "Not playing"), Fact(name: "Refund to give", value: "$\(paid)")] }
        let own = event.isTeamTournament
            ? Fact(name: "Team", value: event.team(of: player.id)?.name ?? "No team yet")
            : Fact(name: "Handicap strokes", value: "\(store.handicapStrokes(of: player.id, in: event))")
        return [own, Fact(name: "Entry fee", value: "$\(event.entryFee)"), Fact(name: "Paid", value: "$\(paid)"), Fact(name: "Still owed", value: "$\(owed)")]
    }

    @ViewBuilder private func recordPayment(_ owed: Int) -> some View {
        let team = event.team(of: player.id)?.playerIDs.filter { store.owed(by: $0, in: event) > 0 } ?? []
        let teamTotal = team.reduce(0) { $0 + store.owed(by: $1, in: event) }
        let forTeam = paysForTeam && team.count > 1
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Record a Payment").font(.heading3).accessibilityAddTraits(.isHeader)
                Text("Collect the money yourself. Sandbagger keeps the record, and doesn't charge cards.").foregroundStyle(.softText)
            }
            if team.count > 1 {
                Text("Who is it for?").font(.body2Bold)
                ChoicePicker(options: [(false, "\(player.firstName), $\(owed)"), (true, "\(team.count) teammates, $\(teamTotal)")], selection: $paysForTeam)
                if forTeam { Text("Pays for \(team.map { store.player($0).firstName }.formatted(.list(type: .and))).").font(.caption) }
            }
            Text("How did they pay?").font(.body2Bold)
            ChoicePicker(options: Payment.Method.allCases.map { (Optional($0), $0.title) }, selection: $method, columns: 3)
            Button("Record $\(forTeam ? teamTotal : owed)") {
                if let method { store.recordPayment(for: forTeam ? team : [player.id], by: method, in: event) }
                method = nil
            }
            .buttonStyle(BigButtonStyle())
            .disabled(method == nil)
        }
        .padding(.top, 8)
    }
}

// MARK: Payments

private struct PaymentsView: View {
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let owing = store.stillOwing(in: event), refunds = store.refundsToGive(in: event)
        let paid = event.playerIDs.filter { store.owed(by: $0, in: event) == 0 }.map(store.player).sorted { $0.name < $1.name }
        Page {
            Text(event.name).font(.body1)
            ListCard(title: "Entry Fees", note: "$\(event.entryFee) a player. Sandbagger keeps the record, and doesn't move money.", items: totals(owing, refunds)) { FactRow(fact: $0) }
            list("Still to Pay", note: "Tap a player to record a payment.", owing) { "$\(store.owed(by: $0.id, in: event))" }
            list("Refunds to Give", note: "They paid, and aren't playing anymore.", refunds) { "$\(store.paid(by: $0.id, in: event))" }
            list("Paid", note: nil, paid) { "$\(store.paid(by: $0.id, in: event))" }
        }
        .navigationTitle("Payments")
        .navigationBarTitleDisplayMode(.large)
    }

    private func totals(_ owing: [Player], _ refunds: [Player]) -> [Fact] {
        [Fact(name: "Collected", value: "$\(store.collected(in: event).formatted())"),
         Fact(name: "Still to come", value: "$\(owing.reduce(0) { $0 + store.owed(by: $1.id, in: event) }.formatted())")]
            + (refunds.isEmpty ? [] : [Fact(name: "Refunds to give", value: "$\(refunds.reduce(0) { $0 + store.paid(by: $1.id, in: event) })")])
    }

    @ViewBuilder private func list(_ title: String, note: String?, _ players: [Player], amount: @escaping (Player) -> String) -> some View {
        if !players.isEmpty {
            ListCard(title: "\(title) (\(players.count))", note: note, items: players) { player in
                NavigationLink(value: TournamentPage(eventID: event.id, kind: .player(player.id))) {
                    HStack(spacing: 12) {
                        PlayerLine(player: player, detail: event.isTeamTournament ? event.team(of: player.id)?.name ?? "No team" : store.handicapNote(player))
                        Spacer(minLength: 0)
                        Text(amount(player)).font(.body1Bold).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(RowButtonStyle())
            }
        }
    }
}

// MARK: Teams

private struct ManageTeamsView: View {
    let event: Event
    @Environment(LeagueStore.self) private var store

    var body: some View {
        let teamless = store.playersWithoutTeam(in: event), isOpen = store.canSetUp(event)
        Page {
            Text(event.name).font(.body1)
            if isOpen {
                NavigationLink("New Team", value: TournamentPage(eventID: event.id, kind: .team(nil))).buttonStyle(BigButtonStyle())
            } else {
                Text(SetupLock.reason)
            }
            if !teamless.isEmpty {
                ListCard(title: "Needs a Team (\(teamless.count))", note: "Open a team below to add them, or make a new one.", items: teamless) { player in
                    PlayerLine(player: player, detail: store.handicapNote(player)).listRow()
                }
            }
            if !event.teams.isEmpty {
                ListCard(title: "Teams (\(event.teams.count))", note: isOpen ? "Tap a team to change its name or players." : nil, items: event.teams) { team in
                    if isOpen {
                        NavigationLink(value: TournamentPage(eventID: event.id, kind: .team(team.id))) { line(team) }.buttonStyle(RowButtonStyle())
                    } else {
                        line(team).listRow()
                    }
                }
            }
        }
        .navigationTitle("Teams")
        .navigationBarTitleDisplayMode(.large)
    }

    private func line(_ team: Team) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(team.name).font(.body2Bold)
            Text(team.playerIDs.isEmpty ? "No players yet" : team.playerIDs.map { store.player($0).firstName }.formatted(.list(type: .and)))
                .font(.caption).foregroundStyle(.softText)
            Text("\(team.playerIDs.count) of \(TournamentDesk.teamSize) players").font(.caption)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }
}

/// Names a team and picks its players. Nothing changes until it is saved.
private struct TeamEditorView: View {
    let event: Event
    /// `nil` for a new team.
    let team: Team?
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var picked: [String]
    @State private var problem: String?
    @State private var isDeleting = false

    init(event: Event, team: Team?) {
        self.event = event
        self.team = team
        _name = State(initialValue: team?.name ?? "")
        _picked = State(initialValue: team?.playerIDs ?? [])
    }

    var body: some View {
        let choices = (team?.playerIDs ?? []).map(store.player) + store.playersWithoutTeam(in: event)
        let isFull = picked.count >= TournamentDesk.teamSize
        Page {
            Text("Team name").font(.body1Bold)
            TextField("Team name", text: $name, prompt: Text("Such as The Fairway Four").foregroundStyle(.softText))
                .textInputAutocapitalization(.words).autocorrectionDisabled().submitLabel(.done).accessibilityLabel("Team name").inputSurface()
            if choices.isEmpty {
                Text("Everyone entered is already on a team. You can save this team and add players later.")
            } else {
                ListCard(title: "\(picked.count) of \(TournamentDesk.teamSize) Players", note: isFull ? "This team is full. Tap a player to take them off." : "Tap to add or take off. Players on other teams aren't listed.", items: choices) { player in
                    let isPicked = picked.contains(player.id)
                    PickRow(player: player, detail: store.handicapNote(player), isPicked: isPicked) {
                        if isPicked { picked.removeAll { $0 == player.id } } else { picked.append(player.id) }
                    }
                    .disabled(isFull && !isPicked)
                    .opacity(isFull && !isPicked ? 0.5 : 1)
                }
            }
            if let problem { WarningLabel(text: problem) }
            Button("Save Team") {
                problem = store.saveTeam(team?.id, name: name, playerIDs: picked, in: event)
                if problem == nil { dismiss() }
            }
            .buttonStyle(BigButtonStyle())
            if team != nil { Button("Delete Team") { isDeleting = true }.buttonStyle(BigButtonStyle(isPrimary: false)) }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(team == nil ? "New Team" : "Change Team")
        .navigationBarTitleDisplayMode(.large)
        .alert("Delete \(team?.name ?? "this team")?", isPresented: $isDeleting) {
            Button("Delete Team", role: .destructive) {
                if let team { store.deleteTeam(team.id, in: event) }
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its players stay in the tournament, without a team.")
        }
    }
}
