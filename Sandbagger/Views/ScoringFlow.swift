import SwiftUI

enum ScoringStart: Identifiable, Hashable {
    case event(Event)
    case casualRound(withFriends: Bool)
    var id: Self { self }
}

extension View {
    func scoringCover(_ start: Binding<ScoringStart?>) -> some View { modifier(ScoringCover(start: start)) }
}

/// Tournaments and casual rounds open the scorecard over the whole screen. League matches open in the League tab. A new casual round picks a course in the drawer first.
private struct ScoringCover: ViewModifier {
    @Binding var start: ScoringStart?
    @Environment(LeagueStore.self) private var store
    @State private var step: ScoringFlow.Step?
    @State private var isPickingCourse = false
    @State private var isWithFriends = false
    @State private var pickedCourse: Course?

    func body(content: Content) -> some View {
        content
            .onChange(of: start) {
                switch start {
                case .event(let event): step = .event(event)
                case .casualRound(let withFriends):
                    isWithFriends = withFriends
                    isPickingCourse = true
                case nil: return
                }
                start = nil
            }
            .sheet(isPresented: $isPickingCourse) {
                // The drawer has to finish closing before the next screen can open.
                if let course = pickedCourse { step = .casualSetup(course, withFriends: isWithFriends) }
                pickedCourse = nil
            } content: {
                CoursePickerView { course in
                    pickedCourse = course
                    isPickingCourse = false
                }
            }
            .fullScreenCover(item: $step) { ScoringFlow(step: $0, store: store) }
    }
}

/// Asks only what is still unknown, then opens the scorecard.
struct ScoringFlow: View {
    enum Step: Identifiable, Hashable {
        case event(Event)
        case casualSetup(Course, withFriends: Bool)
        var id: Self { self }
    }

    let step: Step
    @State private var session: ScoringSession?

    init(step: Step, store: LeagueStore) {
        self.step = step
        if case .event(let event) = step { _session = State(initialValue: store.openSession(for: event)) }
    }

    var body: some View {
        if let session {
            ScoreEntryView(session: session)
        } else {
            switch step {
            // Only league matches have to ask, and those open in `LeagueScoringView`.
            case .event: EmptyView()
            case .casualSetup(let course, let withFriends):
                CasualSetupView(course: course, isWithFriends: withFriends) { session = $0 }
            }
        }
    }
}

private extension LeagueStore {
    /// Who is being scored, when there is no need to ask.
    func openSession(for event: Event) -> ScoringSession? {
        switch status(of: event) {
        case .underway(let session, _): session
        case .ready(let open) where open.count == 1 || event.kind == .tournament: ScoringSession(event: event, playerIDs: open)
        default: nil
        }
    }
}

/// Scores a league match inside the League tab, with the tabs still in reach.
struct LeagueScoringView: View {
    let event: Event
    let onExit: () -> Void
    @State private var session: ScoringSession?

    init(event: Event, store: LeagueStore, onExit: @escaping () -> Void) {
        self.event = event
        self.onExit = onExit
        _session = State(initialValue: store.openSession(for: event))
    }

    var body: some View {
        if let session {
            ScoreEntryView(session: session, onExit: onExit)
        } else {
            WhoIsPlayingView(event: event, onExit: onExit) { session = $0 }
        }
    }
}

/// League only: score the whole group on one phone, or just yourself.
private struct WhoIsPlayingView: View {
    let event: Event
    let onExit: () -> Void
    let onPick: (ScoringSession) -> Void
    @Environment(LeagueStore.self) private var store
    @State private var isShowingRules = false

    var body: some View {
        Page {
            Text("Who are you keeping score for?").font(.heading1)
            if case .ready(let open) = store.status(of: event) {
                let names = open.map { store.player($0).firstName }.formatted(.list(type: .and))
                let includesMe = open.contains(store.currentUserID)
                Button(includesMe ? "My Whole Group" : "Everyone Left") {
                    onPick(ScoringSession(event: event, playerIDs: open))
                }
                .buttonStyle(BigButtonStyle())
                Text(names).font(.body1)
                if includesMe {
                    Button("Only Me") {
                        onPick(ScoringSession(event: event, playerIDs: [store.currentUserID]))
                    }
                    .buttonStyle(BigButtonStyle(isPrimary: false))
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            LeagueScoringHeader(title: store.league.name, format: event.format, onBack: onExit) { isShowingRules = true }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isShowingRules) { RulesSheet(event: event) }
    }
}
