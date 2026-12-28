# Sandbagger: V2 - iOS Swift App

A dead-simple golf league and tournament app, built as a native iPhone app. This is the second prototype. See the [product brief](docs/BRIEF.md).

**[Try it in your browser](https://michael-olivier.github.io/sandbagger-ios/)** (a web preview that mirrors the iPhone app)

| Home | Scoring | Scorecard | Standings |
|---|---|---|---|
| ![Home](docs/screenshots/home.png) | ![Scoring](docs/screenshots/scoring.png) | ![Scorecard](docs/screenshots/scorecard.png) | ![Standings](docs/screenshots/standings.png) |

## Versions
| Version | What it is |
|---|---|
| **V2 - iOS Swift App** | This repository |
| V1 - Web App | [golf-league-app](https://github.com/michael-olivier/golf-league-app) ([try it](https://michael-olivier.github.io/golf-league-app/)) |

## Run it
Open `Sandbagger.xcodeproj` in Xcode 26 or later, pick an iPhone simulator, and press **Cmd-R**. **Cmd-U** runs the tests.

- SwiftUI, Swift 6, iOS 18 and later, iPhone only, no third-party packages.
- Casual rounds are built but hidden for now. The switch is in `Sandbagger/Features.swift`.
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
| `web` | [Web preview](web/README.md) of the app, published with GitHub Pages |

Real GHIN data will replace `MockHandicapService` behind the `HandicapService` protocol.
