import SwiftUI

/// What Home and League offer someone who isn't in a league yet.
struct JoinLeagueCards: View {
    @Environment(LeagueStore.self) private var store
    @State private var isConnecting = false

    var body: some View {
        Group {
            if store.profile == .justJoined {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Just joined a league?").font(.title2.bold())
                    Text("Connect to see your matches and enter your scores. It takes about a minute.").font(.title3)
                    Button("Connect to Your League") { isConnecting = true }.buttonStyle(BigButtonStyle())
                }
                .card()
            } else {
                ForEach(store.requestedLeagues) { league in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Waiting to hear back").font(.headline).foregroundStyle(.softText)
                        Text(league.name).font(.title2.bold())
                        Text("\(league.director) runs this league and will reply by email.").font(.body)
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Find a league near you").font(.title2.bold())
                    Text("See when they play and how many spots are open.").font(.title3)
                    NavigationLink("See Local Leagues") { FindLeagueView() }.buttonStyle(BigButtonStyle())
                }
                .card()
                VStack(alignment: .leading, spacing: 12) {
                    Text("Already have a league code?").font(.title2.bold())
                    Button("Enter My Code") { isConnecting = true }.buttonStyle(BigButtonStyle(isPrimary: false))
                }
                .card()
            }
        }
        .sheet(isPresented: $isConnecting) { ConnectLeagueView() }
    }
}

/// Code, then "is this you?", then done.
struct ConnectLeagueView: View {
    private enum Step { case code, confirm, notMe, done }

    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var step = Step.code
    @State private var code = ""
    @State private var isWrongCode = false
    @FocusState private var isTyping: Bool

    var body: some View {
        NavigationStack {
            Page {
                switch step {
                case .code: enterCode
                case .confirm: if store.isOnRoster { confirm } else { notListed }
                case .notMe: notListed
                case .done: done
                }
            }
            .navigationTitle("Connect")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if step != .done {
                    ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() }.font(.headline) }
                }
            }
        }
        // Connecting replaces the card that opened this drawer, so wait until the drawer has closed.
        .onDisappear { if step == .done { store.connectToLeague() } }
    }

    @ViewBuilder private var enterCode: some View {
        Text("Enter your league code").font(.largeTitle.bold())
        Text("Your league director sent it to you by text or email.").font(.title3)
        TextField("League code", text: $code, prompt: Text("League code").foregroundStyle(.softText))
            .font(.title.bold())
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .submitLabel(.go)
            .focused($isTyping)
            .onSubmit(findLeague)
            .onChange(of: code) { isWrongCode = false }
            .card()
        if isWrongCode {
            Label("That code didn't match a league. Check it and try again.", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
        }
        Button("Find My League", action: findLeague)
            .buttonStyle(BigButtonStyle())
            .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
        if Features.demoProfiles {
            Label("Demo code: \(SampleData.leagueCode)", systemImage: "info.circle.fill")
                .font(.callout.weight(.semibold)).foregroundStyle(.softText)
        }
    }

    @ViewBuilder private var confirm: some View {
        Text("Is this you?").font(.largeTitle.bold())
        VStack(alignment: .leading, spacing: 6) {
            Text(store.me.name).font(.title.bold())
            Text(store.team(for: store.currentUserID).map { "Team: \($0.name)" } ?? "No team yet").font(.title3)
            Text(store.league.name).font(.title3)
        }
        .card()
        .accessibilityElement(children: .combine)
        Button("Yes, That's Me") { step = .done }.buttonStyle(BigButtonStyle())
        Button("No, That's Not Me") { step = .notMe }.buttonStyle(BigButtonStyle(isPrimary: false))
    }

    @ViewBuilder private var notListed: some View {
        Text(store.league.name).font(.largeTitle.bold())
        Text("You're not on this league's list yet. Ask \(store.league.director), the league director, to add your name. Then enter the code again.")
            .font(.title3)
        Button("OK") { dismiss() }.buttonStyle(BigButtonStyle())
    }

    @ViewBuilder private var done: some View {
        Label("You're connected", systemImage: "checkmark.circle.fill").font(.largeTitle.bold())
        if let match = store.currentWeek.matchup(for: store.currentUserID) {
            Text("Your next match").font(.title2.bold())
            VStack(alignment: .leading, spacing: 8) {
                Text("\(match.home.name) vs. \(match.away.name)").font(.title2.bold())
                EventFacts(event: store.currentWeek)
            }
            .card()
        }
        Button("Done") { dismiss() }.buttonStyle(BigButtonStyle())
    }

    private func findLeague() {
        isTyping = false
        if LeagueCode.matches(code, SampleData.leagueCode) { step = .confirm } else { isWrongCode = true }
    }
}

/// Leagues with open spots, closest first.
struct FindLeagueView: View {
    @Environment(LeagueStore.self) private var store
    @State private var finder = LocationFinder()

    private var leagues: [League] {
        guard let here = finder.location else { return SampleData.localLeagues.sorted { $0.name < $1.name } }
        return SampleData.localLeagues.sorted {
            CourseFinder.miles(to: $0.course, from: here) < CourseFinder.miles(to: $1.course, from: here)
        }
    }

    var body: some View {
        Page {
            Label("Sample leagues, not real ones", systemImage: "info.circle.fill")
                .font(.callout.weight(.semibold)).foregroundStyle(.softText)
            if finder.isDenied {
                Text("Turn on location in iPhone Settings to see the closest leagues first.").font(.title3)
            }
            ForEach(leagues) { row($0) }
        }
        .navigationTitle("Local Leagues")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { finder.locate() }
    }

    private func row(_ league: League) -> some View {
        let hasAsked = store.membership.requestedLeagueIDs.contains(league.id)
        let distance = finder.location.map { ", " + CourseFinder.distanceLabel(CourseFinder.miles(to: league.course, from: $0)) } ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(league.name).font(.title2.bold())
                Text(league.schedule).font(.title3.weight(.semibold))
                Text("\(league.course.name)\n\(league.course.city)\(distance)\n\(league.format)").font(.body)
                Text(league.spotsLabel).font(.headline)
            }
            .accessibilityElement(children: .combine)
            if hasAsked {
                Label("You asked to join. \(league.director) will reply by email.", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                Button("Cancel Request") { store.toggleRequest(league) }
                    .buttonStyle(BigButtonStyle(isPrimary: false))
                    .accessibilityLabel("Cancel Request, \(league.name)")
            } else {
                Button("Ask to Join") { store.toggleRequest(league) }
                    .buttonStyle(BigButtonStyle())
                    .accessibilityLabel("Ask to Join, \(league.name)")
            }
        }
        .card()
    }
}
