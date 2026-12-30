import SwiftUI

/// Says hello, shows how the golfer is doing, and leads to what they play next.
struct HomeView: View {
    let onScoreLeague: (Event) -> Void
    let onManage: () -> Void
    let onManageTournament: (Event) -> Void

    @Environment(LeagueStore.self) private var store
    @Environment(DemoSession.self) private var session
    /// Read so the greeting and dates refresh when the app is opened again later.
    @Environment(\.scenePhase) private var scenePhase
    @State private var start: ScoringStart?
    @State private var isSwitching = false
    /// Runs once the profile drawer has closed.
    @State private var afterSwitching: (() -> Void)?

    var body: some View {
        let events = store.upcoming
        let _ = scenePhase
        NavigationStack {
            Page {
                WelcomeHeader { isSwitching = true }
                if let error = store.saveError {
                    Label(error, systemImage: "exclamationmark.triangle.fill").font(.body2Bold).card()
                }
                ForEach(store.unreadCorrections) { CorrectionNotice(correction: $0) }
                StatCards()
                if let next = events.first {
                    upcomingHeading
                    NextEventCard(event: next) { play(next) }
                    ForEach(events.dropFirst().prefix(3)) { EventRow(event: $0) }
                }
                if store.isNew { JoinLeagueCards() }
                if store.isDirector, !store.playsInLeague { directorCard }
                DirectedTournaments(onOpen: onManageTournament)
                if Features.casualPlay, store.unfinishedCasualRound == nil { casualCard }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: UpcomingView.Link.self) { _ in UpcomingView() }
            .navigationDestination(for: Event.self) { event in
                EventDetailView(event: event) { play(event) }
            }
        }
        .scoringCover($start)
        .sheet(isPresented: $isSwitching) { afterSwitching?() } content: {
            DemoProfilesView {
                let picked = $0
                afterSwitching = { session.change(to: picked) }
                isSwitching = false
            } onStartOver: {
                afterSwitching = { session.startOver() }
                isSwitching = false
            }
        }
    }

    private func play(_ event: Event) {
        if case .league = event.kind { onScoreLeague(event) } else { start = .event(event) }
    }

    private var upcomingHeading: some View {
        HStack {
            Text("Upcoming").font(.body1Bold).accessibilityAddTraits(.isHeader)
            Spacer()
            NavigationLink(value: UpcomingView.Link()) {
                Text("View All").font(.body2).foregroundStyle(.softText)
                    .frame(minHeight: 48).padding(.leading, 24).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom, -8)
    }

    /// Directors who also play get to this from the League tab.
    private var directorCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("You direct this league").font(.body2Bold).foregroundStyle(.softText)
            Text(store.league.name).font(.heading3)
            Button("Manage League", action: onManage).buttonStyle(BigButtonStyle())
        }
        .card()
    }

    private var casualCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Casual").font(.body2Bold).foregroundStyle(.softText)
            Text("Playing for fun?").font(.heading3)
            Button("On Your Own") { start = .casualRound(withFriends: false) }
                .buttonStyle(BigButtonStyle(isPrimary: false))
            Button("With Friends") { start = .casualRound(withFriends: true) }
                .buttonStyle(BigButtonStyle(isPrimary: false))
        }
        .card()
    }
}

extension PlayStatus {
    static func resumeLabel(_ hole: Int?) -> String {
        hole.map { "Resume at Hole \($0)" } ?? "Review and Submit"
    }
}

extension Event {
    var kindLabel: String {
        switch kind {
        case .league: "LEAGUE: \(name)"
        case .tournament: isTeamTournament ? "FUNDRAISER TOURNAMENT" : "TOURNAMENT"
        case .casual: game.map { "CASUAL: \($0.title)" } ?? "CASUAL ROUND"
        }
    }
}

struct EventFacts: View {
    let event: Event

    var body: some View {
        Text("\(event.date.formatted(.dateTime.weekday(.wide).month().day()))\n\(event.course.name), \(event.holeCount) holes")
            .font(.body2)
    }
}
