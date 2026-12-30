// The golf half of the web preview: sample data, scoring and saved scores. No screens.
// A port of Sandbagger/Models, Scoring and Data. web/tests checks it against results exported from the Swift code.

// MARK: Sample data

const ROSTER = [
  ['Aces', 'Michael Olivier', 'Sarah Chen'], ['Birdie Hunters', 'Tom Bradley', 'Anna Reyes'],
  ['Pin Seekers', 'James Park', 'Lisa Morgan'], ['Green Jackets', 'Dave Wilson', 'Kate Nguyen'],
  ['Fairway Finders', 'Carlos Rivera', 'Megan Brooks'], ['Mulligan Crew', 'Brian Stone', 'Kelly Watts'],
  ['Cart Path Only', 'Sean Walsh', 'Erin Doyle'], ['Tin Cup', 'Cole Bennett', 'Sienna Flores'],
];
const INDEXES = [4.1, 12.4, 8.1, 15.2, 6.8, 18.3, 11.0, 22.5, 9.4, 14.0, 16.7, 25.1, 7.7, 19.6, 13.2, 28.4, 20.3, 17.5];

const person = (id, name, tees = 'mens') => ({ id, name, tees, firstName: name.split(' ')[0] });
/** The A player is first on each team and plays men's par. The B player plays women's. */
const leaguePlayers = ROSTER.flatMap(([, a, b], i) => [person(`p${i * 2}`, a), person(`p${i * 2 + 1}`, b, 'womens')]);
const everyone = [...leaguePlayers, person('p16', 'Walt Hayes'), person('p17', 'Jordan Ellis')];
/** Runs the league but doesn't play, so there is no team, handicap or scorecard. */
const director = person('p18', 'Pat Morgan');
/** Runs tournaments, and isn't in the league or playing. */
const tournamentDirector = person('p21', 'Maria Santos');
/** Who runs which league. Playing in a league comes from its golfer list. */
const directorsOf = { 'Sandbagger League': ['p0', 'p18'] };
/** On the golfer list, but hasn't connected in the app yet. */
export const notConnected = ['p7'];
export const joinRequests = [
  { id: 'nina', name: 'Nina Patel', handicap: 14.2, message: 'I can play every week.', tees: 'womens' },
  { id: 'greg', name: 'Greg Holt', handicap: 21.6, message: 'I played here two summers ago.' },
];
/** In the league without a team. They fill in when someone can't play. Join requests can be added to them. */
const regularSubstitutes = [person('p19', 'Dana Cole', 'womens'), person('p20', 'Ray Simmons')];
const possibleSubstitutes = [...regularSubstitutes, ...joinRequests.map(r => person(r.id, r.name, r.tees))];
const substituteIndexes = { p19: 10.5, p20: 17.0, ...Object.fromEntries(joinRequests.map(r => [r.id, r.handicap])) };
export const teams = ROSTER.map(([name], i) => ({ id: `t${i}`, name, playerIDs: [`p${i * 2}`, `p${i * 2 + 1}`] }));

const PARS = [4, 5, 4, 3, 4, 4, 3, 5, 4, 4, 3, 5, 4, 4, 3, 4, 5, 4];
const WOMENS_PARS = [4, 4, 4, 3, 4, 4, 3, 4, 4, 4, 3, 5, 4, 4, 3, 4, 4, 4];
const STROKE_INDEXES = [7, 3, 11, 15, 1, 9, 17, 5, 13, 8, 16, 2, 10, 4, 18, 6, 12, 14];
const HOLES = PARS.map((par, i) => ({ number: i + 1, par, womensPar: WOMENS_PARS[i], strokeIndex: STROKE_INDEXES[i] }));
const course = { name: 'Oakmont Valley GC', rating: 71.2, slope: 132 };

export const league = { name: 'Sandbagger League', director: 'Pat Morgan', code: 'GOLF26', contact: 'text message' };
export const localLeagues = [
  ['Aurora After Work', 'Sam Ortiz', 'Cottonwood Creek GC', 'Aurora', 'Wednesdays, 5:00 PM', '9 holes, play your own score', 6],
  ['Boulder Bend Scramble', 'Alex Kim', 'Boulder Bend GC', 'Boulder', 'Thursdays, 5:15 PM', '9 holes, four-player teams', 1],
  ['Foothills Early Birds', 'Lee Harmon', 'Foothills Ridge GC', 'Golden', 'Fridays, 7:30 AM', '18 holes, ages 55 and up', 2],
  ['Lakewood Nine and Dine', 'Chris Dunn', 'Pinehurst Links', 'Lakewood', 'Tuesdays, 5:30 PM', '9 holes, two-player teams', 4],
  ['Prairie Wind New Golfers', 'Robin Vance', 'Prairie Wind GC', 'Broomfield', 'Mondays, 6:00 PM', '9 holes, beginners welcome', 8],
].map(([name, director, courseName, city, schedule, format, spots]) => ({ name, director, courseName, city, schedule, format, spots }));

