import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { Store, pointsLabel, profiles, tournaments, teamOf } from '../golf.js';

const cases = JSON.parse(readFileSync(new URL('fixtures.json', import.meta.url)));
const memory = () => { const m = new Map(); return { getItem: k => m.get(k) ?? null, setItem: (k, v) => m.set(k, v), removeItem: k => m.delete(k) }; };
const michael = new Store('leagueAndTournament');
const [tournament, fundraiser] = tournaments;
const coming = michael.upcoming.filter(e => e.date > new Date(Date.now() + 864e5));

const eventsOf = store => [...store.weeks, ...tournaments];

function snapshot(store) {
  const { weeks } = store, allEvents = eventsOf(store);
  const board = ranking => allEvents.map(e => store.leaderboard(e, ranking).map(r => `${r.place} ${r.id} ${r.gross} ${r.handicap}`));
  return {
    upcoming: store.upcoming.map(e => e.id), nextRound: store.nextRound?.id ?? '', lastRound: store.lastRound?.score ?? 0,
    players: store.players.map(p => p.id),
    standings: store.standings.map(r => `${r.label} ${r.team.name} ${pointsLabel(r.points)} ${r.record}`),
    teams: store.teamLeaderboard(fundraiser).map(r => `${r.title} ${r.team.name} ${r.total}`),
    net: board('net'), gross: board('gross'),
    corrections: store.corrections.map(c => `${store.summary(c)} ${c.reason}. ${store.effect(c)}`),
    unread: store.unreadCorrections.map(c => c.player),
    adjusted: [...weeks.flatMap(e => e.playerIDs.map(id => store.adjustment(e, id) ?? '')), ...store.standings.map(r => r.team).sort((a, b) => (a.id < b.id ? -1 : 1)).map(t => store.adjustments(t).join(', '))],
    desk: store.tournaments.map(e => `${e.id} $${e.entryFee} ${e.playerIDs.length} $${store.collected(e)} ${store.directs(e)} ${store.canSetUp(e)} ${store.toDo(e).join(', ')}`),
    results: weeks.flatMap(w => w.matchups.map(m => {
      const r = store.result(w, m);
      return r ? `${r.lines.map(l => `${l.homeScore}-${l.awayScore}`).join(' ')} ${pointsLabel(r.homePoints)}-${pointsLabel(r.awayPoints)}` : 'waiting';
    })),
    explained: weeks.flatMap(w => w.matchups.flatMap(m => store.result(w, m)?.lines.map(l => store.explain(m, l)) ?? [store.missing(w, m)])),
    standingsByWeek: weeks.map(w => store.standingsThrough(w).map(r => `${r.title} ${r.team.name}`)),
    notes: [...allEvents, ...coming].flatMap(e => e.matchups.flatMap(m => store.strokeNotes(e, m))),
    outcomes: weeks.flatMap(e => e.playerIDs.map(id => store.outcomes(e, id).join(' '))),
    handicaps: Array.from({ length: 18 }, (_, i) => {
      const r = store.handicap(`p${i}`);
      return `${r.index.toFixed(1)} ${r.lowIndex.toFixed(1)} ${r.change.toFixed(1)} ${r.roundsThisYear} ${r.recentRounds.map(x => x.score).join(' ')}`;
    }),
  };
}

test('covers every demo golfer, before and after playing', () => assert.equal(cases.length, profiles.length * 2 + 1));

for (const c of cases) {
  test(`${c.profile}, ${c.substitutes ? 'with a substitute, ' : ''}${c.played ? 'after' : 'before'} playing, matches the app`, () => {
    const storage = memory();
    let store = new Store(c.profile, { storage });
    for (const [golfer, id] of Object.entries(c.substitutes ?? {})) store.setSubstitute(id, golfer);
    const allEvents = eventsOf(store);
    for (const { event, hole, strokes } of c.entered ?? []) store.saveHole(allEvents.find(e => e.id === event), hole, strokes);
    for (const id of new Set((c.entered ?? []).map(e => e.event))) {
      const event = allEvents.find(e => e.id === id);
      assert.ok(store.submit(event, store.matchup(event) || teamOf(event, store.userID) ? store.status(event).playerIDs : [store.userID]));
    }
    for (const { player, hole, to, reason } of c.changes ?? []) store.correctScore(store.currentWeek, player, hole, to, reason);
    store = new Store(c.profile, { storage }); // as if the page was reloaded
    const actual = snapshot(store);
    for (const key of Object.keys(c.expected)) assert.deepEqual(actual[key], c.expected[key], key);
  });
}

