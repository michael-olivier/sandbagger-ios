import SwiftUI

@main
struct SandbaggerApp: App {
    @State private var session = DemoSession()
    /// True only when the app starts. Switching away and back leaves it false.
    @State private var isShowingSplash = !skipsSplash
    /// Home is not built until someone logs in, so nothing can be read behind the form.
    @State private var isLoggedIn = skipsSplash

    private static var skipsSplash: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-skipSplash")
        #else
        false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if isLoggedIn { RootView().id(session.visit).accessibilityHidden(isShowingSplash) }
                if isShowingSplash {
                    SplashView { mode, username, password in
                        let problem = mode == .logIn
                            ? session.logIn(username: username, password: password)
                            : session.signUp(username: username, password: password)
                        if problem == nil { isLoggedIn = true }
                        return problem
                    } onFinish: {
                        isShowingSplash = false
                    }
                }
            }
            .font(.body2)
            .environment(session)
            .environment(session.store)
        }
    }
}

struct RootView: View {
    private enum Section { case home, play, league, tournaments, settings, search }

    @State private var section = Section.home
    /// The page Search was opened from, and a picture of it to keep showing behind the search field.
    @State private var previous = Section.home
    @State private var pagePicture: UIImage?
    /// What is open in the League tab. A match being scored stays open while looking at other tabs.
    @State private var leaguePages: [LeaguePage] = []
    /// The tournament on screen. `nil` means the nearest one.
    @State private var tournamentID: String?
    @State private var tournamentPages = NavigationPath()
    /// Where to go back to when scoring stops.
    @State private var scoredFrom = Section.home

    /// Not when the app starts: that early, it makes iOS lose the app's green and tint the tabs blue.
    init() { BarTitles.useInter }

    private var selection: Binding<Section> {
        Binding { section } set: { tapped in
            if tapped == .search, section != .search {
                previous = section
                pagePicture = UIWindow.pictureOfScreen()
            }
            section = tapped
        }
    }

    var body: some View {
        // Icons are from Lucide (lucide.dev). Their license has to ship with the app: Lucide-LICENSE.txt.
        TabView(selection: selection) {
            Tab("Home", image: "TabIcons/home", value: .home) {
                HomeView { event in
                    score(event, from: .home)
                } onManage: {
                    leaguePages = [.manage]
                    section = .league
                } onManageTournament: { event in
                    open(event)
                }
            }
            if Features.casualPlay {
                Tab("Play", systemImage: "figure.golf", value: .play) { PlayView() }
            }
            Tab("League", image: "TabIcons/league", value: .league) {
                LeagueView(pages: $leaguePages) { event in
                    score(event, from: .league)
                } onFinishScoring: {
                    section = scoredFrom
                    leaguePages = []
                }
            }
            Tab("Tournaments", image: "TabIcons/tournaments", value: .tournaments) { TournamentsView(eventID: $tournamentID, pages: $tournamentPages) }
            Tab("Settings", image: "TabIcons/settings", value: .settings) { SettingsView() }
            // The search role gives it its own round button. Tapping it slides the tabs left to make room for the field.
            Tab("Search", image: "TabIcons/search", value: .search, role: .search) {
                SearchView(pagePicture: pagePicture, isOpen: section == .search) { event in
                    open(event)
                } onClose: {
                    section = previous
                }
            }
        }
    }

    /// Always the tournament itself, not a page left open on another one.
    private func open(_ tournament: Event) {
        tournamentPages = NavigationPath()
        tournamentID = tournament.id
        section = .tournaments
    }

    private func score(_ event: Event, from origin: Section) {
        scoredFrom = origin
        if leaguePages != [.scoring(event)] { leaguePages = [.scoring(event)] }
        section = .league
    }
}

private extension UIWindow {
    /// What was on screen just before the tap, exactly as it was scrolled.
    static func pictureOfScreen() -> UIImage? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) else { return nil }
        return UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: false)
        }
    }
}
