import SwiftUI

/// Who you are in the league and how the app treats your scores.
struct SettingsView: View {
    @Environment(LeagueStore.self) private var store

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// "Your roles: Player and Director", then who to ask about the league.
    private var leagueDetail: String {
        let mine = store.roles(in: store.league), titles = LeagueRole.allCases.filter(mine.contains).map(\.title)
        return "Your \(titles.count == 1 ? "role" : "roles"): \(titles.formatted(.list(type: .and)))\nLeague director: \(store.league.director)"
    }

    var body: some View {
        let me = store.me
        NavigationStack {
            Page {
                Text("Your profile").font(.title2.bold())
                NavigationLink(value: me) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(me.name).font(.title3.bold())
                            Text(store.isInLeague ? store.place(of: me.id) : "Not in a league").font(.body).foregroundStyle(.softText)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.headline).accessibilityHidden(true)
                    }
                    .card()
                    .contentShape(.rect)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
                if store.isInLeague { note(store.league.name, leagueDetail) }
                note("Handicap", "GHIN is not connected yet, so handicaps are samples.")
                note("Your scores", "Scores you enter are saved only on this phone.")
                Text("Sandbagger \(version)").font(.callout).foregroundStyle(.softText)
            }
            .navigationTitle("Settings")
            .navigationDestination(for: Player.self) { PlayerDetailView(player: $0) }
        }
    }

    private func note(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.title3.bold())
            Text(detail).font(.body)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}