test('stopping keeps an unsaved hole unsaved, and deleting clears the round', () => {
  const storage = memory(), store = new Store('leagueAndTournament', { storage });
  store.saveHole(tournament, 0, { p0: 4 });
  store.pause(tournament, ['p0'], { 0: { p0: 6 }, 1: { p0: 7 } });
  const again = new Store('leagueAndTournament', { storage });
  assert.deepEqual(again.card(tournament, 'p0').strokes.slice(0, 2), [6, null]);
  assert.deepEqual(again.drafts.classic, { 1: { p0: 7 } });
  assert.deepEqual(again.status(tournament), { is: 'underway', playerIDs: ['p0'], nextHole: 2 });
  again.deleteScores(tournament, ['p0']);
  assert.equal(again.status(tournament).is, 'ready');
});

test('a team is warned only while its own scores are missing', () => {
  const store = new Store('leagueAndTournament'), week = store.currentWeek, team = store.golfersOf(store.myTeam, week);
  assert.deepEqual(store.season.map(w => store.owesScores(w)), [false, false, false, true, false, false, false]);
  team.forEach((id, i) => {
    for (let h = 0; h < 9; h++) store.saveHole(week, h, { [id]: 4 });
    store.submit(week, [id]);
    assert.equal(store.owesScores(week), i === 0);
  });
  assert.equal(new Store('director').owesScores(week), false);
});

test('only the tournament director sets up players and teams', () => {
  const storage = memory(), maria = new Store('tournamentDirector', { storage }), event = () => maria.tournaments[2];
  maria.removePlayer(maria.tournaments[1], 'p3'); // locked: scores are in
  assert.equal(maria.tournaments[1].playerIDs.length, 16);
  maria.addPlayer(event(), 'p0'); maria.addPlayer(event(), 'p0');
  assert.equal(event().playerIDs.length, 10);
  assert.ok(maria.addNewPlayer(event(), { name: ' ' }) && maria.addNewPlayer(event(), { name: 'anna reyes' }));
  assert.equal(maria.addNewPlayer(event(), { name: 'Lou Grant', tees: 'mens' }), null);
  const lou = event().playerIDs.at(-1);
  assert.ok(maria.saveTeam(event(), null, 'bogey bunch', []) && maria.saveTeam(event(), null, 'New', ['p3']) && maria.saveTeam(event(), null, 'New', ['p16']));
  assert.ok(maria.saveTeam(event(), 's1', 'Bogeys', ['p11', 'p12', 'p13', 'p14', 'p15']));
  assert.equal(maria.saveTeam(event(), 's1', 'Bogeys', ['p11', 'p12', 'p14', 'p15']), null);
  assert.equal(maria.saveTeam(event(), null, 'Newcomers', ['p0', lou]), null);
  const again = new Store('tournamentDirector', { storage });
  assert.deepEqual(again.tournaments[2].teams.map(t => t.name), ['Rough Riders', 'Bogeys', 'Newcomers']);
  assert.deepEqual(again.withoutTeam(again.tournaments[2]), ['p13']);
  assert.equal(again.player(lou).name, 'Lou Grant');
  again.deleteTeam(again.tournaments[2], 's0');
  assert.equal(again.withoutTeam(again.tournaments[2]).length, 5);
  michael.addPlayer(michael.tournaments[2], 'p0'); michael.recordPayment(michael.tournaments[2], ['p12'], 'cash');
  assert.equal(michael.myTournaments.length, 2);
  assert.equal(michael.owed(michael.tournaments[2], 'p12'), 100);
});