const day = (offset, hour = 12, minute = 0) => {
  const d = new Date();
  return new Date(d.getFullYear(), d.getMonth(), d.getDate() + offset, hour, minute);
};
const week = (number, pairs, extra = {}) => ({
  id: `week${number}`, name: `Week ${number}`, kind: 'league', date: day((number - 4) * 7, 16, 10), course, holeCount: 9,
  playerIDs: leaguePlayers.map(p => p.id),
  matchups: pairs.map(([h, a]) => ({ id: `w${number}-${h}-${a}`, home: teams[h], away: teams[a] })), ...extra,
});
/** Weeks 1 to 3 are finished. Week 4 is the one to score. */
export const regularWeeks = [
  week(1, [[0, 1], [2, 3], [4, 5], [6, 7]]), week(2, [[0, 2], [1, 3], [4, 6], [5, 7]]),
  week(3, [[0, 3], [1, 2], [4, 7], [5, 6]]), week(4, [[0, 4], [1, 5], [2, 6], [3, 7]]),
];
const comingWeeks = [
  week(5, [[0, 5], [1, 4], [2, 7], [3, 6]], { isBackNine: true, sideGame: 'Closest to the Pin on 11 & 15' }),
  week(6, [[0, 6], [1, 7], [2, 4], [3, 5]], { sideGame: 'Longest Drive on 8' }),
  week(7, [[0, 7], [1, 6], [2, 5], [3, 4]], { isBackNine: true, sideGame: 'Fewest Putts' }),
];
/** PLACEHOLDER rules. The league director will supply the real ones. */
export const localRules = [
  ["Lost ball or out of bounds", "Drop where the ball was lost or went out, add 2 strokes and play on. You don't go back to hit again (stroke and distance)."],
  ["Most strokes on a hole", "Pick up once you reach double par. That is the highest score that counts."],
  ["Short putts", "A putt inside the length of the putter grip is good. Pick it up and add 1 stroke."],
  ["Moving the ball", "In the fairway you may lift, clean and place the ball within one club length, no closer to the hole."],
  ["Points", "Each match is worth 3 points: 1 for each golfer who wins more holes than their opponent, and 1 for the team that wins more holes in all. A tie is worth half a point each."],
  ["Can't play?", "Tell the league director, who can name a substitute. The points still go to your team."],
  ["Rain", "If the course closes, the match is postponed. The two teams agree on a new day."],
];
/** One match rained out in week 1, to show what a makeup looks like. It has no scores. */
const postponed = [{ event: 'week1', matchup: 'w1-0-1', reason: 'Rain closed the course.' }];
/** What golfers write to their director about. Each starts the message for them. */
export const contactTopics = {
  'Update a score': week => `A score needs to be updated.\n${week}\nGolfer:\nHole:\nCorrect score:`,
  'Report a conflict': () => "I have a conflict and can't play on ",
  'Schedule a makeup': () => 'Our match still has to be made up. We can play on ',
  'Something else': () => '',
};
/** A true tournament: everyone plays their own round, and handicaps count. */
const classic = {
  id: 'classic', name: 'Sandbagger Classic', kind: 'tournament', date: day(0, 17, 30), course, holeCount: 18, matchups: [],
  playerIDs: [...leaguePlayers.map(p => p.id).filter(id => id !== 'p2' && id !== 'p7'), 'p16'],
  format: 'net', teams: [], director: tournamentDirector, entryFee: 40,
};
/** A fundraiser: teams of four, and no handicaps. Only the team's lowest score on each hole counts. */
const fundraiser = {
  id: 'kids', name: 'Fore the Kids', kind: 'tournament', date: day(0, 18, 0), course, holeCount: 18, matchups: [],
  format: 'bestBall', director: tournamentDirector, entryFee: 100, cause: 'Junior golf lessons',
  teams: [
    ['The Fairway Four', 'p0', 'p1', 'p4', 'p5'], ['Main Street Hardware', 'p3', 'p6', 'p8', 'p19'],
    ['Sand Trap Cafe', 'p9', 'p10', 'p11', 'p12'], ['Par-Tee People', 'p13', 'p14', 'p15', 'p20'],
  ].map(([name, ...playerIDs], i) => ({ id: `f${i}`, name, playerIDs })),
};
fundraiser.playerIDs = fundraiser.teams.flatMap(t => t.playerIDs);
export const tournaments = [classic, fundraiser];
/** Still being set up: two players have no team, and three haven't paid. No scores yet. */
export const comingFundraiser = {
  id: 'shelter', name: 'Swing for Shelter', kind: 'tournament', date: day(21, 9, 0), course, holeCount: 18, matchups: [],
  format: 'bestBall', director: tournamentDirector, entryFee: 100, cause: 'The animal shelter',
  playerIDs: ['p3', 'p6', 'p9', 'p10', 'p11', 'p12', 'p13', 'p14', 'p15'],
  teams: [{ id: 's0', name: 'Rough Riders', playerIDs: ['p3', 'p6', 'p9', 'p10'] }, { id: 's1', name: 'Bogey Bunch', playerIDs: ['p11', 'p12', 'p13'] }],
};
export const teamSize = 4;
export const methods = ['cash', 'check', 'card'];
/** Made-up entry fees. Everyone has paid except these golfers. */
const samplePayments = [[classic, ['p16']], [fundraiser, ['p20']], [comingFundraiser, ['p12', 'p13', 'p15']]].flatMap(([event, owing]) =>
  event.playerIDs.filter(id => !owing.includes(id)).map((id, i) => ({
    event: event.id, player: id, kind: 'payment', amount: event.entryFee, method: methods[i % 3], director: tournamentDirector.id, date: day(-3 - (i % 4)).toISOString(),
  })));
const events = [...regularWeeks, ...tournaments];

export const profiles = [
  ['leagueAndTournament', 'p0', 'Plays in a league and directs it, with two tournaments coming up'],
  ['leagueOnly', 'p2', 'In a league, no tournament'],
  ['justJoined', 'p7', 'Just joined a league, first time in the app'],
  ['tournamentOnly', 'p16', 'Plays one tournament a year'],
  ['looking', 'p17', 'Looking for a league to join'],
  ['director', 'p18', "Directs a league, but doesn't play in it"],
  ['tournamentDirector', 'p21', 'Directs tournaments: players, teams and payments'],
].map(([id, playerID, summary]) => ({ id, playerID, summary, name: [...everyone, director, tournamentDirector].find(p => p.id === playerID).name }));

// MARK: Scoring

const total = payments => payments.reduce((n, p) => n + (p.kind === 'payment' ? p.amount : -p.amount), 0);
const sum = list => list.reduce((a, b) => a + b, 0);
/** Swift rounds halves away from zero. `Math.round` rounds them up. */
const round = x => Math.sign(x) * Math.round(Math.abs(x));

export const holesOf = event => (event.isBackNine ? HOLES.slice(-event.holeCount) : HOLES.slice(0, event.holeCount));
export const parsFor = (event, player) => holesOf(event).map(h => (player.tees === 'womens' ? h.womensPar : h.par));
export const parFor = (event, player) => sum(parsFor(event, player));

