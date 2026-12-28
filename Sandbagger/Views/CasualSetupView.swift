import SwiftUI

/// Course and holes for everyone, plus golfers and a game when playing with friends.
struct CasualSetupView: View {
    @State var course: Course
    let isWithFriends: Bool
    let onStart: (ScoringSession) -> Void

    private static let maxFriends = 3

    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var isChangingCourse = false
    @State private var holeCount = 18
    @State private var friends: [Player] = []
    @State private var name = ""
    @State private var game = Game.strokePlay
    @State private var isShowingOtherGames = false

    private var golferCount: Int { friends.count + 1 }
    private var typedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var suggestions: [Player] {
        guard !typedName.isEmpty else { return [] }
        return Array(store.players.filter {
            $0.id != store.currentUserID && !friends.contains($0) && $0.name.localizedStandardContains(typedName)
        }.prefix(3))
    }

    /// What still has to change before the round can start.
    private var problem: String? {
        guard isWithFriends else { return nil }
        if friends.isEmpty { return "Add at least one friend to start." }
        return game.unavailableReason(players: golferCount, holes: holeCount).map { "\(game.title): \($0.lowercasedFirst)." }
    }

    var body: some View {
        NavigationStack {
            Page {
                Text("Course").font(.title2.bold())
                courseCard
                Text("Holes").font(.title2.bold())
                ChoicePicker(options: [(9, "9 holes"), (18, "18 holes")], selection: $holeCount)
                if isWithFriends {
                    Text("Golfers").font(.title2.bold())
                    golfers
                    Text("Game").font(.title2.bold())
                    Text("You'll keep score for everyone, whichever game you pick.").font(.body)
                    games
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    if let problem { Text(problem).font(.headline).multilineTextAlignment(.center) }
                    Button("Start Round", action: startRound)
                        .buttonStyle(BigButtonStyle())
                        .disabled(problem != nil)
                }
                .foregroundStyle(Color.brandDark)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(Color.pageBackground)
            }
            .sheet(isPresented: $isChangingCourse) {
                CoursePickerView {
                    course = $0
                    isChangingCourse = false
                }
            }
            .navigationTitle(isWithFriends ? "With Friends" : "On Your Own")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }.font(.headline)
                }
            }
        }
    }

    private var courseCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(course.name).font(.title3.bold())
                Text("\(course.city), \(course.state)").font(.body).foregroundStyle(.softText)
            }
            Spacer()
            Button("Change") { isChangingCourse = true }
                .font(.headline).frame(minHeight: 44)
                .accessibilityLabel("Change course")
        }
        .card()
    }

    // MARK: Golfers

    @ViewBuilder private var golfers: some View {
        Text("\(store.player(store.currentUserID).name) (you)").font(.title3.bold()).card()
        ForEach(friends) { friend in
            HStack {
                Text(friend.name).font(.title3.bold())
                Spacer()
                Button("Remove") { friends.removeAll { $0 == friend } }
                    .font(.headline).frame(minHeight: 44)
                    .accessibilityLabel("Remove \(friend.name)")
            }
            .card()
        }
        if friends.count < Self.maxFriends {
            TextField("Add a friend's name", text: $name,
                      prompt: Text("Add a friend's name").foregroundStyle(.softText))
                .font(.title3)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit { if !typedName.isEmpty { add(.guest(named: typedName)) } }
                .card()
            ForEach(suggestions) { player in
                Button("Add \(player.name) from your league") { add(player) }
                    .buttonStyle(BigButtonStyle(isPrimary: false))
            }
            if !typedName.isEmpty {
                Button("Add \u{201C}\(typedName)\u{201D}") { add(.guest(named: typedName)) }
                    .buttonStyle(BigButtonStyle(isPrimary: false))
            }
        }
    }

    private func add(_ player: Player) {
        friends.append(player)
        name = ""
    }

    // MARK: Games

    @ViewBuilder private var games: some View {
        gameRow(.strokePlay)
        gameRow(.matchPlay)
        Button { isShowingOtherGames.toggle() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Other Games").font(.title3.bold())
                    Text("Wolf, Skins, Bingo Bango Bongo, Six-Six-Six").font(.body).foregroundStyle(.softText)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: isShowingOtherGames ? "chevron.up" : "chevron.down").font(.title3.bold())
            }
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Other Games")
        .accessibilityValue(isShowingOtherGames ? "Showing" : "Hidden")
        if isShowingOtherGames {
            ForEach(Game.otherGames) { gameRow($0) }
        }
    }

    private func gameRow(_ option: Game) -> some View {
        let reason = option.unavailableReason(players: golferCount, holes: holeCount)
        let isSelected = option == game
        return Button { game = option } label: {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title.bold())
                    .foregroundStyle(Color.brandGreen)
                    .opacity(reason == nil ? 1 : 0.3)
                VStack(alignment: .leading, spacing: 2) {
                    Group {
                        Text(option.title).font(.title3.bold())
                        Text(option.summary).font(.body).foregroundStyle(.softText)
                    }
                    .opacity(reason == nil ? 1 : 0.6)
                    // The reason stays at full strength so it can be read in the sun.
                    if let reason { Text(reason).font(.body.bold()) }
                    if isSelected, let note = option.trackingNote { Text(note).font(.body) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(16)
            .cardSurface(isSelected ? .brandHighlight : .white)
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.brandGreen : .clear, lineWidth: 2)
            }
            .contentShape(.rect)
        }
        .buttonStyle(UndimmedButtonStyle())
        .disabled(reason != nil)
        .accessibilityLabel([option.title, option.summary, reason].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func startRound() {
        let session = store.startCasualRound(
            course: course, holeCount: holeCount,
            players: [store.player(store.currentUserID)] + friends,
            game: isWithFriends ? game : nil)
        if let session { onStart(session) }
    }
}

/// Names the game and says what the app can't work out yet.
struct GameNote: View {
    let game: Game

    var body: some View {
        Text(game.title).font(.title2.bold())
        if let note = game.trackingNote { Text(note).font(.body) }
    }
}

/// The plain style fades everything when disabled, including the text that explains why.
private struct UndimmedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