test('payments stay on the record', () => {
  const maria = new Store('tournamentDirector', { storage: memory() }), event = () => maria.tournaments[2];
  maria.recordPayment(event(), ['p11', 'p12', 'p13'], 'check');
  assert.equal(maria.collected(event()), 800);
  assert.deepEqual(maria.stillOwing(event()), ['p15']);
  maria.takeBack(event(), 'p13', 'mistake');
  assert.deepEqual(maria.paymentsOf(event(), 'p13').map(p => maria.paymentTitle(p)), ['Paid $100 by check', 'Took back $100, recorded by mistake']);
  maria.removePlayer(event(), 'p12');
  assert.deepEqual(maria.refundsToGive(event()), ['p12']);
  maria.takeBack(event(), 'p12', 'refund'); maria.takeBack(event(), 'p12', 'refund');
  assert.deepEqual([maria.refundsToGive(event()).length, maria.collected(event()), maria.paymentsOf(event(), 'p12').length], [0, 600, 2]);
});

test('one person can play and direct', () => {
  assert.deepEqual(michael.roles(), ['player', 'director']);
  assert.deepEqual(michael.roles('Lakewood Nine and Dine'), []);
  assert.deepEqual(new Store('leagueOnly').roles(), ['player']);
  const storage = memory(), pat = new Store('director', { storage });
  assert.deepEqual(pat.roles(), ['director']);
  assert.deepEqual(pat.owing(pat.currentWeek), ['p11']);
  pat.answer('nina', 'added');
  assert.deepEqual(new Store('director', { storage }).substitutes.map(g => g.id), ['p19', 'p20', 'nina']);
  const tom = new Store('leagueOnly');
  tom.answer('nina', 'added');
  assert.deepEqual(tom.answers, {});
});

test('a substitute cannot be named twice, or once there are scores', () => {
  const store = new Store('leagueAndTournament');
  store.setSubstitute('p19', 'p1');
  store.setSubstitute('p19', 'p8'); // already playing
  store.setSubstitute('p20', 'p2'); // Tom's scores are in
  store.setSubstitute('nina', 'p9'); // not let in yet
  assert.deepEqual(store.substitutions, { week4: { p1: 'p19' } });
  store.saveHole(store.currentWeek, 0, { p19: 4 });
  store.setSubstitute(null, 'p1');
  assert.equal(store.substituteFor('p1'), 'p19');
  const tom = new Store('leagueOnly');
  tom.setSubstitute('p19', 'p3');
  assert.deepEqual(tom.substitutions, {});
});

test('only a director changes a submitted score, and it stays on the record', () => {
  const storage = memory(), store = new Store('leagueAndTournament', { storage }), week = store.weeks[2], card = store.card(week, 'p0');
  store.correctScore(week, 'p0', 0, 9, 'Rules decision'); // over double par
  store.correctScore(week, 'p0', 0, card.strokes[0], 'Rules decision'); // no change
  store.correctScore(store.currentWeek, 'p0', 0, 4, 'Rules decision'); // not submitted
  assert.equal(store.corrections.length, 1);
  store.correctScore(week, 'p0', 0, 8, 'Rules decision');
  const again = new Store('leagueAndTournament', { storage });
  assert.equal(again.card(week, 'p0').strokes[0], 8);
  assert.equal(again.unreadCorrections.length, 1);
  again.markRead(again.unreadCorrections[0].id);
  assert.equal(new Store('leagueAndTournament', { storage }).unreadCorrections.length, 0);
  const tom = new Store('leagueOnly');
  tom.correctScore(tom.weeks[2], 'p2', 0, 4, 'Rules decision');
  assert.equal(tom.corrections.length, 1);
});

test('submitted cards are locked, and unfinished ones cannot be submitted', () => {
  const store = new Store('tournamentOnly');
  store.saveHole(tournament, 0, { p16: 5 });
  assert.equal(store.submit(tournament, ['p16']), false);
  for (let h = 0; h < 18; h++) store.saveHole(tournament, h, { p16: 4 });
  assert.equal(store.submit(tournament, ['p16']), true);
  store.saveHole(tournament, 0, { p16: 9 });
  assert.equal(store.card(tournament, 'p16').strokes[0], 4);
});
