import Foundation
import Observation

/// Made-up golfers that show what Home looks like for different kinds of people.
enum DemoProfile: String, CaseIterable, Identifiable, Sendable {
    case leagueAndTournament, leagueOnly, justJoined, tournamentOnly, looking, director, tournamentDirector
    /// Someone who used Sign Up. Not one of the made-up golfers.
    case signedUp

    static let demos = allCases.filter { $0 != .signedUp }

    var id: Self { self }

    var playerID: String {
        switch self {
        case .leagueAndTournament: "p0"
        case .leagueOnly: "p2"
        case .justJoined: "p7"
        case .tournamentOnly: "p16"
        case .looking: "p17"
        case .director: SampleData.director.id
        case .tournamentDirector: SampleData.tournamentDirector.id
        case .signedUp: "me"
        }
    }

    var summary: String {
        switch self {
        case .leagueAndTournament: "Plays in a league and directs it, with two tournaments coming up"
        case .leagueOnly: "In a league, no tournament"
        case .justJoined: "Just joined a league, first time in the app"
        case .tournamentOnly: "Plays one tournament a year"
        case .looking: "Looking for a league to join"
        case .director: "Directs a league, but doesn't play in it"
        case .tournamentDirector: "Directs tournaments: players, teams and payments"
        case .signedUp: "Just signed up"
        }
    }

    /// Already playing in the league the first time the app opens.
    var startsInLeague: Bool { self == .leagueAndTournament || self == .leagueOnly }
}

/// FAKE log in for the made-up golfers: nothing is sent, saved or kept secret.
/// Real accounts will need a server.
enum DemoLogin {
    static let password = "golf"

    static var usernames: [String] { DemoProfile.demos.map(username) }

    static func profile(username typed: String, password: String) -> DemoProfile? {
        guard password == Self.password else { return nil }
        let name = typed.trimmingCharacters(in: .whitespaces).lowercased()
        return DemoProfile.demos.first { username($0) == name }
    }

    private static func username(_ profile: DemoProfile) -> String {
        (SampleData.everyone + [SampleData.director, SampleData.tournamentDirector]).first { $0.id == profile.playerID }?.firstName.lowercased() ?? ""
    }
}

/// Which demo golfer is using the app. Each one keeps their own scores.
@MainActor @Observable
final class DemoSession {
    private(set) var store: LeagueStore
    /// Changes whenever the app should start fresh on Home.
    private(set) var visit = UUID()
    private var accounts = PhoneAccounts(isTemporary: testFolder != nil)

    private static let key = "demoProfile"
    #if DEBUG
    /// UI tests start with a clean slate and never touch saved scores or the chosen profile.
    private static let testFolder: URL? = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        ? .temporaryDirectory.appending(path: UUID().uuidString) : nil
    #else
    private static let testFolder: URL? = nil
    #endif

    init() {
        let saved = Self.testFolder == nil
            ? UserDefaults.standard.string(forKey: Self.key)
            : UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)[Self.key] as? String
        let profile = Features.demoProfiles ? DemoProfile.demos.first { $0.rawValue == saved } : nil
        store = Self.makeStore(profile ?? .leagueAndTournament)
    }

    /// Returns what went wrong, or nil once the golfer is logged in.
    func logIn(username: String, password: String) -> String? {
        if let profile = DemoLogin.profile(username: username, password: password) {
            change(to: profile)
        } else if let name = accounts.logIn(username, password) {
            open(accountNamed: name)
        } else {
            return "That username and password don't match. Check them and try again."
        }
        return nil
    }

    func signUp(username: String, password: String) -> String? {
        if DemoLogin.usernames.contains(username.lowercased()) || accounts.exists(username) {
            return "That username is taken. Try another one."
        }
        guard accounts.create(username, password) else { return "Your account could not be saved on this phone." }
        open(accountNamed: username)
        return nil
    }

    private func open(accountNamed name: String) {
        store = Self.makeStore(.signedUp, name: name)
        visit = UUID()
    }


    func change(to profile: DemoProfile) {
        guard profile != store.profile else { return }
        if Self.testFolder == nil { UserDefaults.standard.set(profile.rawValue, forKey: Self.key) }
        store = Self.makeStore(profile)
        visit = UUID()
    }

    /// Clears this golfer's scores and league connection, to show the profile again from the beginning.
    func startOver() {
        store.deleteSavedData()
        store = Self.makeStore(store.profile, name: store.me.name)
        visit = UUID()
    }

    /// The name matters only for someone who signed up. The made-up golfers have their own.
    private static func makeStore(_ profile: DemoProfile, name: String = "") -> LeagueStore {
        let folder = testFolder ?? .applicationSupportDirectory
        if profile == .signedUp {
            let safeName = name.lowercased().addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "golfer"
            return LeagueStore(
                profile: profile, name: name, fileURL: folder.appending(components: "profiles", "signedUp", safeName, "scorecards.json"))
        }
        // The first profile keeps the file the app has always used.
        let own = profile == .leagueAndTournament ? folder : folder.appending(path: "profiles/\(profile.rawValue)")
        return LeagueStore(profile: profile, fileURL: own.appending(path: "scorecards.json"))
    }
}
