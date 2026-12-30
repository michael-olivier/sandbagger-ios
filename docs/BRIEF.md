# Sandbagger: product brief

**One line:** the golf league and tournament app that anyone aged 20 to 80 can use without help.

**Guiding principle:** clarity and transparency. It is always clear how to use the app, and how every result came about, including any change made afterwards.

## Who it's for
1. **League players** with a weekly schedule set by a league director or course. Comfort with technology varies widely.
2. **Tournament players** who may rarely play or keep score.
3. **Everyday golfers** who want one app for their own rounds and rounds with friends. (Hidden for now: the prototype covers league and tournament play only.)

## What must be better than Golf Genius
- Finding things: four fixed tabs (Home, League, Tournaments, Settings) and a separate Search button. Home greets you, shows your handicap, last round and next round, then what is coming up: the nearest event with one button to start, resume or read about it, and smaller cards for the rest. Scores open on the day of the round. League shows your team, the whole league's results week by week, and the standings; tapping a match, golfer or team explains the numbers. League Rules and Contact League are at the bottom. Tournaments is laid out the same way, with your round or team, the leaderboard and the players; arrows move between tournaments. Search opens over the current page and suggests players, teams and tournaments as you type.
- Plain language: every score and point can be explained in a sentence.
- Suggested scoring: every hole starts at par, then tap up or down.
- Built for outdoors: high contrast, very large buttons, readable in bright or low sun.

## MVP
| Feature | Status |
|---|---|
| Score entry for yourself or your group, starting at par | Starter version |
| Weekly league scoreboard, submitted cards only | Starter version |
| Season standings | Starter version |
| Tournaments: a true one (net scores with handicaps) and a fundraiser (teams of four, best ball, no handicaps) | Built, sample data |
| Player handicaps, rounds played, recent scores | Starter version, fake data |
| League and tournament rules | Placeholder text |
| Casual rounds, alone or with friends | Built, then hidden for now: course drawer (nearby, recent, favorites, search) with sample Colorado courses, gross scores, saved on one phone |
| Games with friends (Match Play, Wolf, Skins, Bingo Bango Bongo, Six-Six-Six) | Hidden for now. Can be chosen, limited by group size. Results are not worked out yet |
| Sending scores to GHIN | Not started, will be faked first |
| Tournament director: adds players, makes teams, records entry fees and refunds | Built, saved on the phone only. No real charges, and golfers don't see the changes until there is a backend |
| Creating a tournament, joining one with a code, and paying in the app | Not started, needs a backend |
| Demo profiles (tap the greeting or avatar on Home): league and tournament, league only, just joined, tournament only, looking for a league, directing a league, directing tournaments | Built for showing the prototype. Turn off with `Features.demoProfiles` |
| Stopping a round: keep scoring, finish later, or delete the scores | Built |
| Directing a league: golfer list, join requests, missing scores, this week's substitutes, corrections to submitted scores. One person can both play and direct | Built with sample requests, nothing is sent |
| Connecting to a league with a code from the director | Works with one sample code, nothing is sent |
| Finding and asking to join local leagues | Made-up leagues, nothing is sent |
| Log in and sign up (below the logo, each time the app starts) | Works with sample golfers and accounts kept on one phone, no server |
| Accounts and shared data between phones | Not started, needs a backend |

## Later
Live scoring, Android, a player website, an admin website for directors, real GHIN access.

## Rules the starter app assumes (please confirm)
Carried over from the `golf-league-app` web prototype:
- Every league and tournament sets its own format. The main example is match play over 9 holes with two-player teams. Net stroke play also works (`LeagueFormat`).
- True tournaments rank golfers by net score. Fundraisers rank teams by gross best ball: the lowest score on each hole, no handicaps (`TournamentFormat`). A team is ranked once all its scores are submitted. Scrambles aren't built.
- Each team has an A player and a B player. A plays A, B plays B.
- The higher handicap gets strokes: the difference between the two 9-hole handicaps, one per hole, starting at the hardest hole being played by the course's stroke index. A 12.1 against an 8.3 gets 2.
- Strokes are shown as small green dots beside a golfer's name, one each. More than 5 show as one dot and a number. While scoring, only that hole's strokes show. On the scorecard every score keeps room for a dot underneath, so they all line up.
- Each golfer plays men's or women's par and hole handicaps (`Tees`). In the sample league the B players play women's. Handicaps still use one course rating for everyone; real ones differ by tees.
- Three points per match: one for each golfer who wins more holes than their opponent, one for the team that wins more holes in all. (Confirmed.)
- A tie gives each side half a point. (Confirmed.)
- The 9-hole handicap is half the 18-hole course handicap, rounded. Official calculations use separate 9-hole ratings.

League scoring opens inside the League tab. Dots show who won each hole, handicap strokes included. The highest score on a league hole is double par.