export const coursePar = sum(PARS);
export const teamOf = (event, id) => event.teams?.find(t => t.playerIDs.includes(id));
export const isTeamEvent = event => event.format === 'bestBall';
/** The lowest score on each hole. `null` where nobody has one yet. */
export const bestBall = cards => (cards[0] ?? []).map((_, i) => { const all = cards.map(c => c[i]).filter(x => x != null); return all.length ? Math.min(...all) : null; });

function courseHandicap(index, event) {
  const full = round(index * course.slope / 113 + (course.rating - sum(PARS)));
  return event.holeCount === 9 ? round(full / 2) : full;
}

export function toPar(score, par) {
  const d = score - par;
  return d === 0 ? 'E' : d > 0 ? `+${d}` : `${d}`;
}

export function holeName(strokes, par) {
  if (strokes === 1) return 'Hole in one';
  const d = strokes - par;
  if (d <= -3) return 'Albatross';
  return { '-2': 'Eagle', '-1': 'Birdie', 0: 'Par', 1: 'Bogey', 2: 'Double bogey', 3: 'Triple bogey' }[d] ?? `${d} over par`;
}

export const ordinal = n => `${n}${n % 100 >= 11 && n % 100 <= 13 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] ?? 'th'}`;

export function pointsLabel(points) {
  const whole = Math.floor(points);
  return points > whole ? (whole ? `${whole}½` : '½') : `${whole}`;
}

/** The higher handicap gets the difference, one stroke at a time, starting on the hardest hole being played. */
function strokesFor(handicap, opponent, holes) {
  const extra = Math.max(0, handicap - opponent);
  return holes.map(hole => {
    const harder = holes.filter(h => h.strokeIndex < hole.strokeIndex).length;
    return Math.floor(extra / holes.length) + (harder < extra % holes.length ? 1 : 0);
  });
}

/** A finished card. A small repeatable number generator keeps sample scores the same on every visit. */
function finishedCard(event, playerID) {
  const golfers = [...everyone, ...regularSubstitutes], seat = golfers.findIndex(p => p.id === playerID);
  let state = BigInt(seat * 31 + events.indexOf(event) * 101 + 7);
  const next = limit => {
    state = BigInt.asUintN(64, state * 6364136223846793005n + 1442695040888963407n);
    return Number((state >> 33n) % BigInt(limit));
  };
  const strokes = parsFor(event, golfers[seat]);
  const extra = courseHandicap(INDEXES[seat] ?? substituteIndexes[playerID], event) + next(7) - 2;
  for (let i = 0; i < extra; i++) strokes[next(strokes.length)] += 1;
  return { strokes, submittedAt: event.date.toISOString() };
}
const finishedCards = Object.fromEntries(events.flatMap(e => e.playerIDs.map(id => [`${e.id}/${id}`, finishedCard(e, id)])));

/** FAKE handicaps. Nothing here comes from GHIN. */
function handicapRecord(seat) {
  const index = INDEXES[seat];
  return {
    index, lowIndex: index - (seat % 4) * 0.6, change: [-0.2, 0.3, 0, -0.5][seat % 4], roundsThisYear: 5 + (seat * 7) % 23,
    recentRounds: [0, 1, 2, 3, 4].map(i => ({
      date: day(-(6 + i * 9), new Date().getHours(), new Date().getMinutes()),
      courseName: i % 2 ? 'Pinehurst Links' : 'Oakmont Valley GC', par: 72,
      score: 72 + round(index) + [2, 5, -1, 4, 7][(i + seat) % 5],
    })),
  };
}

export const list = (items, type = 'conjunction') => new Intl.ListFormat('en-US', { type }).format(items);
export const pairings = m => m.home.playerIDs.map((home, i) => ({ home, away: m.away.playerIDs[i] }));
export const inMatch = m => [...m.home.playerIDs, ...m.away.playerIDs];
export const isOpenForScoring = event => day(0, 0) >= new Date(event.date.getFullYear(), event.date.getMonth(), event.date.getDate());

/** The same event with substitutes in the absent golfers' places, by player ID. */
function substituting(event, substitutes = {}) {
  if (!Object.keys(substitutes).length) return event;
  const swap = ids => ids.map(id => substitutes[id] ?? id), team = t => ({ ...t, playerIDs: swap(t.playerIDs) });
  return { ...event, playerIDs: swap(event.playerIDs), matchups: event.matchups.map(m => ({ ...m, home: team(m.home), away: team(m.away) })) };
}

/** Why a director changed a submitted score. */
export const reasons = ['Wrong number entered', 'Penalty strokes missed', 'Rules decision'];
/** One change from last week, so every demo golfer can see what an adjusted match looks like. James's card already includes it. */
const sampleCorrections = [
  { id: 'sample', event: 'week3', player: 'p4', hole: 1, from: 5, to: 6, reason: reasons[1], director: director.id, date: day(-6, 9, 0).toISOString() },
];

// MARK: Store

/** Everything the screens show for one golfer. Scores are kept only in this browser. */
export class Store {
  /** `name` is set only for someone who signed up. `storage` has localStorage's getItem, setItem and removeItem. */
  constructor(profileID, { name, storage } = {}) {
    this.profile = profiles.find(p => p.id === profileID) ?? null;
    this.newGolfer = this.profile ? null : person('me', name ?? '');
    this.userID = this.profile?.playerID ?? 'me';
    this.storage = storage;
    this.key = `sandbagger-v2/${this.profile ? profileID : `signedUp/${(name ?? '').toLowerCase()}`}`;
    this.saveError = null;
    this.cards = {};
    this.isConnected = false;
    this.requested = [];
    /** Scores changed on a hole but not saved when the golfer stopped, by event and then hole. */
    this.drafts = {};
    /** The director's answers to people who asked to join: added or declined. */
    this.answers = {};
    /** Who is filling in for whom: event, then the absent golfer, then the substitute. */
    this.substitutions = {};
    /** Scores this director changed after they were submitted, oldest first, and the changes this golfer has read about. */
    this.changes = [];
    this.read = [];
    /** What a tournament director changed: who is in and on which team, golfers they typed in, and payments, oldest first. */
    this.setups = {};
    this.newGolfers = [];
    this.payments = [];
    this.useSubstitutes();
    try {
      const saved = JSON.parse(storage?.getItem(this.key) ?? 'null');
      if (saved) ({ cards: this.cards = {}, isConnected: this.isConnected = false, requested: this.requested = [], drafts: this.drafts = {}, answers: this.answers = {}, substitutions: this.substitutions = {}, changes: this.changes = [], read: this.read = [], setups: this.setups = {}, newGolfers: this.newGolfers = [], payments: this.payments = [] } = saved);
      this.useSubstitutes();
    } catch {
      this.saveError = 'Your saved scores could not be opened.';
    }
  }

