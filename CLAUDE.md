# Sandbagger iOS

Native SwiftUI golf league app. Read `docs/BRIEF.md` for users, MVP scope and scoring assumptions.

- Users range from 20 to 80 and hold the phone in bright sun. Primary controls are at least 60pt (Figma's 32pt `SmallButtonStyle` is for cards with several buttons, and reaches further than it shows), text is high contrast, and every screen must work at large Dynamic Type sizes.
- The guiding principle is clarity and transparency: how to use the app is obvious, and everyone can see how a result came about, who changed it and why.
- Colors and type follow the Figma design system: https://www.figma.com/design/FDx8N85XgOsqov2yj1lVmt/Sandbagger-App?node-id=379-15717. `Theme.swift` holds its palette, what each color is for, and the text styles (`.heading1` to `.smallPrint`, all Inter). Use those names in screens, never a raw color, `.title2` or `.system` text.
- White cards on a #F9F9F9 page, with dark green text and round-ended green buttons. The app is light mode only.
- Casual play is hidden, not deleted: see `Sandbagger/Features.swift`. UI tests show it with `-casualPlay`.
- Log in is fake (`DemoLogin` picks a demo golfer, `PhoneAccounts` keeps sign ups on the phone). UI tests skip it and the splash with `-skipSplash`.
- One person can hold several roles, each in one league: `LeagueStore.roles(in:)`. Use `playsInLeague` for matches and `isDirector` for Manage League. `isInLeague` means either.
- A substitute replaces the absent golfer's ID in that week's `Event` (`Event.substituting`). Read weeks from `store.weeks`, not `SampleData.leagueWeeks`, and handicaps from `store.indexes`.
- Only a director changes a submitted league score (`LeagueStore.correctScore`). Changes are never erased: each keeps who, why, before and after (`ScoreCorrections.swift`). Both teams are told on Home, and results, standings and the scorecard show the adjustment.
- The League tab opens with the golfer's match (`MatchupCard`) from Not started to Live to Complete. Live means scores on this phone. It shows no "2UP" for the team, because each pair plays its own match.
- Leaving a round asks first. Finish Later keeps a changed but unsaved hole as a draft; it still doesn't count.
- Every hole is suggested at par, but counts only once the user saves it.
- Leaderboards show submitted scorecards only. No live scoring.
- Keep scoring math in `Sandbagger/Scoring`, free of UI, and covered by tests.
- `web/` is a hand-made browser copy of the app. Repeat every screen, scoring or sample data change there; see `web/README.md`.
- New files in `Sandbagger/`, `SandbaggerTests/` and `SandbaggerUITests/` are picked up by Xcode automatically; don't add them to the project file.

Test: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project Sandbagger.xcodeproj -scheme Sandbagger -destination 'platform=iOS Simulator,name=iPhone 17'`
