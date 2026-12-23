# Sandbagger for iOS

A dead-simple golf league and tournament app. See the [product brief](docs/BRIEF.md).

## Run it
Open `Sandbagger.xcodeproj` in Xcode 26 or later, pick an iPhone simulator, and press **Cmd-R**. **Cmd-U** runs the tests.

- SwiftUI, Swift 6, iOS 18 and later, iPhone only, no third-party packages.
- All players, scores and handicaps are fake. Scores you enter are saved only on that device.

## Where things live
| Folder | What it holds |
|---|---|
| `Sandbagger/Models` | Players, teams, events, scorecards |
| `Sandbagger/Scoring` | Handicap, points and leaderboard math (no UI) |
| `Sandbagger/Data` | Sample data, fake GHIN, saving to disk |
| `Sandbagger/Views` | Screens and shared styles |
| `SandbaggerTests` | Tests for scoring and saving |
| `SandbaggerUITests` | Plays a full round through the real screens |

Real GHIN data will replace `MockHandicapService` behind the `HandicapService` protocol.