  save() {
    try {
      this.storage?.setItem(this.key, JSON.stringify({ cards: this.cards, isConnected: this.isConnected, requested: this.requested, drafts: this.drafts, answers: this.answers, substitutions: this.substitutions, changes: this.changes, read: this.read, setups: this.setups, newGolfers: this.newGolfers, payments: this.payments }));
      this.saveError = null;
    } catch {
      this.saveError = 'Your scores could not be saved in this browser.';
    }
  }
  /** The weeks as they are being played, with this week's substitutes in place. */
  useSubstitutes() { this.weeks = regularWeeks.map(w => substituting(w, this.substitutions[w.id])); }
  erase() { try { this.storage?.removeItem(this.key); } catch { /* nothing was saved */ } }

  player(id) { return id === 'me' && this.newGolfer ? this.newGolfer : [...everyone, director, tournamentDirector, ...possibleSubstitutes, ...this.newGolfers].find(p => p.id === id); }
  team(id) { return teams.find(t => t.playerIDs.includes(id)); }
  /** Their team, or their role when they don't play. */
  place(id) { return id === tournamentDirector.id ? 'Tournament director' : this.substitutes.some(p => p.id === id) ? 'Substitute' : this.team(id)?.name ?? (directorsOf[league.name].includes(id) ? 'League director' : 'Not in a league'); }
  index(id) {
    const seat = everyone.findIndex(p => p.id === id);
    return seat < 0 ? substituteIndexes[id] ?? this.newGolfers.find(p => p.id === id)?.handicap ?? undefined : INDEXES[seat];
  }
  handicap(id) {
    const seat = everyone.findIndex(p => p.id === id);
    return seat < 0 ? null : handicapRecord(seat);
  }
  get me() { return this.player(this.userID); }

  // Belonging
  /** What this person does in a league: player, director or both. Each role belongs to one league. */
  roles(leagueName = league.name) {
    const plays = leagueName === league.name && (['leagueAndTournament', 'leagueOnly'].includes(this.profile?.id) || this.isConnected);
    return [...(plays ? ['player'] : []), ...(directorsOf[leagueName]?.includes(this.userID) ? ['director'] : [])];
  }
  get isInLeague() { return this.roles().length > 0; }
  get playsInLeague() { return this.roles().includes('player'); }
  get isDirector() { return this.roles().includes('director'); }
  get isOnRoster() { return leaguePlayers.includes(this.me); }
  get isNew() { return !this.isInLeague && !this.shownTournaments.length; }
  /** The tournaments this golfer is entered in, nearest first. */
  get myTournaments() { return this.tournaments.filter(t => t.playerIDs.includes(this.userID)); }
  get currentWeek() { return this.weeks[this.weeks.length - 1]; }
  get players() {
    const directed = this.directedTournaments.flatMap(t => t.playerIDs);
    if (directed.length) return [...new Set(directed)].sort().map(id => this.player(id));
    const entrants = this.myTournaments.flatMap(t => t.playerIDs);
    return everyone.filter(p => entrants.includes(p.id) || (this.isInLeague && leaguePlayers.includes(p)));
  }
  connect() { if (this.isOnRoster) { this.isConnected = true; this.save(); } }
  toggleRequest(name) {
    this.requested = this.requested.includes(name) ? this.requested.filter(n => n !== name) : [...this.requested, name];
    this.save();
  }

  // Directing
  get waitingRequests() { return joinRequests.filter(r => !this.answers[r.id]); }
  /** In the league with no team: the regular substitutes, and anyone the director let in. */
  get substitutes() { return possibleSubstitutes.filter(p => regularSubstitutes.includes(p) || this.answers[p.id] === 'added'); }
  /** The absent golfer someone is filling in for this week. */
  golferReplaced(by) { return Object.entries(this.substitutions[this.currentWeek.id] ?? {}).find(([, id]) => id === by)?.[0] ?? null; }
  substituteFor(id) { return this.substitutions[this.currentWeek.id]?.[id] ?? null; }
  /** Once a golfer has a score this week, their place can't change hands. */
  canChangeSubstitute(golfer) {
    const e = this.currentWeek, id = this.substituteFor(golfer) ?? golfer;
    return this.card(e, id).strokes.every(s => s == null) && !Object.values(this.drafts[e.id] ?? {}).some(d => d[id] != null);
  }
  /** Puts a substitute in for this week only. `null` gives the golfer their place back. */
  setSubstitute(id, golfer) {
    if (!this.isDirector || !this.canChangeSubstitute(golfer)) return;
    if (id && (!this.substitutes.some(p => p.id === id) || this.golferReplaced(id))) return;
    const now = this.substitutions[this.currentWeek.id] ??= {};
    if (id) now[golfer] = id; else delete now[golfer];
    this.useSubstitutes();
    this.save();
  }
  /** `null` takes an answer back. */
  answer(id, answer) {
    if (!this.isDirector || this.golferReplaced(id)) return;
    if (answer) this.answers[id] = answer; else delete this.answers[id];
    this.save();
  }
  /** Changes one hole on a submitted league card, and keeps a record both teams can see. */
  correctScore(event, id, hole, to, reason) {
    const card = this.card(event, id), from = card.strokes[hole];
    if (!this.isDirector || !this.matchup(event, id) || !card.submittedAt || from == null || from === to || !reasons.includes(reason)
      || to < 1 || to > parsFor(event, this.player(id))[hole] * 2) return;
    this.cards[`${event.id}/${id}`] = { ...card, strokes: card.strokes.with(hole, to) };
    const date = new Date().toISOString();
    this.changes.push({ id: `${date}/${this.changes.length}`, event: event.id, player: id, hole, from, to, reason, director: this.userID, date });
    this.save();
  }
  markRead(id) { this.read.push(id); this.save(); }

