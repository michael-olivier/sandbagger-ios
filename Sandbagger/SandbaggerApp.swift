import SwiftUI

@main
struct SandbaggerApp: App {
    @State private var store = makeStore()

    /// UI tests start with a clean slate and never touch saved scores.
    private static func makeStore() -> LeagueStore {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
            return LeagueStore(fileURL: .temporaryDirectory.appending(path: "\(UUID().uuidString)/scorecards.json"))
        }
        #endif
        return LeagueStore()
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(store)
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") { HomeView() }
            Tab("Leaders", systemImage: "trophy.fill") { LeadersView() }
            Tab("Players", systemImage: "person.2.fill") { PlayersView() }
            Tab("Rules", systemImage: "book.fill") { RulesView() }
        }
    }
}
