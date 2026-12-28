import Foundation

/// Parts of the app that can be switched on or off.
enum Features {
    /// Tapping your name on Home switches between made-up golfers, to show what each kind of golfer sees.
    /// Turn off before release: that tap should then open the golfer's own profile.
    static let demoProfiles = true

    /// Casual rounds: the Play tab, the casual card on Home and rounds already underway.
    /// Hidden while the prototype focuses on league and tournament play. Return `true` to bring it all back.
    static var casualPlay: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-casualPlay") // keeps the hidden screens under test
        #else
        false
        #endif
    }
}