  // Directing a tournament
  /** Every tournament, with the director's changes in place. */
  get tournaments() { return [...tournaments, comingFundraiser].map(t => (this.setups[t.id] ? { ...t, ...this.setups[t.id] } : t)); }
  directs(event) { return event.director?.id === this.userID; }
  get directedTournaments() { return this.tournaments.filter(t => this.directs(t)); }
  /** The ones on the Tournaments page: playing in them or directing them. */
  get shownTournaments() { return this.tournaments.filter(t => t.playerIDs.includes(this.userID) || this.directs(t)); }
  /** Players and teams lock once the first score is in, so results can't shift under anyone. */
  canSetUp(event) { return this.directs(event) && event.playerIDs.every(id => this.card(event, id).strokes.every(s => s == null)); }
  /** Golfers already in Sandbagger who aren't entered, by name. */
  golfersToAdd(event) {
    return [...everyone, ...regularSubstitutes, ...this.newGolfers].filter(p => !event.playerIDs.includes(p.id)).sort((a, b) => a.name.localeCompare(b.name));
  }
  /** Always starts from the tournament as it is now. */
  changeSetup(event, change) {
    const now = this.tournaments.find(t => t.id === event.id);
    if (!now || !this.canSetUp(now)) return;
    const setup = structuredClone({ playerIDs: now.playerIDs, teams: now.teams });
    change(setup);
    this.setups[event.id] = setup;
    this.save();
  }
  addPlayer(event, id) { this.changeSetup(event, s => { if (!s.playerIDs.includes(id)) s.playerIDs.push(id); }); }
  /** Returns what is wrong, or null once they are entered. */
  addNewPlayer(event, { name, tees, handicap }) {
    name = name.trim();
    if (!name) return "Type the player's name.";
    const known = [...event.playerIDs.map(id => this.player(id)), ...this.golfersToAdd(event)];
    if (known.some(p => p.name.toLowerCase() === name.toLowerCase())) return `${name} is already in Sandbagger. Look under Add From Sandbagger.`;
    if (event.format === 'net' && !(handicap >= -10 && handicap <= 54)) return 'Type a handicap from 0 to 54.';
    if (!this.canSetUp(event)) return "Scores are in, so players can't change.";
    const golfer = { ...person(`new-${Date.now()}-${this.newGolfers.length}`, name, tees), ...(event.format === 'net' ? { handicap } : {}) };
    this.newGolfers.push(golfer);
    this.addPlayer(event, golfer.id);
    return null;
  }
  /** Anything they paid stays on the record as a refund to give. */
  removePlayer(event, id) {
    this.changeSetup(event, s => {
      s.playerIDs = s.playerIDs.filter(x => x !== id);
      for (const t of s.teams) t.playerIDs = t.playerIDs.filter(x => x !== id);
    });
  }
  withoutTeam(event) { return isTeamEvent(event) ? event.playerIDs.filter(id => !teamOf(event, id)) : []; }
  /** `id` is null for a new team. Returns what is wrong, or null once it is saved. */
  saveTeam(event, id, name, playerIDs) {
    name = name.trim();
    if (!name) return 'Type a name for the team.';
    if (event.teams.some(t => t.id !== id && t.name.toLowerCase() === name.toLowerCase())) return `Another team is already called ${name}.`;
    const isFree = playerIDs.every(p => event.playerIDs.includes(p) && (!teamOf(event, p) || teamOf(event, p).id === id));
    if (!this.canSetUp(event) || !isTeamEvent(event) || !isFree || playerIDs.length > teamSize) return "This team can't be saved.";
    this.changeSetup(event, s => {
      const team = s.teams.find(t => t.id === id);
      if (team) Object.assign(team, { name, playerIDs }); else s.teams.push({ id: id ?? `team-${Date.now()}-${s.teams.length}`, name, playerIDs });
    });
    return null;
  }
  /** Its players stay in the tournament, without a team. */
  deleteTeam(event, id) { this.changeSetup(event, s => { s.teams = s.teams.filter(t => t.id !== id); }); }
  /** Every payment in a tournament, oldest first. Never changed or erased: a refund or a mistake adds another one. */
  paymentsIn(event) { return [...samplePayments, ...this.payments].filter(p => p.event === event.id); }
  paymentsOf(event, id) { return this.paymentsIn(event).filter(p => p.player === id); }
  paid(event, id) { return total(this.paymentsOf(event, id)); }
  owed(event, id) { return event.playerIDs.includes(id) ? Math.max(0, event.entryFee - this.paid(event, id)) : 0; }
  byName(ids) { return [...ids].sort((a, b) => this.player(a).name.localeCompare(this.player(b).name)); }
  /** Paid, but no longer playing. */
  refundsToGive(event) {
    return this.byName([...new Set(this.paymentsIn(event).map(p => p.player))].filter(id => !event.playerIDs.includes(id) && this.paid(event, id) > 0));
  }
  stillOwing(event) { return this.byName(event.playerIDs.filter(id => this.owed(event, id) > 0)); }
  /** Money in hand, including any refunds still to give. */
  collected(event) { return total(this.paymentsIn(event)); }
  /** Records what each of these golfers still owes. One person can pay for a whole team. */
  recordPayment(event, ids, method) {
    if (!this.directs(event) || !methods.includes(method)) return;
    for (const id of ids) {
      const amount = this.owed(event, id);
      if (amount) this.payments.push({ event: event.id, player: id, kind: 'payment', amount, method, director: this.userID, date: new Date().toISOString() });
    }
    this.save();
  }
  /** Takes back everything this golfer has paid: a `refund`, or a `mistake` that never happened. */
  takeBack(event, id, kind) {
    const amount = this.paid(event, id);
    if (!this.directs(event) || !['refund', 'mistake'].includes(kind) || amount <= 0) return;
    this.payments.push({ event: event.id, player: id, kind, amount, director: this.userID, date: new Date().toISOString() });
    this.save();
  }
  paymentTitle({ kind, amount, method }) {
    return kind === 'payment' ? `Paid $${amount} by ${method}` : kind === 'refund' ? `Refunded $${amount}` : `Took back $${amount}, recorded by mistake`;
  }
  /** What the director still has to sort out. */
  toDo(event) {
    const say = (n, one, many) => (n === 0 ? [] : [n === 1 ? one : `${n} ${many}`]);
    return [
      ...say(this.withoutTeam(event).length, '1 player needs a team', 'players need a team'),
      ...say(this.stillOwing(event).length, '1 player owes the entry fee', 'players owe the entry fee'),
      ...say(this.refundsToGive(event).length, '1 refund to give', 'refunds to give'),
    ];
  }

