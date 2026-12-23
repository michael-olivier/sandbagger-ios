# Sandbagger iOS

Native SwiftUI golf league app. Read `docs/BRIEF.md` for users, MVP scope and scoring assumptions.

- Users range from 20 to 80 and hold the phone in bright sun. Primary controls are at least 60pt, text is high contrast, and every screen must work at large Dynamic Type sizes.
- Every hole is suggested at par, but counts only once the user saves it.
- Leaderboards show submitted scorecards only. No live scoring.
- Keep scoring math in `Sandbagger/Scoring`, free of UI, and covered by tests.
- New files in `Sandbagger/`, `SandbaggerTests/` and `SandbaggerUITests/` are picked up by Xcode automatically; don't add them to the project file.

Test: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project Sandbagger.xcodeproj -scheme Sandbagger -destination 'platform=iOS Simulator,name=iPhone 17'`
