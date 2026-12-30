import SwiftUI

/// Search, opened from the tab bar. The page you came from stays in view behind it.
/// Typing slides up a drawer of suggestions that change with every letter.
struct SearchView: View {
    let pagePicture: UIImage?
    let isOpen: Bool
    let onOpenTournament: (Event) -> Void
    let onClose: () -> Void
    @Environment(LeagueStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var search = ""
    @State private var isTyping = false
    @State private var listHeight: CGFloat = 0
    @State private var openPlayer: Player?
    /// Room for the search field. iOS leaves space for it in the tab bar, but not when it floats above the keyboard.
    @State private var fieldRoom: CGFloat = 0

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Golfers whose own name matches come before those found through their team.
    private var players: [Player] {
        let sorted = store.players.sorted { $0.name < $1.name }
        let byName = sorted.filter { $0.name.hasWord(startingWith: query) }
        return byName + sorted.filter { !byName.contains($0) && teamName($0).hasWord(startingWith: query) }
    }
    private var tournaments: [Event] {
        store.shownTournaments.filter { "\($0.name) \($0.kindLabel)".hasWord(startingWith: query) }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { screen in
                ZStack(alignment: .bottom) {
                    page
                    if !query.isEmpty {
                        drawer(maxHeight: screen.size.height * 0.85)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .animation(.snappy(duration: 0.3), value: query.isEmpty)
            }
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        }
        .searchable(text: $search, isPresented: $isTyping, prompt: "Search")
        .autocorrectionDisabled()
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            let keyboard = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect ?? .zero
            // A connected keyboard shows only a thin strip, or nothing.
            fieldRoom = UIScreen.main.bounds.intersection(keyboard).height > 150 ? 64 : 0
        }
        // The X beside the field returns to the page.
        .onChange(of: isTyping) { if !isTyping, query.isEmpty, isOpen { onClose() } }
        .onChange(of: isOpen) { if !isOpen { search = "" } }
        .sheet(item: $openPlayer) { player in
            NavigationStack {
                PlayerDetailView(player: player)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { openPlayer = nil }.font(.body2Bold)
                        }
                    }
            }
        }
    }

    /// Tapping the page behind puts search away.
    private var page: some View {
        Color.pageBackground
            .overlay(alignment: .top) {
                if let pagePicture { Image(uiImage: pagePicture).accessibilityHidden(true) }
            }
            .overlay(alignment: .bottom) {
                // Hides the full tab bar caught in the picture, now that the tabs have slid aside.
                VStack(spacing: 0) {
                    LinearGradient(colors: [Color.pageBackground.opacity(0), Color.pageBackground], startPoint: .top, endPoint: .bottom)
                        .frame(height: 36)
                    Color.pageBackground.frame(height: 92)
                }
            }
            .ignoresSafeArea()
            .contentShape(.rect)
            .onTapGesture(perform: onClose)
            .accessibilityElement()
            .accessibilityLabel("Close search")
            .accessibilityAddTraits(.isButton)
    }

    // MARK: Suggestions

    private func drawer(maxHeight: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Suggestions").font(.body2Bold).foregroundStyle(.softText)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                ForEach(tournaments) { event in
                    row(event.name, event.kindLabel.capitalized, symbol: "flag.fill") { onOpenTournament(event) }
                }
                ForEach(players) { player in
                    row(player.name, teamName(player), symbol: "person.fill") { openPlayer = player }
                }
                if tournaments.isEmpty, players.isEmpty {
                    Text(store.isNew ? "Join a league to search for its players." : "Nothing matches \u{201C}\(query)\u{201D}.").font(.body1).padding(.vertical, 12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: min(listHeight, maxHeight - fieldRoom))
        .padding(.bottom, fieldRoom)
        .foregroundStyle(Color.brandDark)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(Color.pageBackground)
                .shadow(color: .black.opacity(0.22), radius: 16, y: -2)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func row(_ title: String, _ detail: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.body1).foregroundStyle(Color.brandGreen).frame(minWidth: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body1Bold)
                    Text(detail).font(.body2).foregroundStyle(.softText)
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityLabel("\(title), \(detail)")
    }

    private func teamName(_ player: Player) -> String { store.team(for: player.id)?.name ?? "Not in a league" }
}

private extension String {
    /// Matches from the start of any word, so "ri" finds Rivera but not Doris.
    func hasWord(startingWith typed: String) -> Bool {
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return range(of: typed, options: options.union(.anchored)) != nil || range(of: " " + typed, options: options) != nil
    }
}