  // Corrections
  get corrections() { return [...sampleCorrections, ...this.changes]; }
  correctionsIn(event, ids) { return this.corrections.filter(c => c.event === event.id && ids.includes(c.player)); }
  matchOf(c) { const event = this.weeks.find(w => w.id === c.event); return { event, matchup: this.matchup(event, c.player) }; }
  /** Changes to this golfer's own match they haven't read about yet. Both teams are told, including anyone who had a substitute. */
  get unreadCorrections() {
    return this.corrections.filter(c => {
      const { matchup: m } = this.matchOf(c);
      return !this.read.includes(c.id) && m && (inMatch(m).includes(this.userID)
        || (this.playsInLeague && [m.home.id, m.away.id].includes(this.team(this.userID)?.id)));
    });
  }
  summary(c) {
    return `${this.player(c.director).name}, the league director, changed ${this.player(c.player).name}'s score on hole ${holesOf(this.matchOf(c).event)[c.hole].number} from ${c.from} to ${c.to}.`;
  }
  /** What the change did to the match. */
  effect(c) {
    const { event, matchup: m } = this.matchOf(c), all = this.correctionsIn(event, inMatch(m)), index = all.findIndex(x => x.id === c.id);
    const before = this.result(event, m, all.slice(index)), after = this.result(event, m, all.slice(index + 1));
    if (!before || !after) return 'The match is still waiting for scores.';
    const points = r => `${m.home.name} ${pointsLabel(r.homePoints)}, ${m.away.name} ${pointsLabel(r.awayPoints)}`;
    return before.homePoints === after.homePoints ? `The match points stayed the same: ${points(after)}.`
      : `Match points before: ${points(before)}.\nMatch points now: ${points(after)}.`;
  }
  /** "Adjusted, was 40 strokes", or null when nobody has changed this card. */
  adjustment(event, id) {
    const all = this.correctionsIn(event, [id]);
    if (!all.length) return null;
    const change = sum(all.map(c => c.from - c.to));
    return change ? `Adjusted, was ${sum(this.card(event, id).strokes) + change} strokes` : 'Adjusted, total unchanged';
  }
  /** "Week 3 score change: +1 point", for each week a change moved this team in the standings. */
  adjustments(team) {
    return this.weeks.flatMap(week => {
      const m = week.matchups.find(x => x.home.id === team.id || x.away.id === team.id), all = m ? this.correctionsIn(week, inMatch(m)) : [];
      const before = all.length && this.result(week, m, all), after = all.length && this.result(week, m);
      if (!before || !after) return [];
      const side = m.home.id === team.id ? 'homePoints' : 'awayPoints', gain = after[side] - before[side];
      return gain ? [`${week.name} score change: ${gain > 0 ? '+' : '−'}${pointsLabel(Math.abs(gain))} ${Math.abs(gain) <= 1 ? 'point' : 'points'}`] : [];
    });
  }

  // Golfers and scores
  /** Golfers whose scores are not in yet. */
  owing(event) { return event.playerIDs.filter(id => !this.card(event, id).submittedAt); }

  // Home
  get upcoming() {
    const all = [...(this.playsInLeague ? [this.currentWeek, ...comingWeeks] : []), ...this.myTournaments];
    const open = all.filter(e => this.status(e).is !== 'done').sort((a, b) => a.date - b.date);
    const isUnderway = e => this.status(e).is === 'underway';
    return [...open.filter(isUnderway), ...open.filter(e => !isUnderway(e))];
  }
  get nextRound() {
    return this.upcoming.filter(e => !this.card(e, this.userID).submittedAt).sort((a, b) => a.date - b.date)[0] ?? null;
  }
  get lastRound() {
    const played = [...(this.playsInLeague ? this.weeks : []), ...this.myTournaments]
      .map(e => this.card(e, this.userID)).filter(c => c.submittedAt)
      .map(c => ({ score: sum(c.strokes), date: new Date(c.submittedAt) }));
    return [...played, ...(this.handicap(this.userID)?.recentRounds ?? [])]
      .reduce((best, r) => (!best || r.date >= best.date ? r : best), null);
  }
  matchup(event, id = this.userID) { return event.matchups.find(m => inMatch(m).includes(id)); }
  opponent(event, id) {
    const pair = this.matchup(event, id) && pairings(this.matchup(event, id)).find(p => p.home === id || p.away === id);
    return pair ? (pair.home === id ? pair.away : pair.home) : null;
  }
  title(event) {
    const m = this.matchup(event);
    return m ? `${m.home.name} vs. ${m.away.name}` : event.name;
  }

  /** Whose scores this golfer still has to enter: `ready`, `underway` or `done`. */
  status(event) {
    const group = event.kind === 'league'
      ? (this.matchup(event) ? inMatch(this.matchup(event)) : []) : teamOf(event, this.userID)?.playerIDs ?? event.playerIDs.filter(id => id === this.userID);
    const open = group.filter(id => !this.card(event, id).submittedAt);
    if (!open.length) return { is: 'done' };
    const started = open.filter(id => this.card(event, id).strokes.some(s => s != null)
      || Object.values(this.drafts[event.id] ?? {}).some(d => d[id] != null));
    if (!started.length) return { is: 'ready', playerIDs: open };
    const next = holesOf(event).find((_, i) => started.some(id => this.card(event, id).strokes[i] == null));
    return { is: 'underway', playerIDs: started, nextHole: next?.number ?? null };
  }

  // Scorecards
  card(event, id) {
    const key = `${event.id}/${id}`;
    const own = regularWeeks.at(-1).matchups.find(m => inMatch(m).includes(this.userID));
    const isOpen = postponed.some(p => p.event === event.id && p.matchup === this.matchup(event, id)?.id) || (event.id === 'week4' ? id === 'p11' || !!own && inMatch(own).includes(id)
      : event.id === 'classic' ? id === this.userID : event.id === 'kids' && !!teamOf(event, this.userID)?.playerIDs.includes(id));
    return this.cards[key] ?? (isOpen ? null : finishedCards[key])
      ?? { strokes: Array(event.holeCount).fill(null), submittedAt: null };
  }
  /** Saves one hole for several golfers. Submitted cards are locked. */
  saveHole(event, hole, strokes) {
    for (const [id, value] of Object.entries(strokes)) {
      const card = this.card(event, id);
      if (!card.submittedAt) this.cards[`${event.id}/${id}`] = { ...card, strokes: card.strokes.with(hole, value) };
    }
    delete this.drafts[event.id]?.[hole];
    this.save();
  }
  /** Keeps a round for later. A changed hole that hasn't been saved comes back as it was, still unsaved. */
  pause(event, ids, changes) {
    const isFix = hole => ids.every(id => this.card(event, id).strokes[hole] != null);
    const all = Object.entries(changes), fixes = all.filter(([hole]) => isFix(hole));
    this.drafts[event.id] = Object.fromEntries(all.filter(([hole]) => !isFix(hole)));
    for (const [hole, strokes] of fixes) this.saveHole(event, Number(hole), strokes);
    this.save();
  }
  /** Clears a round started by mistake. Submitted cards stay. */
  deleteScores(event, ids) {
    for (const id of ids) if (!this.card(event, id).submittedAt) delete this.cards[`${event.id}/${id}`];
    delete this.drafts[event.id];
    this.save();
  }
  /** Submits everyone's card together, or nothing if any hole is missing. */
  submit(event, ids) {
    const open = ids.filter(id => !this.card(event, id).submittedAt);
    if (!open.length || open.some(id => this.card(event, id).strokes.includes(null))) return false;
    for (const id of open) this.cards[`${event.id}/${id}`] = { ...this.card(event, id), submittedAt: new Date().toISOString() };
    delete this.drafts[event.id];
    this.save();
    return true;
  }

  // The League page
  /** Every week of the season, played or not. */
  get season() { return [...this.weeks, ...comingWeeks]; }
  isStillToCome(event) { return !this.weeks.some(w => w.id === event.id); }
  /** The weeks up to and including this one, newest first. */
  weeksThrough(last) { return this.weeks.filter(w => w.date <= last.date).reverse(); }
  get myTeam() { return this.playsInLeague ? this.team(this.userID) : null; }
  /** Found by team, so it is right even when a substitute is playing. */
  matchupOf(team, event) { return event.matchups.find(m => m.home.id === team.id || m.away.id === team.id); }
  /** Who played for this team that week, substitutes included. */
  golfersOf(team, event) { const m = this.matchupOf(team, event); return (m.home.id === team.id ? m.home : m.away).playerIDs; }
  /** Matches that still need a new day. */
  get postponed() {
    return postponed.map(({ event: id, matchup, reason }) => {
      const event = this.weeks.find(w => w.id === id);
      return { event, matchup: event.matchups.find(m => m.id === matchup), reason };
    });
  }
  /** Whether this golfer's own team still has scores to submit for a week that has been played. */
  owesScores(event) {
    const team = this.myTeam, m = team && this.matchupOf(team, event);
    return !!m && isOpenForScoring(event) && !postponed.some(p => p.matchup === m.id) && this.golfersOf(team, event).some(id => !this.card(event, id).submittedAt);
  }
  /** Why a match has no result yet. */
  missing(event, m) {
    if (postponed.some(p => p.matchup === m.id)) return 'Postponed, needs a new day';
    const missing = inMatch(m).filter(id => !this.card(event, id).submittedAt);
    return missing.length === inMatch(m).length ? 'No scores submitted yet' : `Waiting for scores from ${list(missing.map(id => this.player(id).firstName))}`;
  }
  /** "Carlos won 3 holes and Michael won 1. 1 point." */
  explain(m, line) {
    const holes = n => (n === 1 ? '1 hole' : `${n} holes`), inAll = line.home ? '' : ' in all';
    const home = line.home ? this.player(line.home).firstName : m.home.name, away = line.away ? this.player(line.away).firstName : m.away.name;
    if (line.homePoints === line.awayPoints) return `${home} and ${away} each won ${holes(line.homeScore)}${inAll}. Half a point each.`;
    const [winner, loser, best, other] = line.homePoints ? [home, away, line.homeScore, line.awayScore] : [away, home, line.awayScore, line.homeScore];
    return `${winner} won ${holes(best)}${inAll} and ${loser} won ${other}. 1 point.`;
  }

  // Results
  /** Strokes taken off this golfer's total. */
  handicapStrokes(event, id) { return courseHandicap(this.index(id), event); }
  /** Teams by total best ball, with no handicaps. A team is listed once everyone on it has submitted. */
  teamLeaderboard(event) {
    const rows = (event.teams ?? []).filter(t => t.playerIDs.every(id => this.card(event, id).submittedAt))
      .map(team => ({ team, total: sum(bestBall(team.playerIDs.map(id => this.card(event, id).strokes))) }))
      .sort((a, b) => a.total - b.total || (a.team.name < b.team.name ? -1 : 1));
    return rows.map(r => {
      const place = rows.findIndex(x => x.total === r.total) + 1, isTied = rows.filter(x => x.total === r.total).length > 1;
      return { ...r, place, label: `${isTied ? 'T' : ''}${place}`, title: `${isTied ? 'Tied for ' : ''}${ordinal(place)} Place` };
    });
  }
  leaderboard(event, ranking = 'net') {
    const rows = event.playerIDs.map(id => ({ id, card: this.card(event, id) })).filter(r => r.card.submittedAt).map(({ id, card }) => {
      const gross = sum(card.strokes), handicap = courseHandicap(this.index(id), event);
      return { id, gross, handicap, net: gross - handicap };
    });
    // Same order as the app, which compares IDs as text when scores are equal.
    rows.sort((a, b) => a[ranking] - b[ranking] || (a.id < b.id ? -1 : 1));
    return rows.map(r => {
      const same = rows.filter(o => o[ranking] === r[ranking]);
      return { ...r, place: `${same.length > 1 ? 'T' : ''}${rows.indexOf(same[0]) + 1}` };
    });
  }
  strokesReceived(event, id) {
    const other = this.opponent(event, id);
    if (!other) return Array(event.holeCount).fill(0);
    return strokesFor(courseHandicap(this.index(id), event), courseHandicap(this.index(other), event), holesOf(event));
  }
  /** How this golfer did on each hole: won, lost, tied, played (nothing to compare yet) or notPlayed. */
  outcomes(event, id, cardOf = x => this.card(event, x)) {
    const other = this.opponent(event, id), mine = this.strokesReceived(event, id);
    const theirs = other && cardOf(other).strokes, given = other && this.strokesReceived(event, other);
    return cardOf(id).strokes.map((score, i) => {
      if (score == null) return 'notPlayed';
      if (theirs?.[i] == null) return 'played';
      const difference = (score - mine[i]) - (theirs[i] - given[i]);
      return difference < 0 ? 'won' : difference > 0 ? 'lost' : 'tied';
    });
  }
  isSubstitute(event, id) { return Object.values(this.substitutions[event.id] ?? {}).includes(id); }
  /** One point for each pair of golfers and one for the teams, or null until all four have submitted. `undoing` works out how it stood before some changes, listed oldest first. */
  result(event, matchup, undoing = []) {
    const cardOf = id => {
      const card = this.card(event, id);
      return { ...card, strokes: undoing.filter(c => c.player === id).reduceRight((s, c) => s.with(c.hole, c.from), card.strokes) };
    };
    if (inMatch(matchup).some(id => !this.card(event, id).submittedAt)) return null;
    const lines = pairings(matchup).map(({ home, away }) => {
      const outcomes = this.outcomes(event, home, cardOf), count = what => outcomes.filter(o => o === what).length;
      return { home, away, homeScore: count('won'), awayScore: count('lost') };
    });
    lines.push({ home: null, away: null, homeScore: sum(lines.map(l => l.homeScore)), awayScore: sum(lines.map(l => l.awayScore)) });
    for (const l of lines) {
      l.homePoints = l.homeScore === l.awayScore ? 0.5 : l.homeScore > l.awayScore ? 1 : 0;
      l.awayPoints = 1 - l.homePoints;
    }
    return { lines, homePoints: sum(lines.map(l => l.homePoints)), awayPoints: sum(lines.map(l => l.awayPoints)) };
  }
  strokeNotes(event, matchup) {
    return pairings(matchup).map(({ home, away }) => {
      for (const [id, other] of [[home, away], [away, home]]) {
        const strokes = this.strokesReceived(event, id), most = Math.max(...strokes);
        if (!most) continue;
        const on = count => {
          const numbers = holesOf(event).filter((_, i) => strokes[i] === count).map(h => `${h.number}`);
          return `${numbers.length === 1 ? 'hole' : 'holes'} ${list(numbers)}`;
        };
        const names = `${this.player(id).firstName} gets`, from = `from ${this.player(other).firstName}`;
        if (strokes.every(s => s === most)) return `${names} ${most === 1 ? 'a stroke' : `${most} strokes`} ${from} on every hole.`;
        if (most === 1) return `${names} a stroke ${from} on ${on(1)}.`;
        return `${names} ${most} strokes ${from} on ${on(most)}, and ${most - 1} on the other holes.`;
      }
      return `${this.player(home).firstName} and ${this.player(away).firstName} play even. Nobody gets a stroke.`;
    });
  }
  get standings() { return this.standingsThrough(this.currentWeek); }
  /** How the teams stood once this week was played. */
  standingsThrough(last) {
    const table = teams.map(team => ({ team, points: 0, wins: 0, losses: 0, ties: 0 }));
    for (const event of this.weeks.filter(w => w.date <= last.date)) for (const m of event.matchups) {
      const r = this.result(event, m);
      if (!r) continue;
      for (const [team, ours, theirs] of [[m.home, r.homePoints, r.awayPoints], [m.away, r.awayPoints, r.homePoints]]) {
        const row = table.find(t => t.team.id === team.id);
        row.points += ours;
        row[ours > theirs ? 'wins' : ours < theirs ? 'losses' : 'ties'] += 1;
      }
    }
    table.sort((a, b) => b.points - a.points || b.wins - a.wins || (a.team.name < b.team.name ? -1 : 1));
    for (const row of table) {
      const same = table.filter(o => o.points === row.points && o.wins === row.wins), isTied = same.length > 1;
      row.place = table.indexOf(same[0]) + 1;
      row.label = `${isTied ? 'T' : ''}${row.place}`;
      row.title = `${isTied ? 'Tied for ' : ''}${ordinal(row.place)} Place`;
      row.record = `${row.wins} won, ${row.losses} lost${row.ties ? `, ${row.ties} tied` : ''}`;
    }
    return table;
  }
}
