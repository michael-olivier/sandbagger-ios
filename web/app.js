// The screens of the web preview. Each view returns HTML for its page; taps are handled in `actions`.
import {
  Store, teamSize, methods, league, localLeagues, regularWeeks, profiles, holesOf, parsFor, parFor, toPar, holeName, pointsLabel, list, pairings, inMatch, isOpenForScoring,
  teams, joinRequests, notConnected, reasons, localRules, contactTopics, ordinal, coursePar, teamOf, isTeamEvent, bestBall,
} from './golf.js';

const PASSWORD = 'golf';
const CODE_URL = 'https://github.com/michael-olivier/sandbagger-ios';
const $ = (selector, root = document) => root.querySelector(selector);
const app = $('#app');
const esc = text => String(text).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const wait = seconds => new Promise(done => setTimeout(done, seconds * 1000));
const isPhone = matchMedia('(max-width: 600px), (pointer: coarse) and (max-height: 600px)');
const lessMotion = matchMedia('(prefers-reduced-motion: reduce)');
const storage = (() => { try { return window.localStorage; } catch { return undefined; } })();

// MARK: Icons. Lucide (lucide.dev), as in the app. License: assets/Lucide-LICENSE.txt.

const SHAPES = {
  out: '<path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
  director: '<path d="M10 15H6a4 4 0 0 0-4 4v2"/><path d="m14.305 16.53.923-.382"/><path d="m15.228 13.852-.923-.383"/><path d="m16.852 12.228-.383-.923"/><path d="m16.852 17.772-.383.924"/><path d="m19.148 12.228.383-.923"/><path d="m19.53 18.696-.382-.924"/><path d="m20.772 13.852.924-.383"/><path d="m20.772 16.148.924.383"/><circle cx="18" cy="15" r="3"/><circle cx="9" cy="7" r="4"/>',
  home: '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/><path d="M3 10a2 2 0 0 1 .709-1.528l7-6a2 2 0 0 1 2.582 0l7 6A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  league: '<path d="M10 14.66V17a1 1 0 0 1-1 1 2 2 0 0 0-2 2v2"/><path d="M14 14.66V17a1 1 0 0 0 1 1 2 2 0 0 1 2 2v2"/><path d="M17.916 10H19.5A2.5 2.5 0 0 0 22 7.5V5a1 1 0 0 0-1-1h-3"/><path d="M4 22h16"/><path d="M6 9a6 6 0 0 0 12 0V3a1 1 0 0 0-1-1H7a1 1 0 0 0-1 1z"/><path d="M6.084 10H4.5A2.5 2.5 0 0 1 2 7.5V5a1 1 0 0 1 1-1h3"/>',
  tournaments: '<path d="M12 13V2l8 4-8 4"/><path d="M20.561 10.222a9 9 0 1 1-12.55-5.29"/><path d="M8.002 9.997a5 5 0 1 0 8.9 2.02"/>',
  settings: '<path d="M9.671 4.136a2.34 2.34 0 0 1 4.659 0 2.34 2.34 0 0 0 3.319 1.915 2.34 2.34 0 0 1 2.33 4.033 2.34 2.34 0 0 0 0 3.831 2.34 2.34 0 0 1-2.33 4.033 2.34 2.34 0 0 0-3.319 1.915 2.34 2.34 0 0 1-4.659 0 2.34 2.34 0 0 0-3.32-1.915 2.34 2.34 0 0 1-2.33-4.033 2.34 2.34 0 0 0 0-3.831A2.34 2.34 0 0 1 6.35 6.051a2.34 2.34 0 0 0 3.319-1.915"/><circle cx="12" cy="12" r="3"/>',
  search: '<path d="m21 21-4.34-4.34"/><circle cx="11" cy="11" r="8"/>',
  clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
  handicap: '<path d="M5 21v-6"/><path d="M12 21V9"/><path d="M19 21V3"/>',
  down: '<path d="M12 5v14"/><path d="m19 12-7 7-7-7"/>', up: '<path d="m5 12 7-7 7 7"/><path d="M12 19V5"/>',
  left: '<path d="m12 19-7-7 7-7"/><path d="M19 12H5"/>', right: '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>',
  rules: '<path d="M15 18h-5"/><path d="M18 14h-8"/><path d="M4 22h16a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v16a2 2 0 0 1-4 0v-9a2 2 0 0 1 2-2h2"/><rect width="8" height="4" x="10" y="6" rx="1"/>',
  scorecard: '<rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/><path d="M14 4h7"/><path d="M14 9h7"/><path d="M14 15h7"/><path d="M14 20h7"/>',
  back: '<path d="m15 18-6-6 6-6"/>', forward: '<path d="m9 18 6-6-6-6"/>', expand: '<path d="m6 9 6 6 6-6"/>',
  close: '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>', minus: '<path d="M5 12h14"/>', check: '<path d="M20 6 9 17l-5-5"/>', plus: '<path d="M5 12h14"/><path d="M12 5v14"/>',
  pencil: '<path d="M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.320a2 2 0 0 0 .830-.497z"/>',
};
const icon = (name, size = 24, weight = 2) =>
  `<svg class="icon" aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${weight}" stroke-linecap="round" stroke-linejoin="round">${SHAPES[name]}</svg>`;
const solid = (inner, size = 20) => `<svg class="icon" aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24"><circle cx="12" cy="12" r="11" fill="currentColor"/>${inner}</svg>`;
const check = size => solid('<path d="m7 12.500 3.500 3.500 6.500-7.500" fill="none" stroke="#fff" stroke-width="2.200" stroke-linecap="round" stroke-linejoin="round"/>', size);
const info = size => solid('<path d="M12 11v6" stroke="#fff" stroke-width="2.500" stroke-linecap="round"/><circle cx="12" cy="7" r="1.500" fill="#fff"/>', size);
const warning = '<svg class="icon" aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" d="M10.300 3.200a2 2 0 0 1 3.400 0l8.500 14.800a2 2 0 0 1-1.700 3H3.500a2 2 0 0 1-1.700-3zM11 9v5h2V9zm0 6.500v2h2v-2z"/></svg>';
const personIcon = '<svg class="icon" aria-hidden="true" width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><circle cx="12" cy="7.500" r="4.500"/><path d="M3.500 21c0-5 3.800-7.500 8.500-7.500s8.500 2.500 8.500 7.500z"/></svg>';
/** A wreath for the top three teams. Drawn for Sandbagger. */
const medal = (place, color) => `<span class="medal" aria-hidden="true" style="color:${color}"><svg viewBox="0 0 64 64" fill="currentColor"><circle cx="32" cy="31" r="15" fill="none" stroke="currentColor" stroke-width="2.5"/><ellipse cx="37.0" cy="54.5" rx="6" ry="2.7" transform="rotate(12 37.0 54.5)"/><ellipse cx="27.0" cy="54.5" rx="6" ry="2.7" transform="rotate(-192 27.0 54.5)"/><ellipse cx="47.1" cy="49.7" rx="6" ry="2.7" transform="rotate(-15 47.1 49.7)"/><ellipse cx="16.9" cy="49.7" rx="6" ry="2.7" transform="rotate(-165 16.9 49.7)"/><ellipse cx="53.9" cy="40.8" rx="6" ry="2.7" transform="rotate(-42 53.9 40.8)"/><ellipse cx="10.1" cy="40.8" rx="6" ry="2.7" transform="rotate(-138 10.1 40.8)"/><ellipse cx="56.0" cy="29.7" rx="6" ry="2.7" transform="rotate(-69 56.0 29.7)"/><ellipse cx="8.0" cy="29.7" rx="6" ry="2.7" transform="rotate(-111 8.0 29.7)"/><ellipse cx="52.8" cy="19.0" rx="6" ry="2.7" transform="rotate(-96 52.8 19.0)"/><ellipse cx="11.2" cy="19.0" rx="6" ry="2.7" transform="rotate(-84 11.2 19.0)"/><ellipse cx="45.1" cy="10.9" rx="6" ry="2.7" transform="rotate(-123 45.1 10.9)"/><ellipse cx="18.9" cy="10.9" rx="6" ry="2.7" transform="rotate(-57 18.9 10.9)"/></svg><b>${place}</b></span>`;
const flagIcon = '<svg class="icon" aria-hidden="true" width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M5 2.500h2V4h12l-2.500 4.500L19 13H7v8.500H5z"/></svg>';

// MARK: What is on screen

let store = new Store('leagueAndTournament', { storage });
let state;
const freshState = () => ({
  tab: 'home', leagueSection: 'team', week: regularWeeks.length - 1, tourSection: 'mine', tour: null,
  /** Pages open in each tab, the front one last. */
  stacks: Object.fromEntries(['home', 'league', 'tournaments', 'settings'].map(tab => [tab, [{ view: tab }]])),
  /** A tournament round covers the whole screen. */
  cover: null, sheet: null, alert: null, search: null,
});
state = freshState();

/** `data-a` names the action and `data-v` what it acts on. */
const act = (action, value = '') => `data-a="${action}" data-v="${esc(value)}"`;
const button = (label, action, value, { plain, off, aria } = {}) =>
  `<button class="big${plain ? ' plain' : ''}" ${act(action, value)}${off ? ' disabled' : ''}${aria ? ` aria-label="${esc(aria)}"` : ''}>${esc(label)}</button>`;
const card = (html, extra = '') => `<div class="card ${extra}">${html}</div>`;
const label = (mark, text, extra = '') => `<p class="label ${extra}">${mark}<span>${esc(text)}</span></p>`;
const choices = (action, selected, options, columns = options.length) =>
  `<div class="choices" role="group" style="--columns:${columns}">${options.map(([value, title]) =>
    `<button ${act(action, value)} aria-pressed="${value === selected}">${title}</button>`).join('')}</div>`;

const LOOKS = [['#215D38', '#fff'], ['#9ECA40', '#112E1C'], ['#E1EFC4', '#112E1C'], ['#112E1C', '#fff']];
function avatar(id, size = 36) {
  if (/^p(\d|1[0-7])$/.test(id)) return `<img class="avatar" src="assets/avatars/${id}.jpg" alt="" style="width:${size}px;height:${size}px">`;
  const [fill, text] = LOOKS[[...id].reduce((n, c) => n + c.charCodeAt(0), 0) % LOOKS.length];
  const initials = store.player(id).name.split(' ').filter(Boolean).map(w => w[0]).join('').slice(0, 2).toUpperCase();
  return `<span class="avatar" aria-hidden="true" style="width:${size}px;height:${size}px;font-size:${size * 0.36}px;background:${fill};color:${text}">${esc(initials)}</span>`;
}

const fmt = options => date => new Intl.DateTimeFormat('en-US', options).format(date);
const monthDay = fmt({ month: 'short', day: 'numeric' }), longDay = fmt({ weekday: 'long', month: 'short', day: 'numeric' });
const spokenDay = fmt({ weekday: 'long', month: 'long', day: 'numeric' }), clock = fmt({ hour: 'numeric', minute: '2-digit' });
const dayMonth = date => `${date.getDate()} ${fmt({ month: 'long' })(date)}`;
const first = id => store.player(id).firstName;
const holesLabel = e => (e.holeCount === 9 ? (e.isBackNine ? 'Back 9' : 'Front 9') : `${e.holeCount} holes`);
const shortFacts = e => `${holesLabel(e)} • ${e.sideGame ?? e.course.name}`;
const kindLabel = e => (e.kind === 'league' ? `LEAGUE: ${e.name}` : isTeamEvent(e) ? 'FUNDRAISER TOURNAMENT' : 'TOURNAMENT');
const eventByID = id => [...store.weeks, ...store.upcoming, ...store.tournaments].find(e => e.id === id);
const badge = (text, kind) => `<span class="badge ${kind}"><i></i>${text}</span>`;

// MARK: Pages

/** A title that sits large at the top of a page, with a back button when it was opened from another one. */
const titled = (title, body, { back, large = true } = {}) => ({
  top: back ? `<header class="bar"><button class="glass round" ${act('back')} aria-label="Back">${icon('back', 24, 2.5)}</button>${large ? '' : `<h1>${esc(title)}</h1>`}</header>` : '',
  body: `${large ? `<h1 class="large">${esc(title)}</h1>` : ''}${body}`, cls: back ? 'pushed' : 'titled',
});

const views = {
  home: () => {
    const [next, ...later] = store.upcoming, hour = new Date().getHours();
    const hello = `${hour >= 4 && hour < 12 ? 'Good Morning' : hour >= 12 && hour < 17 ? 'Good Afternoon' : 'Good Evening'}, ${store.me.firstName}!`;
    return {
      cls: 'home',
      body: `<button class="welcome" ${act('profiles')} aria-label="${esc(hello)} Change demo profile"><h1>${esc(hello)}</h1>${avatar(store.userID, 48)}</button>
        ${saveError()}${store.unreadCorrections.map(correctionNotice).join('')}${stats()}
        ${next ? `<div class="heading"><h2>Upcoming</h2><button ${act('push', 'upcoming')}>View All</button></div>${nextCard(next)}${later.slice(0, 3).map(eventRow).join('')}` : ''}
        ${store.isNew ? joinCards() : ''}
        ${store.isDirector && !store.playsInLeague ? card(`<p class="headline soft">You direct this league</p><h2>${league.name}</h2>${button('Manage League', 'manage')}`) : ''}${directedTournaments()}`,
    };
  },
  upcoming: () => titled('Upcoming', store.upcoming.map(eventRow).join(''), { back: true }),
  event: ({ id }) => {
    const e = eventByID(id), m = e && store.matchup(e);
    if (!e) return titled('Event', '<p>This event is finished.</p>', { back: true, large: false });
    const group = (title, ids) => card(`<h2>${esc(title)}</h2>${ids.map(p => {
      const seat = m && (pairings(m)[0].home === p || pairings(m)[0].away === p ? 'A' : 'B');
      return `<div class="person">${avatar(p, 44)}<div><div class="named"><b class="t3 regular">${esc(store.player(p).name)}</b>${m ? strokeDots(p, store.strokesReceived(e, p).reduce((a, b) => a + b, 0)) : ''}</div>${seat ? `<p class="soft">${seat} player, ${store.index(p).toFixed(1)} handicap</p>` : ''}</div></div>`;
    }).join('')}`);
    return titled(e.name, `<div class="facts"><p class="headline soft">${esc(kindLabel(e))}</p><h2 class="t1">${esc(store.title(e))}</h2>
        <p>${clock(e.date)} • ${longDay(e.date)}</p><p>${e.course.name}, ${e.holeCount} holes</p>${e.holeCount === 9 ? `<p>${holesLabel(e)}</p>` : ''}${e.format ? `<p>${formats[e.format][0]}</p>` : ''}${e.cause ? `<p>Raises money for ${e.cause.toLowerCase()}</p>` : ''}${e.sideGame ? `<p>${esc(e.sideGame)}</p>` : ''}</div>
      ${isOpenForScoring(e) ? eventAction(e) : label(info(20), 'You can enter scores on the day of the round.')}
      ${m ? [m.home, m.away].map(t => group(t.name, t.playerIDs)).join('') : isTeamEvent(e) ? e.teams.map(t => group(t.name, t.playerIDs)).join('') : group('Players', e.playerIDs)}
      ${button('View Details', 'details', e.id, { plain: true })}`, { back: true, large: false });
  },
  league: () => {
    if (!store.isInLeague) return titled('League', `<h2>You're not in a league yet</h2>${joinCards()}`);
    const e = store.season[state.week], team = store.myTeam;
    // A director who doesn't play has no team to show.
    const shown = !team && state.leagueSection === 'team' ? 'results' : state.leagueSection;
    const tabs = [...(team ? [['team', 'Your Team']] : []), ['results', 'Results'], ['standings', 'Standings']];
    // Nobody needs to write to themselves.
    const canContact = store.me.name !== league.director;
    const page = titled(league.name, `${tabStrip('leagueSection', shown, tabs)}
      ${shown === 'standings' ? '' : weekPicker(store.season, state.week, 'week')}${{ team: () => teamBoard(team, e), results: () => resultsBoard(e), standings: standingsBoard }[shown]()}
      <div class="actions ends"><button class="small-button wide plain" ${act('leagueRules')}><span>League Rules</span></button>${canContact ? `<button class="small-button wide plain" ${act('contact')}><span>Contact League</span></button>` : ''}</div>`);
    if (store.isDirector) page.body = `<button class="director" ${act('push', 'manage')} aria-label="Manage League">${icon('director', 24, 1.5)}</button>${page.body}`;
    return page;
  },
  tournaments: () => {
    const all = store.shownTournaments, index = Math.max(0, all.findIndex(t => t.id === state.tour)), e = all[index];
    if (!e) return titled('Tournaments', card("<h2>You're not in any tournaments yet</h2><p class=\"t3\">Ask the tournament director to add you. It will show up here and on Home.</p>"));
    const directs = store.directs(e);
    const tabs = [...(e.playerIDs.includes(store.userID) ? [['mine', isTeamEvent(e) ? 'Your Team' : 'Your Round']] : []), ...(directs ? [['manage', 'Manage']] : []), ['leaders', 'Leaderboard'], ['players', 'Players']];
    const shown = tabs.some(([v]) => v === state.tourSection) ? state.tourSection : tabs[0][0];
    return titled('Tournaments', `${tabStrip('tourSection', shown, tabs)}
      ${weekPicker(all, index, 'tour', { noun: 'tournament', detail: formats[e.format][1] })}${{ mine: myTournament, manage: manageTournament, leaders: tournamentLeaders, players: tournamentPlayers }[shown](e)}
      <div class="actions ends"><button class="small-button wide plain" ${act('tournamentRules', e.id)}><span>Tournament Rules</span></button>${!directs ? `<button class="small-button wide plain" ${act('contactTournament', e.id)}><span>Contact Director</span></button>` : ''}</div>`);
  },
  settings: () => {
    const note = (title, detail) => card(`<h3>${title}</h3><p>${detail}</p>`, 'note');
    return titled('Settings', `<h2>Your profile</h2>
      <button class="card row" ${act('push', `player/${store.userID}`)}><span><b class="t3">${esc(store.me.name)}</b><span class="soft">${store.isInLeague || store.directedTournaments.length ? store.place(store.userID) : 'Not in a league'}</span></span>${icon('forward', 20, 3)}</button>
      ${store.isInLeague ? note(league.name, `Your ${store.roles().length === 1 ? 'role' : 'roles'}: ${list(store.roles().map(r => r[0].toUpperCase() + r.slice(1)))}<br>League director: ${league.director}`) : ''}
      ${store.directedTournaments.length ? note('Tournaments', `You direct ${list(store.directedTournaments.map(t => t.name))}`) : ''}
      ${note('Handicap', 'GHIN is not connected yet, so handicaps are samples.')}
      ${note('Your scores', 'Scores you enter are saved only in this browser.')}
      ${note('About this preview', `This is a web preview of the Sandbagger iPhone app. <a href="${CODE_URL}">View the Swift code</a>`)}
      <p class="callout soft">Sandbagger 0.1.0, web preview</p>`);
  },
  player: ({ id }) => titled(store.player(id).name, playerDetail(id), { back: true }),
  localLeagues: () => titled('Local Leagues', `${label(info(18), 'Sample leagues, not real ones', 'small')}${localLeagues.map(l => {
    const asked = store.requested.includes(l.name);
    return card(`<div><h2>${l.name}</h2><p class="t3 semi">${l.schedule}</p><p>${l.courseName}<br>${l.city}<br>${l.format}</p><p class="headline">${l.spots === 1 ? '1 open spot' : `${l.spots} open spots`}</p></div>
      ${asked ? label(check(20), `You asked to join. ${l.director} will reply by email.`) + button('Cancel Request', 'request', l.name, { plain: true, aria: `Cancel Request, ${l.name}` })
        : button('Ask to Join', 'request', l.name, { aria: `Ask to Join, ${l.name}` })}`);
  }).join('')}`, { back: true }),
  tourPlayers: ({ id }) => {
    const e = eventByID(id), all = store.byName(e.playerIDs);
    return titled('Players', `<p class="t3">${e.name}</p>${store.canSetUp(e) ? button('Add From Sandbagger', 'push', `tourAdd/${id}`) + button('Add Someone New', 'push', `tourNew/${id}`, { plain: true }) : `<p>${setupLocked}</p>`}
      ${listCard(`${all.length} Entered`, all.map(p => {
        const owed = store.owed(e, p), place = isTeamEvent(e) ? teamOf(e, p)?.name ?? 'No team yet' : handicapNote(p);
        return rowButton('push', `tourPlayer/${id}~${p}`, playerLine(p, `${place}, ${owed ? `owes $${owed}` : 'paid'}`));
      }), 'Tap a player for their payment, or to take them out.')}`, { back: true });
  },
  tourAdd: entry => {
    // Who could be added when this page opened, so nobody jumps out of the list when tapped.
    const e = eventByID(entry.id), all = entry.golfers ??= store.golfersToAdd(e).map(p => p.id);
    return titled('Add Players', `<p class="t3">Tap everyone who is playing in ${e.name}.</p>${all.length ? listCard('Golfers', all.map(p => {
      const isAdded = e.playerIDs.includes(p);
      return pickRow('togglePlayer', p, isAdded ? 'Added' : handicapNote(p), isAdded);
    })) : '<h3>Everyone in Sandbagger is already entered.</h3>'}`, { back: true });
  },
  tourNew: entry => {
    const e = eventByID(entry.id);
    entry.tees ??= 'mens';
    return titled('Add Someone New', `<h3>Name</h3>${typedField('name', 'Name', 'First and last name', entry.name)}<h3>Which tees do they play?</h3>${choices('tees', entry.tees, [['mens', "Men's"], ['womens', "Women's"]])}
      ${e.format === 'net' ? `<h3>Handicap</h3>${typedField('handicap', 'Handicap', 'Such as 14.2', entry.handicap, 'inputmode="decimal"')}` : "<p class=\"soft\">No handicap needed. This tournament doesn't use them.</p>"}
      ${entry.problem ? missingScores(entry.problem) : ''}${button('Add Player', 'addNewPlayer')}`, { back: true });
  },
  tourPlayer: entry => {
    const [eventID, id] = entry.id.split('~'), e = eventByID(eventID), paid = store.paid(e, id), owed = store.owed(e, id);
    const isEntered = e.playerIDs.includes(id), history = store.paymentsOf(e, id);
    const facts = isEntered
      ? [isTeamEvent(e) ? ['Team', teamOf(e, id)?.name ?? 'No team yet'] : ['Handicap strokes', store.handicapStrokes(e, id)], ['Entry fee', `$${e.entryFee}`], ['Paid', `$${paid}`], ['Still owed', `$${owed}`]]
      : [['Status', 'Not playing'], ['Refund to give', `$${paid}`]];
    const team = teammatesOwing(e, id), teamTotal = team.reduce((n, p) => n + store.owed(e, p), 0), forTeam = entry.forTeam && team.length > 1;
    return titled(store.player(id).name, `<p class="t3">${e.name}</p>${saveError()}${listCard('Entry', factRows(facts))}
      ${owed ? `<div><h2>Record a Payment</h2><p class="soft">Collect the money yourself. Sandbagger keeps the record, and doesn't charge cards.</p></div>
        ${team.length > 1 ? `<h3>Who is it for?</h3>${choices('payFor', forTeam ? 'team' : 'one', [['one', `${esc(first(id))}, $${owed}`], ['team', `${team.length} teammates, $${teamTotal}`]])}${forTeam ? `<p class="sub">Pays for ${esc(list(team.map(first)))}.</p>` : ''}` : ''}
        <h3>How did they pay?</h3>${choices('payBy', entry.method, methods.map(m => [m, m[0].toUpperCase() + m.slice(1)]))}
        ${button(`Record $${forTeam ? teamTotal : owed}`, 'recordPayment', '', { off: !entry.method })}` : ''}
      ${history.length ? listCard('Payment History', history.map(p => `<div class="list-row"><div><b>${store.paymentTitle(p)}</b><p class="sub soft">${monthDay(new Date(p.date))}, recorded by ${esc(store.player(p.director).name)}</p></div></div>`), 'Nothing here is ever erased.') : ''}
      ${paid > 0 ? button('Record a Refund', 'takeBack', 'refund', { plain: isEntered }) + button('Payment Was a Mistake', 'takeBack', 'mistake', { plain: true }) : ''}
      ${isEntered && store.canSetUp(e) ? button('Take Out of Tournament', 'removePlayer', '', { plain: true }) : ''}`, { back: true });
  },
  tourPayments: ({ id }) => {
    const e = eventByID(id), owing = store.stillOwing(e), refunds = store.refundsToGive(e), paid = store.byName(e.playerIDs.filter(p => !store.owed(e, p)));
    const add = (ids, amount) => ids.reduce((n, p) => n + amount(p), 0), owedBy = p => store.owed(e, p), paidBy = p => store.paid(e, p);
    const group = (title, note, ids, amount) => (ids.length ? listCard(`${title} (${ids.length})`, ids.map(p =>
      rowButton('push', `tourPlayer/${id}~${p}`, `<div class="paying">${playerLine(p, isTeamEvent(e) ? teamOf(e, p)?.name ?? 'No team' : handicapNote(p))}<b>$${amount(p)}</b></div>`)), note) : '');
    return titled('Payments', `<p class="t3">${e.name}</p>${listCard('Entry Fees', factRows([['Collected', `$${store.collected(e).toLocaleString('en-US')}`], ['Still to come', `$${add(owing, owedBy).toLocaleString('en-US')}`], ...(refunds.length ? [['Refunds to give', `$${add(refunds, paidBy)}`]] : [])]), `$${e.entryFee} a player. Sandbagger keeps the record, and doesn't move money.`)}
      ${group('Still to Pay', 'Tap a player to record a payment.', owing, owedBy)}${group('Refunds to Give', "They paid, and aren't playing anymore.", refunds, paidBy)}${group('Paid', '', paid, paidBy)}`, { back: true });
  },
  tourTeams: ({ id }) => {
    const e = eventByID(id), isOpen = store.canSetUp(e), teamless = store.withoutTeam(e);
    const line = t => `<b>${esc(t.name)}</b><p class="sub soft">${t.playerIDs.length ? names(t) : 'No players yet'}</p><p class="sub">${t.playerIDs.length} of ${teamSize} players</p>`;
    return titled('Teams', `<p class="t3">${e.name}</p>${isOpen ? button('New Team', 'push', `tourTeam/${id}~`) : `<p>${setupLocked}</p>`}
      ${teamless.length ? listCard(`Needs a Team (${teamless.length})`, teamless.map(p => `<div class="list-row">${playerLine(p, handicapNote(p))}</div>`), 'Open a team below to add them, or make a new one.') : ''}
      ${e.teams.length ? listCard(`Teams (${e.teams.length})`, e.teams.map(t => (isOpen ? rowButton('push', `tourTeam/${id}~${t.id}`, line(t)) : `<div class="list-row"><div>${line(t)}</div></div>`)), isOpen ? 'Tap a team to change its name or players.' : '') : ''}`, { back: true });
  },
  tourTeam: entry => {
    const [eventID, teamID] = entry.id.split('~'), e = eventByID(eventID), team = e.teams.find(t => t.id === teamID);
    entry.name ??= team?.name ?? '';
    entry.picked ??= [...team?.playerIDs ?? []];
    const all = [...team?.playerIDs ?? [], ...store.withoutTeam(e)], isFull = entry.picked.length >= teamSize;
    return titled(team ? 'Change Team' : 'New Team', `<h3>Team name</h3>${typedField('name', 'Team name', 'Such as The Fairway Four', entry.name)}
      ${all.length ? listCard(`${entry.picked.length} of ${teamSize} Players`, all.map(p => { const on = entry.picked.includes(p); return pickRow('pickTeammate', p, handicapNote(p), on, isFull && !on); }), isFull ? 'This team is full. Tap a player to take them off.' : "Tap to add or take off. Players on other teams aren't listed.")
        : '<p>Everyone entered is already on a team. You can save this team and add players later.</p>'}
      ${entry.problem ? missingScores(entry.problem) : ''}${button('Save Team', 'saveTeam')}${team ? button('Delete Team', 'deleteTeam', '', { plain: true }) : ''}`, { back: true });
  },
  manage: () => titled('Manage League', `<p class="t3">${league.name}</p>
    ${linkRow('scores', 'Scores This Week', `${store.currentWeek.playerIDs.length - store.owing(store.currentWeek).length} of ${store.currentWeek.playerIDs.length} are in`)}
    ${linkRow('pickScore', 'Correct a Score', 'Fix a score that was already submitted')}
    ${linkRow('substitutes', 'Substitutes', absentCount() ? `${absentCount()} filling in this week` : 'None this week')}
    ${linkRow('requests', 'Join Requests', store.waitingRequests.length ? `${store.waitingRequests.length} waiting for your answer` : 'None waiting')}
    ${linkRow('golfers', 'Golfers', `${teams.length * 2 + store.substitutes.length} in the league`)}`, { back: true }),
  scores: () => {
    const e = store.currentWeek, owing = store.owing(e);
    const progress = id => {
      const saved = store.card(e, id).strokes.filter(s => s != null).length;
      return saved === 0 ? 'No scores yet' : saved === e.holeCount ? 'Every hole scored, not submitted' : `${saved} of ${e.holeCount} holes scored`;
    };
    return titled('Scores This Week', `<p class="t3">${e.name}, ${longDay(e.date)}</p>${owing.length ? '' : '<h2>Every score is in.</h2>'}${e.matchups.map(m => {
      const missing = inMatch(m).filter(id => owing.includes(id));
      return card(`<h3>${m.home.name} vs. ${m.away.name}</h3>${missing.length ? missing.map(id => `<div class="person">${avatar(id, 44)}<div><b class="t3 regular">${esc(store.player(id).name)}</b><p class="soft">${progress(id)}</p></div></div>`).join('') : label(check(20), 'All scores are in')}`);
    }).join('')}`, { back: true });
  },
  pickScore: entry => {
    const index = entry.week ??= store.weeks.length - 1, e = store.weeks[index];
    return titled('Correct a Score', `<h2>Tap the golfer whose score is wrong.</h2><p>Only a league director can change a submitted score. Both teams are told what changed and why.</p>${weekPicker(store.weeks, index, 'pickWeek')}${e.matchups.map(m => {
      const submitted = inMatch(m).filter(id => store.card(e, id).submittedAt);
      return submitted.length ? `<h3>${m.home.name} vs. ${m.away.name}</h3>${submitted.map(id => linkRow(`correct/${e.id}~${id}`, store.player(id).name, `${gross(e, id)} strokes${store.adjustment(e, id) ? `<br>${store.adjustment(e, id)}` : ''}`)).join('')}` : '';
    }).join('')}<p class="callout soft">Scores that aren't submitted yet aren't listed. Golfers can still change those.</p>`, { back: true });
  },
  correct: entry => {
    const [eventID, id] = entry.id.split('~'), e = entry.event = eventByID(eventID), golfer = store.player(id);
    const mine = store.card(e, id).strokes, holes = holesOf(e), h = entry.hole, all = store.correctionsIn(e, [id]);
    const isSame = h != null && entry.strokes[id] === mine[h];
    return titled(golfer.name, `<p class="t3">${e.name}, ${gross(e, id)} strokes in all</p>${saveError()}<h2>Which hole is wrong?</h2>
      ${choices('correctHole', `${h}`, holes.map((x, i) => [`${i}`, `Hole ${x.number}: ${mine[i]}`]), 3)}
      ${h == null ? '' : `<h2>What should hole ${holes[h].number} be?</h2><div class="pair">${golferRow(entry, id)}</div><h2>Why is it changing?</h2>${choices('reason', entry.reason, reasons.map(r => [r, r]), 1)}
        ${button('Change Score', 'changeScore', '', { off: isSame || !entry.reason })}${isSame ? '<p>Tap + or − to set the right score first.</p>' : entry.reason ? '' : '<p>Pick a reason first. Both teams will see it.</p>'}`}
      ${all.length ? `<h2>Changes so far</h2>${all.map(c => card(correctionDetails(c))).join('')}` : ''}`, { back: true });
  },
  substitutes: () => {
    const e = store.currentWeek, regular = regularWeeks.find(w => w.id === e.id);
    const row = id => {
      const golfer = store.player(id), substitute = store.substituteFor(id);
      return substitute ? card(`<div><h3>${store.player(substitute).name}</h3><p class="soft">Playing for ${golfer.name}</p></div>${store.canChangeSubstitute(id) ? button(`Put ${golfer.firstName} Back In`, 'substitute', `/${id}`, { plain: true }) : ''}`)
        : linkRow(`pickSubstitute/${id}`, golfer.name, `${store.index(id).toFixed(1)} handicap`);
    };
    return titled('Substitutes', `<p class="t3">${e.name}, ${longDay(e.date)}</p><h2>Tap a golfer who can't play this week.</h2>${regular.matchups.map(m => {
      const open = inMatch(m).filter(id => store.canChangeSubstitute(id) || store.substituteFor(id));
      return open.length ? `<h3>${m.home.name} vs. ${m.away.name}</h3>${open.map(row).join('')}` : '';
    }).join('')}<p class="callout soft">Golfers who already have scores this week aren't listed.</p>`, { back: true });
  },
  pickSubstitute: ({ id }) => {
    const free = store.substitutes.filter(p => !store.golferReplaced(p.id));
    return titled('', `<h2 class="huge">Who is playing for ${store.player(id).name}?</h2><p class="t3">They use their own handicap. The points go to ${store.team(id).name}.</p>
      ${free.length ? free.map(p => `<button class="card row" ${act('substitute', `${p.id}/${id}`)}><span><b class="t3">${p.name}</b><span class="soft">${store.index(p.id).toFixed(1)} handicap</span></span>${icon('forward', 20, 3)}</button>`).join('') : '<h3>Every substitute is already playing this week.</h3>'}
      <p class="callout soft">Join requests you accept show up here too.</p>`, { back: true, large: false });
  },
  requests: () => titled('Join Requests', `${label(info(18), 'Sample requests. Nobody is emailed.', 'small')}${joinRequests.map(r => {
    const answer = store.answers[r.id], undo = button('Undo', 'answer', `${r.id}/`, { plain: true, aria: `Undo, ${r.name}` });
    return card(`<div><h2>${r.name}</h2><p class="t3">Handicap ${r.handicap.toFixed(1)}</p><p>“${r.message}”</p></div>${answer === 'added' ? label(check(20), `${r.name.split(' ')[0]} is in the league and can fill in as a substitute`) + (store.golferReplaced(r.id) ? `<p>Playing for ${store.player(store.golferReplaced(r.id)).name} this week</p>` : undo)
      : answer === 'declined' ? `<p class="headline">You declined this request</p>${undo}`
        : button('Add to League', 'answer', `${r.id}/added`, { aria: `Add to League, ${r.name}` }) + button('Decline', 'answer', `${r.id}/declined`, { plain: true, aria: `Decline, ${r.name}` })}`);
  }).join('')}`, { back: true }),
  golfers: () => titled('Golfers', `${card(`<h3>League code: ${league.code}</h3><p>Golfers on this list enter it to connect in the app.</p>`, 'note')}
    ${teams.map(t => `<h2>${t.name}</h2>${t.playerIDs.map((id, seat) => linkRow(`player/${id}`, store.player(id).name, `${seat ? 'B' : 'A'} player, ${store.handicap(id).index.toFixed(1)} handicap${notConnected.includes(id) ? "<br>Hasn't connected in the app yet" : ''}`)).join('')}`).join('')}
    <h2>Substitutes</h2><p>They have no team, and fill in when someone can't play.</p>${store.substitutes.map(p => card(`<h3>${p.name}</h3><p class="soft">${store.index(p.id).toFixed(1)} handicap</p>${store.golferReplaced(p.id) ? `<p>Playing for ${store.player(store.golferReplaced(p.id)).name} this week</p>` : ''}`, 'note')).join('')}${sampleNote()}`, { back: true }),
  whoIsPlaying: ({ id }) => {
    const e = eventByID(id), open = store.status(e).playerIDs ?? [], mine = open.includes(store.userID);
    return { top: scoringHeader(), cls: 'scoring', key: 'who', body: `<h1 class="huge">Who are you keeping score for?</h1>
      ${button(mine ? 'My Whole Group' : 'Everyone Left', 'scoreFor', 'all')}<p class="t3">${esc(list(open.map(first)))}</p>
      ${mine ? button('Only Me', 'scoreFor', 'me', { plain: true }) : ''}` };
  },
  score: entry => (entry.isReviewing ? review(entry) : entry.isLeague ? leagueEntry(entry) : tournamentEntry(entry)),
};

// MARK: Home

const saveError = () => (store.saveError ? card(label(warning, store.saveError)) : '');

function stats() {
  const record = store.handicap(store.userID), last = store.lastRound, next = store.nextRound;
  const stat = (title, mark, value, detail) => `<div class="stat"><p>${icon(mark, 20)}${title}</p><b>${value}</b><span>${detail}</span></div>`;
  const change = record && (record.change === 0 ? 'No change'
    : `<strong>${icon(record.change < 0 ? 'down' : 'up', 20)}<span class="hide">${record.change < 0 ? 'Down' : 'Up'} </span>${Math.abs(record.change).toFixed(1)}</strong>`);
  const isToday = next && next.date.toDateString() === new Date().toDateString();
  return `<div class="stats" tabindex="0" role="group" aria-label="Your numbers">
    ${stat('HANDICAP', 'handicap', record ? record.index.toFixed(1) : '–', record ? change : 'None yet')}
    ${stat('LAST ROUND', 'clock', last?.score ?? '–', last ? dayMonth(last.date) : 'None yet')}
    ${stat('NEXT ROUND', 'clock', next ? (isToday ? 'Today' : `${fmt({ weekday: 'short' })(next.date)}.`) : '–', next ? dayMonth(next.date) : 'None yet')}</div>`;
}

const nextCard = e => `<article class="next"><canvas aria-hidden="true"></canvas><div class="photo" aria-hidden="true"></div><div class="about-next">
  <p class="headline">${esc(kindLabel(e))}</p><h2>${esc(store.title(e))}</h2><p>${clock(e.date)} • ${longDay(e.date)}<br>${e.course.name}, ${e.holeCount} holes</p>${eventAction(e, true)}</div></article>`;

/** Start, resume or see the event, whichever fits right now. */
function eventAction(e, isOnCard = false) {
  const status = store.status(e);
  const go = (text, action = 'play') => `<button class="${isOnCard ? 'on-card' : 'big'}" ${act(action, action === 'push' ? `event/${e.id}` : e.id)} aria-label="${esc(`${text}, ${e.name}`)}"><span>${text}</span></button>`;
  if (status.is === 'done') return label(check(20), 'All scores are in');
  if (status.is === 'underway') return go(status.nextHole ? `Resume at Hole ${status.nextHole}` : 'Review and Submit');
  if (!isOpenForScoring(e)) return go('View Details', 'push');
  return status.playerIDs.includes(store.userID) ? go('Start Round') : label(check(20), 'Your score is in') + go('Enter Other Scores');
}

function eventRow(e) {
  const m = store.matchup(e), ids = m ? inMatch(m) : teamOf(e, store.userID)?.playerIDs ?? [store.userID, ...e.playerIDs.filter(id => id !== store.userID)];
  return `<button class="event" ${act('push', `event/${e.id}`)} aria-label="${esc(`${e.name}, ${store.title(e)}, ${spokenDay(e.date)} at ${clock(e.date)}, ${shortFacts(e)}`)}">
    <span class="date"><b>${fmt({ month: 'short' })(e.date).toUpperCase()}</b><strong>${e.date.getDate()}</strong><small>${clock(e.date)}</small></span>
    <span class="what"><b class="t2">${esc(store.title(e))}</b><span class="sub soft">${esc(shortFacts(e))}</span>
    <span class="faces">${ids.slice(0, 4).map(id => avatar(id)).join('')}${ids.length > 4 ? `<b class="sub soft">+${ids.length - 4}</b>` : ''}</span></span></button>`;
}

function joinCards() {
  if (store.profile?.id === 'justJoined') {
    return card(`<h2>Just joined a league?</h2><p class="t3">Connect to see your matches and enter your scores. It takes about a minute.</p>${button('Connect to Your League', 'connect')}`);
  }
  return localLeagues.filter(l => store.requested.includes(l.name))
    .map(l => card(`<p class="headline soft">Waiting to hear back</p><h2>${l.name}</h2><p>${l.director} runs this league and will reply by email.</p>`)).join('')
    + card(`<h2>Find a league near you</h2><p class="t3">See when they play and how many spots are open.</p>${button('See Local Leagues', 'push', 'localLeagues')}`)
    + card(`<h2>Already have a league code?</h2>${button('Enter My Code', 'connect', '', { plain: true })}`);
}

/** The gradient mesh behind the next event: place on the card and color, as in Figma. Same as the app's `CardGradient`. */
const cardSpots = [
  [0.17, 0.15, 0xE1, 0xEF, 0xC4], // Pale Green
  [0.6943, 0.1538, 0x9E, 0xCA, 0x40], // Lime
  [0.85, 0.44, 0x8E, 0xB6, 0x3A], // Leaf
  [0.4165, 0.5466, 0x7E, 0xA2, 0x33], // Olive
  [0.19, 0.79, 0x25, 0x67, 0x3E], // Forest
  [0.84, 0.86, 0x21, 0x5D, 0x38], // Deep Forest
];
/** The nearest colors count the most. */
function drawCardGradient(canvas) {
  const { clientWidth: w, clientHeight: h } = canvas;
  if (!w || canvas.dataset.size === `${w}x${h}`) return;
  canvas.dataset.size = `${w}x${h}`;
  // A quarter of the size is enough. The browser smooths it when it stretches.
  const columns = canvas.width = Math.ceil(w / 4), rows = canvas.height = Math.ceil(h / 4);
  const c = canvas.getContext('2d'), image = c.createImageData(columns, rows);
  for (let i = 0; i < columns * rows; i++) {
    const x = (i % columns + 0.5) / columns, y = (Math.floor(i / columns) + 0.5) / rows, sum = [0, 0, 0];
    let total = 0;
    for (const [px, py, ...rgb] of cardSpots) {
      const weight = 1 / Math.max(Math.hypot((x - px) * w, (y - py) * h), 1) ** 3;
      rgb.forEach((v, k) => sum[k] += weight * v);
      total += weight;
    }
    image.data.set([...sum.map(v => v / total), 255], i * 4);
  }
  c.putImageData(image, 0, 0);
}

// MARK: League and tournaments

const gross = (e, id) => store.card(e, id).strokes.reduce((a, b) => a + b, 0);
const pencil = size => `<span class="pencil">${icon('pencil', size)}</span>`;
/** Who changed what, why, and what it did to the match. */
const correctionDetails = c => `<div class="correction"><p class="semi">${esc(store.summary(c))}</p><p>Reason: ${c.reason}</p><p>${store.effect(c)}</p><p class="callout soft">Changed ${longDay(new Date(c.date))}</p></div>`;
/** Tells a golfer about a change to their match. It stays on Home until they have read it. */
const correctionNotice = c => {
  const { event, matchup: m } = store.matchOf(c);
  return card(`<h3 class="label">${pencil(22)}<span>A score in your match was changed</span></h3><p>${event.name}, ${m.home.name} vs. ${m.away.name}</p>${correctionDetails(c)}
    ${button('View Scorecard', 'correctionCard', c.id, { plain: true })}${button('OK, Got It', 'markRead', c.id)}`, 'mine notice');
};
const absentCount = () => Object.keys(store.substitutions[store.currentWeek.id] ?? {}).length;
/** A card that opens another page. */
const linkRow = (page, title, detail) => `<button class="card row" ${act('push', page)}><span><b class="t3">${esc(title)}</b><span class="soft">${detail}</span></span>${icon('forward', 20, 3)}</button>`;

/** This golfer's match from first tee to final result: how it stands, who plays whom, and what to do next. */
function matchupCard(e, m) {
  const status = store.status(e), isDone = status.is === 'done', r = store.result(e, m);
  const day = fmt({ weekday: 'short', month: 'short', day: 'numeric' })(e.date), hole = holesOf(e).findIndex(h => h.number === status.nextHole);
  const [stage, place] = {
    done: () => [badge('Complete', 'info'), day],
    underway: () => [badge('Live', 'success'), hole < 0 ? 'Every hole is scored' : `Hole ${status.nextHole} • ${parLabel({ event: e, ids: status.playerIDs }, hole)}`],
    ready: () => [badge(status.playerIDs.includes(store.userID) ? 'Not started' : 'Waiting for scores', 'neutral'), `${day} • ${clock(e.date)}`],
  }[status.is]();
  const best = r && Math.max(r.homePoints, r.awayPoints), least = r && Math.min(r.homePoints, r.awayPoints);
  const note = status.is === 'underway' ? "You're keeping score" : !isOpenForScoring(e) ? 'You can enter scores on the day of the round' : !r ? '' : best === least ? `Tied, ${pointsLabel(best)} points each`
    : `${r.homePoints > r.awayPoints ? m.home.name : m.away.name} won, ${pointsLabel(best)} points to ${pointsLabel(least)}`;
  const golfer = (id, side) => {
    const isSub = store.isSubstitute(e, id), index = store.index(id).toFixed(1);
    return `<div class="opponent ${side}"><span class="photo-of">${avatar(id, 36)}${isSub ? '<img src="assets/substitute.svg" width="14" height="14" alt="">' : ''}</span><div><div class="named"><b>${esc(first(id))}</b>${strokeDots(id, store.strokesReceived(e, id).reduce((a, b) => a + b, 0))}</div><p class="sub soft">${isSub ? `Substitute, ${index}` : `${index} handicap`}</p></div></div>`;
  };
  const play = isDone ? '' : status.is === 'underway' ? (hole < 0 ? 'Review and Submit' : 'Resume Scoring') : status.playerIDs.includes(store.userID) ? 'Start Round' : 'Enter Other Scores';
  const small = (text, action, value, plain) => `<button class="small-button${plain ? ' plain' : ''}" ${act(action, value)} aria-label="${esc(action === 'play' ? `${text}, ${e.name}` : text)}"${action === 'play' && !isOpenForScoring(e) ? ' disabled' : ''}><span>${text}</span></button>`;
  const hasScores = inMatch(m).some(id => store.card(e, id).strokes.some(x => x != null));
  return `<article class="card matchup">
    <div class="state">${stage}<span>${place}</span></div>
    <div class="center"><h2>${m.home.name} vs. ${m.away.name}</h2>${note ? `<p class="sub soft">${note}</p>` : ''}</div>
    <div class="pairings">${pairings(m).map(p => `<div class="pairing">${golfer(p.home, 'left')}${golfer(p.away, 'right')}</div>`).join('')}</div>
    <div class="actions">${play ? small(play, 'play', e.id) : ''}${hasScores ? small('View Scorecard', 'matchCard', `${e.id}/${m.id}`, !!play) : ''}</div></article>`;
}

/** Two or three views of the same page, in one box. */
const tabStrip = (action, shown, tabs) => `<div class="tabs" role="group">${tabs.map(([value, title]) => `<button ${act(action, value)} aria-pressed="${value === shown}">${title}</button>`).join('')}</div>`;

/** The week or tournament on screen, with a button on each side to move to the others. */
function weekPicker(weeks, index, action, { noun = 'week', detail } = {}) {
  const step = (by, mark, name) => `<button ${act(action, by)} aria-label="${name}"${weeks[index + by] ? '' : ' disabled'}>${icon(mark, 24, 2.5)}</button>`;
  return `<div class="week">${weeks.length > 1 ? step(-1, 'back', `Previous ${noun}`) : ''}<div aria-live="polite"><h2>${weeks[index].name}</h2><p class="sub">${monthDay(weeks[index].date)}</p>${detail ? `<p class="sub">${detail}</p>` : ''}</div>${weeks.length > 1 ? step(1, 'forward', `Next ${noun}`) : ''}</div>`;
}

// MARK: League lists

/** A titled list on one card, with a line between the rows. */
const listCard = (title, rows, note = '') => `<section class="list"><h2>${esc(title)}</h2>${note ? `<p class="sub soft">${esc(note)}</p>` : ''}<div class="rows">${rows.join('')}</div></section>`;
/** `needsAttention` shows the warning color instead of the green. Always say what is missing too. */
const rowButton = (action, value, html, isMine, needsAttention) => `<button class="list-row${needsAttention ? ' attention' : isMine ? ' mine' : ''}" ${act(action, value)}><div>${html}</div>${icon('forward', 16, 3)}</button>`;
const plural = points => `${pointsLabel(points)} ${points > 0 && points <= 1 ? 'point' : 'points'}`;

/** Where the team stands. The top three get a medal. */
function standingBanner(row, title) {
  const color = ['#C2921A', '#87919A', '#B9733A'][row.place - 1], mark = color ? medal(row.place, color) : '';
  return `<div class="standing${color ? '' : ' plain-place'}">${mark}<div><p class="sub">${title}</p><p class="t2">${row.title}</p></div>${mark}</div>`;
}

/** Both teams, one above the other, with their points on the right. The winner is bold. */
function matchPoints(e, m) {
  const r = store.result(e, m);
  const line = (name, points, other) => `<p class="team${points > other ? ' won' : ''}"><span>${name}${points > other ? `${check(16)}<span class="hide">Winner</span>` : ''}</span><b>${r ? pointsLabel(points) : ''}</b></p>`;
  return line(m.home.name, r?.homePoints, r?.awayPoints) + line(m.away.name, r?.awayPoints, r?.homePoints);
}
const missingScores = text => `<p class="label missing">${warning}<span>${esc(text)}</span></p>`;
const needsMine = (e, m) => !!store.myTeam && store.matchupOf(store.myTeam, e) === m && store.owesScores(e);
const matchRow = (e, m, { caption, isMine } = {}) => rowButton('matchCard', `${e.id}/${m.id}/result`, `${caption ? `<p class="sub soft">${caption}</p>` : ''}${matchPoints(e, m)}${needsMine(e, m) ? missingScores(store.missing(e, m)) : store.result(e, m) ? '' : `<p class="sub soft">${esc(store.missing(e, m))}</p>`}${store.correctionsIn(e, inMatch(m)).length ? `<p class="label adjusted">${pencil(16)}Score adjusted</p>` : ''}`, isMine, needsMine(e, m));
const scoreRow = (e, r, caption) => rowButton('golferWeek', `${e.id}/${r.id}`, `<div class="ranked"><b>${r.place}</b><div><p class="semi">${esc(store.player(r.id).name)}</p>${store.isSubstitute(e, r.id) ? '<p class="sub medium">Substitute</p>' : ''}<p class="sub soft">${caption}</p>${store.adjustment(e, r.id) ? `<p class="sub medium">${store.adjustment(e, r.id)}</p>` : ''}</div><b class="t2">${r.net}<span class="hide"> net</span></b></div>`, r.id === store.userID);

/** Matches that still need a new day. They stay listed on the current week until they are played. */
function makeups(e, team) {
  const open = store.postponed.filter(p => (e.id === store.currentWeek.id || e.id === p.event.id) && (!team || [p.matchup.home.id, p.matchup.away.id].includes(team.id)));
  return open.length ? listCard('Schedule Makeup', open.map(p => rowButton('makeup', p.matchup.id, `<p class="semi">${p.matchup.home.name} vs. ${p.matchup.away.name}</p><p class="sub soft flagged">${badge('Reschedule', 'warn')}From ${p.event.name}, ${monthDay(p.event.date)}</p>`))) : '';
}

/** This golfer's own team: where it stands, the week's match, and everything it has played so far. */
function teamBoard(team, e) {
  const isFuture = store.isStillToCome(e), isNow = e.id === store.currentWeek.id, mine = store.matchup(e), m = store.matchupOf(team, e);
  const isPostponed = store.postponed.some(p => p.matchup.id === m.id);
  // With a substitute playing, there is nothing here for this golfer to score.
  const match = mine ? (isPostponed ? '' : matchupCard(e, mine))
    : `${store.substituteFor(store.userID) ? card(label(info(20), `${store.player(store.substituteFor(store.userID)).name} is playing for you this week`)) : ''}${store.result(e, m) ? '' : listCard("Your Team's Match", [matchRow(e, m)])}`;
  if (isFuture) return match;
  const weeks = store.weeksThrough(e);
  // This week's match has its own card above until its scores are in.
  const matches = weeks.map(w => [w, store.matchupOf(team, w)]).filter(([w, x]) => w.id !== store.currentWeek.id || store.result(w, x));
  const scores = weeks.flatMap(w => store.leaderboard(w).filter(r => store.golfersOf(team, w).includes(r.id)).map(r => scoreRow(w, r, `${w.name} • ${r.gross} strokes`)));
  return `${standingBanner(store.standingsThrough(e).find(r => r.team.id === team.id), isNow ? 'Current Standing' : `Standing after ${e.name}`)}${match}${makeups(e, team)}
    ${matches.length ? listCard('Match Results', matches.map(([w, x]) => matchRow(w, x, { caption: `${w.name.toUpperCase()} • ${holesLabel(w)}` }))) : ''}
    ${scores.length ? listCard('Individual Results', scores, 'Net score is on the right: strokes minus handicap.') : ''}`;
}

/** The whole league's week. */
function resultsBoard(e) {
  if (store.isStillToCome(e)) return listCard('Matches', e.matchups.map(m => `<p class="list-row">${m.home.name} vs. ${m.away.name}</p>`), `${holesLabel(e)} at ${e.course.name}`);
  const rows = store.leaderboard(e), team = store.myTeam;
  return `${makeups(e)}${listCard('Match Results', e.matchups.map(m => matchRow(e, m, { isMine: !!team && [m.home.id, m.away.id].includes(team.id) })))}
    ${rows.length ? listCard('Individual Results', rows.map(r => scoreRow(e, r, `${r.gross} strokes, ${r.handicap} handicap`)), 'Net score is on the right: strokes minus handicap. Lowest wins.') : card('<p>No scores have been submitted yet.</p>')}`;
}

const standingsBoard = () => listCard('Team Standings', store.standings.map(r => rowButton('teamSeason', r.team.id, `<div class="ranked"><b>${r.label}</b><div><p class="semi">${r.team.name}</p><p class="sub soft">${r.record}</p>${r.team.id === store.myTeam?.id && store.owesScores(store.currentWeek) ? missingScores(`${store.currentWeek.name} scores missing`) : ''}${store.adjustments(r.team).map(t => `<p class="sub medium">${t}</p>`).join('')}</div><div class="points"><b class="t2">${pointsLabel(r.points)}</b><p class="sub soft">${r.points > 0 && r.points <= 1 ? 'Point' : 'Points'}</p></div></div>`, r.team.id === store.myTeam?.id, r.team.id === store.myTeam?.id && store.owesScores(store.currentWeek))), `Through ${store.currentWeek.name}. Tap a team to see every week.`);

// MARK: League sheets

const factRows = facts => facts.map(([name, value]) => `<p class="fact list-row">${name}<b>${esc(value)}</b></p>`);

/** Everything about one golfer's round in one week. */
function golferWeek(e, id) {
  const golfer = store.player(id), board = store.leaderboard(e), row = board.find(r => r.id === id), m = store.matchup(e, id), other = store.opponent(e, id);
  const line = m && store.result(e, m)?.lines.find(l => l.home === id || l.away === id), outcomes = store.outcomes(e, id), holes = what => outcomes.filter(o => o === what).length;
  const team = m ? (m.home.playerIDs.includes(id) ? m.home : m.away).name : `${store.index(id).toFixed(1)} handicap`, pars = parsFor(e, golfer), over = store.card(e, id).strokes.map((x, i) => x - pars[i]), count = test => over.filter(test).length;
  const changes = store.correctionsIn(e, [id]);
  return `<div class="person">${avatar(id, 40)}<div><h2>${esc(golfer.name)}</h2><p class="sub soft">${store.isSubstitute(e, id) ? `Substitute for ${team}` : team}</p><p class="sub soft">${longDay(e.date)} • ${holesLabel(e)}</p></div></div>
    ${listCard('Score', factRows([['Place', `${row.place} of ${board.length}`], ['Strokes', `${row.gross} (${toPar(row.gross, parFor(e, golfer))})`], ['Handicap strokes', `−${row.handicap}`], ['Net score', row.net]]))}
    ${!m ? roundCard(e, [id]) : `${listCard(`Match against ${store.player(other).name}`, factRows([['Holes won', holes('won')], ['Holes lost', holes('lost')], ['Holes tied', holes('tied')], ['Points for the team', line ? pointsLabel(line.home === id ? line.homePoints : line.awayPoints) : 'Waiting']]), line ? store.explain(m, line) : store.missing(e, m))}
    <section class="list"><h2>Scorecard</h2><div class="card">${scoreTable(e, m, id)}</div></section>`}
    ${listCard('Hole by Hole', factRows([['Birdies or better', count(x => x < 0)], ['Pars', count(x => x === 0)], ['Bogeys', count(x => x === 1)], ['Double bogeys or more', count(x => x > 1)]]))}
    ${changes.length ? listCard('* Changed by the League Director', changes.map(c => `<div class="list-row">${correctionDetails(c)}</div>`)) : ''}`;
}

/** A team's season so far, one week at a time. */
function teamSeason(team) {
  const standing = store.standings.find(r => r.team.id === team.id);
  return `${standingBanner(standing, `${plural(standing.points)}, ${standing.record}`)}${listCard('Every Week', store.weeksThrough(store.currentWeek).map(w => {
    const m = store.matchupOf(team, w), isHome = m.home.id === team.id, r = store.result(w, m), board = store.leaderboard(w);
    const [ours, theirs] = r ? (isHome ? [r.homePoints, r.awayPoints] : [r.awayPoints, r.homePoints]) : [];
    return `<div class="list-row week-row"><p class="sub soft">${w.name.toUpperCase()} • ${monthDay(w.date)}</p><p class="team won"><span>vs. ${(isHome ? m.away : m.home).name}</span>${r ? `<b>${ours > theirs ? 'Won' : ours < theirs ? 'Lost' : 'Tied'} ${pointsLabel(ours)} to ${pointsLabel(theirs)}</b>` : ''}</p>${r ? '' : `<p>${esc(store.missing(w, m))}</p>`}
      ${store.golfersOf(team, w).map(id => [id, board.find(b => b.id === id)]).filter(([, b]) => b).map(([id, b]) => `<p class="team sub"><span>${esc(store.player(id).name)}${store.isSubstitute(w, id) ? ' (substitute)' : ''}</span><span class="soft">${b.gross} strokes, ${b.net} net</span></p>${store.adjustment(w, id) ? `<p class="sub medium">${store.adjustment(w, id)}</p>` : ''}`).join('')}</div>`;
  }))}`;
}

/** A postponed match: what happened and what to do about it. */
function makeup(id) {
  const { event: e, matchup: m, reason } = store.postponed.find(p => p.matchup.id === id), names = pairings(m).map(p => `${first(p.home)} and ${first(p.away)}`);
  return `<div>${badge('Reschedule', 'warn')}</div><h2>${m.home.name} vs. ${m.away.name}</h2><p>${reason}</p>
    ${listCard('The Match', factRows([['First planned for', `${e.name}, ${monthDay(e.date)}`], ['Holes', holesLabel(e)], ['New day', 'Not picked yet'], ['A players', names[0]], ['B players', names[1]]]))}
    <p>The two teams agree on a new day, then tell ${league.director}, the league director. Neither team gets points until the match is played.</p>
    ${inMatch(m).includes(store.userID) ? button(`Message ${league.director}`, 'contact', 'Schedule a makeup') : ''}`;
}

function contact(s) {
  if (s.step === 'sent') return `<div class="t2 label">${check(24)}<span>Your message is ready</span></div><p>The finished app will send it to ${s.director} by ${league.contact}. This is a demo, so nothing was sent.</p>${card(`<p class="message">${esc(s.message)}</p>`)}${button('Done', 'back')}`;
  return `<p>Your message goes to ${s.director}, the ${s.role}, by ${league.contact}.</p><h2 class="headline">What is it about?</h2>${choices('contactTopic', s.topic, Object.keys(contactTopics).filter(t => s.role === 'league director' || t !== 'Schedule a makeup').map(t => [t, t]), 1)}
    ${s.topic ? `<h2 class="headline">Your message</h2><textarea class="card find" id="message" rows="6" aria-label="Your message">${esc(s.message)}</textarea>${button('Send', 'sendMessage', '', { off: !s.message.trim() })}` : ''}`;
}
/** Starts the message, but never replaces words the golfer typed. */
function startMessage(s, topic) {
  s.topic = topic;
  if (s.message !== s.filledIn) return;
  s.message = s.filledIn = `Hi ${s.director.split(' ')[0]}, this is ${store.me.name}. ${contactTopics[topic](s.about)}`;
}

// MARK: Tournaments

/** What each kind is called, and one line about it. */
const formats = { net: ['Net score', 'Net score with handicaps'], bestBall: ['Team best ball', 'Fundraiser, team best ball'] };
const names = team => esc(list(team.playerIDs.map(first)));

// Directing a tournament
const setupLocked = "Scores are in, so players and teams can't change. You can still record payments.";
const handicapNote = id => (store.index(id) == null ? 'No handicap' : `${store.index(id).toFixed(1)} handicap`);
const playerLine = (id, detail) => `<div class="opponent">${avatar(id, 36)}<div><b>${esc(store.player(id).name)}</b><p class="sub soft">${esc(detail)}</p></div></div>`;
/** Tap to choose, tap again to undo. */
const pickRow = (action, id, detail, isPicked, off) => `<button class="list-row pick${isPicked ? ' mine' : ''}" ${act(action, id)} aria-pressed="${!!isPicked}"${off ? ' disabled' : ''}>${playerLine(id, detail)}${isPicked ? check(24) : '<i class="empty"></i>'}</button>`;
/** What is typed is kept on the page that is open, under `key`. */
const typedField = (key, name, hint, value = '', extra = '') => `<input class="card find" data-field="${key}" aria-label="${name}" placeholder="${hint}" value="${esc(value)}" autocomplete="off" autocorrect="off" spellcheck="false" enterkeyhint="done" ${extra}>`;
const teammatesOwing = (e, id) => (teamOf(e, id)?.playerIDs ?? []).filter(p => store.owed(e, p) > 0);

/** Leads the director from Home to each tournament they run. */
function directedTournaments() {
  const all = store.directedTournaments;
  return all.length ? listCard('Tournaments You Direct', all.map(e => {
    const toDo = store.toDo(e);
    return rowButton('openTournament', e.id, `<b>${e.name}</b><p class="sub soft">${fmt({ weekday: 'short', month: 'short', day: 'numeric' })(e.date)}</p><p class="sub">${toDo.length ? toDo.join('<br>') : 'Nothing left to do'}</p>`);
  })) : '';
}

/** What the director runs, and what still needs doing. */
function manageTournament(e) {
  const teamless = store.withoutTeam(e).length, owing = store.stillOwing(e).length, refunds = store.refundsToGive(e).length;
  const toPay = [...(owing ? [`${owing} still to pay`] : []), ...(refunds ? [refunds === 1 ? '1 refund to give' : `${refunds} refunds to give`] : [])].join(', ');
  const row = (page, title, detail, toDo) => rowButton('push', `${page}/${e.id}`, `<b>${title}</b><p class="sub soft">${detail}</p>${toDo ? missingScores(toDo) : ''}`, false, !!toDo);
  return `${listCard('Run This Tournament', [
    row('tourPlayers', 'Players', `${e.playerIDs.length} entered`),
    ...(isTeamEvent(e) ? [row('tourTeams', 'Teams', e.teams.length === 1 ? '1 team' : `${e.teams.length} teams`, teamless && (teamless === 1 ? '1 player needs a team' : `${teamless} players need a team`))] : []),
    row('tourPayments', 'Payments', `$${store.collected(e).toLocaleString('en-US')} collected`, toPay),
  ], store.canSetUp(e) ? '' : setupLocked)}
  ${listCard('Details', factRows([['Date', fmt({ weekday: 'short', month: 'short', day: 'numeric' })(e.date)], ['Start', clock(e.date)], ['Course', e.course.name], ['Scoring', formats[e.format][0]], ['Entry fee', `$${e.entryFee} a player`], ...(e.cause ? [['Raises money for', e.cause]] : [])]))}`;
}

/** Where this golfer or their team stands, what to do next, and how the tournament is won. */
function myTournament(e) {
  const isTeam = isTeamEvent(e), row = isTeam ? store.teamLeaderboard(e).find(r => r.team.playerIDs.includes(store.userID)) : store.leaderboard(e).find(r => r.id === store.userID);
  const place = row && (isTeam ? row : { place: parseInt(row.place.replace('T', ''), 10), title: `${row.place.startsWith('T') ? 'Tied for ' : ''}${ordinal(parseInt(row.place.replace('T', ''), 10))} Place` });
  const facts = [['Scoring', formats[e.format][0]], ...(isTeam ? [['Handicaps', 'Not used'], ['Raises money for', e.cause]] : [['Your handicap strokes', store.handicapStrokes(e, store.userID)]]), ['Your entry fee', `$${e.entryFee}, ${store.owed(e, store.userID) ? 'not paid yet' : 'paid'}`], ['Course', e.course.name], ['Holes', e.holeCount]];
  return `${place ? standingBanner(place, 'Current Standing') : ''}${tournamentCard(e, row)}${listCard('How It Works', factRows(facts), isTeam
    ? "Everyone plays their own ball. On each hole, only your team's lowest score counts. The lowest total wins." : 'Your net score is your strokes minus your handicap strokes. The lowest net score wins.')}`;
}

/** This golfer's round, or their team's. Looks like the league's match card. */
function tournamentCard(e, row) {
  const status = store.status(e), team = teamOf(e, store.userID), ids = team?.playerIDs ?? [store.userID], isDone = status.is === 'done';
  const day = fmt({ weekday: 'short', month: 'short', day: 'numeric' })(e.date), hole = holesOf(e).findIndex(h => h.number === status.nextHole);
  const [stage, place] = {
    done: () => [badge('Complete', 'info'), day],
    underway: () => [badge('Live', 'success'), hole < 0 ? 'Every hole is scored' : `Hole ${status.nextHole} • ${parLabel({ event: e, ids: status.playerIDs }, hole)}`],
    ready: () => [badge('Not started', 'neutral'), `${day} • ${clock(e.date)}`],
  }[status.is]();
  const note = isDone ? (team ? `${row.total} strokes, team best ball` : `${row.gross} strokes − ${row.handicap} handicap = ${row.net} net`)
    : status.is === 'underway' ? "You're keeping score" : !isOpenForScoring(e) ? 'You can enter scores on the day of the round' : team ? 'One person can keep score for the whole team' : '';
  const play = isDone ? '' : status.is === 'ready' ? 'Start Round' : hole < 0 ? 'Review and Submit' : 'Resume Scoring';
  // One golfer's sheet explains a finished score, so it waits for one.
  const showsCard = team ? ids.some(id => store.card(e, id).strokes.some(x => x != null)) : isDone;
  return `<article class="card matchup"><div class="state">${stage}<span>${place}</span></div>
    <div class="center"><h2>${esc(team?.name ?? store.me.name)}</h2>${note ? `<p class="sub soft">${note}</p>` : ''}</div>
    ${team ? `<div class="foursome">${ids.map(id => `<div class="opponent">${avatar(id, 36)}<b>${esc(first(id))}</b></div>`).join('')}</div>` : ''}
    <div class="actions">${play ? `<button class="small-button" ${act('play', e.id)} aria-label="${esc(`${play}, ${e.name}`)}"${isOpenForScoring(e) ? '' : ' disabled'}><span>${play}</span></button>` : ''}${showsCard ? `<button class="small-button${play ? ' plain' : ''}" ${team ? act('teamRound', `${e.id}/${team.id}`) : act('golferWeek', `${e.id}/${store.userID}`)}><span>View Scorecard</span></button>` : ''}</div></article>`;
}

/** Submitted scores only, best first. */
function tournamentLeaders(e) {
  const isTeam = isTeamEvent(e), rows = isTeam ? store.teamLeaderboard(e) : store.leaderboard(e);
  if (!rows.length) return card('<p>No scores have been submitted yet.</p>');
  const waiting = isTeam ? e.teams.filter(t => !rows.some(r => r.team === t)).map(t => t.name) : store.owing(e).map(id => store.player(id).name);
  return `${isTeam
    ? listCard('Leaderboard', rows.map(r => rowButton('teamRound', `${e.id}/${r.team.id}`, `<div class="ranked"><b>${r.label}</b><div><p class="semi">${esc(r.team.name)}</p><p class="sub soft">${names(r.team)}</p></div><b class="t2">${r.total}<span class="hide"> strokes</span></b></div>`, r.team.playerIDs.includes(store.userID))), "Each team's total is on the right, with no handicaps. Lowest wins. Tap a team to see which scores counted.")
    : listCard('Leaderboard', rows.map(r => scoreRow(e, r, `${r.gross} strokes, ${r.handicap} handicap`)), 'Net score is on the right: strokes minus handicap. Lowest wins.')}
    ${waiting.length ? `<p class="sub soft">Still waiting for scores from ${esc(list(waiting))}.</p>` : ''}`;
}

function tournamentPlayers(e) {
  if (isTeamEvent(e)) {
    const mine = teamOf(e, store.userID); // first
    const group = (title, ids, note) => listCard(title, ids.map(id => `<div class="list-row"><div class="opponent">${avatar(id, 40)}<b>${esc(store.player(id).name)}</b></div></div>`), note), teamless = store.withoutTeam(e);
    return [...(mine ? [mine] : []), ...e.teams.filter(t => t !== mine)].map(t => group(t.name, t.playerIDs, t === mine ? 'Your team' : '')).join('') + (teamless.length ? group('No Team Yet', teamless, '') : '');
  }
  const all = e.playerIDs.map(id => store.player(id)).sort((a, b) => a.name.localeCompare(b.name));
  return listCard(`${all.length} Players`, all.map(p => {
    const n = store.handicapStrokes(e, p.id);
    return rowButton('push', `player/${p.id}`, `<div class="opponent">${avatar(p.id, 40)}<div><b>${esc(p.name)}</b><p class="sub soft">${store.index(p.id).toFixed(1)} handicap, ${n} ${n === 1 ? 'stroke' : 'strokes'} here</p></div></div>`, p.id === store.userID);
  }), 'Sample handicaps, not from GHIN. Tap a player to see more.');
}

/** Hole by hole scores for a whole round, nine holes at a time. A team's shows which score counted. */
function roundCard(e, ids) {
  const isTeam = isTeamEvent(e), holes = holesOf(e), cards = ids.map(id => store.card(e, id).strokes), best = bestBall(cards);
  const total = all => { const saved = all.filter(x => x != null); return saved.length ? saved.reduce((a, b) => a + b, 0) : ''; };
  const line = (title, values, end, extra = '') => `<div class="line ${extra}"><span>${title}</span>${values.map(v => `<span>${v ?? ''}</span>`).join('')}<b>${end}</b></div>`;
  const nines = [0, 9].filter(from => from < e.holeCount).map(from => {
    const nine = all => all.slice(from, from + 9);
    const pars = [['mens', 'M'], ['womens', 'F']].filter(([tees]) => ids.some(id => store.player(id).tees === tees)).map(([tees, letter]) => { const all = nine(holes).map(h => (tees === 'womens' ? h.womensPar : h.par)); return line(`Par (${letter})`, all, total(all)); });
    const scores = ids.map((id, i) => {
      const mine = nine(cards[i]), par = nine(parsFor(e, store.player(id))), counts = mine.map((x, h) => isTeam && x != null && x === best[from + h]);
      const spoken = mine.flatMap((x, h) => (x == null ? [] : [`hole ${holes[from + h].number}, ${x}${counts[h] ? ', counted' : ''}`]));
      const cells = mine.map((x, h) => { const over = (x ?? par[h]) - par[h]; return `<i class="mark${counts[h] ? ' won' : ''}${over < 0 ? ' under' : over > 0 ? ' over' : ''}${Math.abs(over) > 1 ? ' double' : ''}">${x ?? ''}</i>`; });
      return `<div role="img" aria-label="${esc(first(id))}: ${spoken.length ? `${spoken.join('; ')}. Total ${total(mine)}` : 'no scores yet'}">${line(esc(first(id)), cells, total(mine), 'scores')}</div>`;
    });
    return `<div class="nine">${line('HOLE', nine(holes).map(h => h.number), from ? 'In' : 'Out', 'head')}${pars.join('')}${scores.join('')}${isTeam ? line('Team', nine(best), total(nine(best)), 'head') : ''}</div>`;
  });
  return `<section class="list"><h2>Scorecard</h2>${isTeam ? '<p class="sub soft">Green is the lowest score on the hole, the one that counts.</p>' : ''}<div class="card"><div class="table">${nines.join('')}</div></div></section>`;
}

/** How a team's total was made, hole by hole. */
function teamRound(e, team) {
  const rows = store.teamLeaderboard(e), row = rows.find(r => r.team.id === team.id), cards = team.playerIDs.map(id => store.card(e, id).strokes), best = bestBall(cards);
  return `<h2>${esc(team.name)}</h2>${row ? listCard('Score', factRows([['Place', `${row.label} of ${rows.length}`], ['Team best ball', `${row.total} strokes`], [`Compared to par ${coursePar}`, toPar(row.total, coursePar)]])) : "<p>The team's total counts once every hole is scored and submitted.</p>"}
    ${roundCard(e, team.playerIDs)}${listCard('Scores That Counted', factRows(team.playerIDs.map((id, i) => { const n = cards[i].filter((x, h) => x != null && x === best[h]).length; return [esc(store.player(id).name), n === 1 ? '1 hole' : `${n} holes`]; })), 'When golfers tie for the lowest score on a hole, it counts for each of them here.')}`;
}

const sampleNote = () => label(info(18), 'Sample handicaps, not from GHIN', 'small');
const plain = text => text.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();

function playerDetail(id) {
  const r = store.handicap(id);
  if (!r) return '<h2>No handicap yet</h2><p class="t3">Your handicap and recent rounds will show here.</p>';
  const fact = (name, value) => `<p class="fact">${name}<b>${value}</b></p>`;
  return `<p class="t3">${store.place(id)}</p>
    ${card(fact('Handicap', r.index.toFixed(1)) + fact('Lowest this year', r.lowIndex.toFixed(1)) + fact('Rounds this year', r.roundsThisYear), 'lines')}
    <h2>Recent rounds</h2>${r.recentRounds.map(x => `<div class="card row"><span><b class="t3">${x.courseName}</b><span>${monthDay(x.date)}</span></span><b class="t3">${x.score}&nbsp; (${toPar(x.score, x.par)})</b></div>`).join('')}${sampleNote()}`;
}

const TOPICS = {
  matchPlay: ['How match play works', 'Each team has an A player and a B player. The A players play each other, and so do the B players.', "The lower score on a hole wins that hole. The score on every other hole doesn't matter.", 'Whoever wins more holes wins the match and 1 point.', 'The team that wins more holes in all, adding both golfers together, gets 1 more point.', 'If either one is tied, each side gets half a point.', "If a golfer can't play, the league director can name a substitute, who uses their own handicap. The points still go to the team."],
  corrections: ['If a submitted score is wrong', "Tell your league director. Only a director can change a score after it's submitted.", 'Both teams are told who changed it, what changed and why.', 'Everyone in the league sees that the match was adjusted, with the score before and after.'],
  strokes: ['How handicap strokes work', 'The golfer with the higher handicap gets strokes from their opponent.', 'For 9 holes, it is about half the difference between their handicaps. With 12.1 and 8.3, the 12.1 golfer gets 2 strokes.', 'The strokes go on the hardest holes. Every course ranks its holes from hardest to easiest, called the stroke index.', "On a stroke hole, 1 is taken off that golfer's score. A 5 counts as a 4.", 'A small green dot beside a name is one handicap stroke. More than 5 show as one dot and a number.', 'While you score, the dot shows only on the holes where that golfer gets a stroke.'],
  keeping: ['Keeping score', 'Count every swing at the ball, plus any penalty strokes.', 'Each hole starts at par. Tap + or − to match what you made.', 'After the last hole, check your card and submit it.'],
  dots: ['What the circles mean', "The row under each golfer's name has one circle for every hole.", 'Green check: won the hole. Red X: lost the hole. Gray dash: tied. Solid gray: being played.', 'Handicap strokes are already counted.', 'The highest score you can enter on a hole is double par.'],
  scorecard: ['Reading the scorecard', 'Green: that golfer won the hole.', 'Circle: 1 under par. Two circles: 2 or more under.', 'Square: 1 over par. Two squares: 2 or more over.', 'A small dot under a score: that golfer gets a handicap stroke there.', 'A star (*): the league director changed that score. The reason is below the card.', "HCP ranks the holes from hardest (1) to easiest (18). M and F are men's and women's par."],
  tournament: ['How the tournament works', 'Everyone plays 18 holes and keeps their own score.', 'Your net score is your strokes minus your handicap strokes. With 90 strokes and 12 handicap strokes, your net score is 78.', 'The lowest net score wins. Equal scores share a place.'],
  bestBall: ['How the fundraiser works', 'You play in a team of four. Everyone plays their own ball for 18 holes.', "On each hole, only the team's lowest score counts. That is called best ball.", "Handicaps aren't used, so anyone can play, even without one.", 'The team with the lowest total wins. Equal totals share a place.', 'One person can keep score for the whole team.', 'On the scorecard, green is the score that counted.'],
  handicap: ['What is a handicap?', 'It is a number that lets golfers of different skill play a fair match.', 'A higher handicap gets more strokes taken off its score.', "Tap Search to see anyone's handicap and how often they play."],
};
const rules = e => (e.kind === 'league' ? ['matchPlay', 'strokes', 'keeping', 'corrections', 'dots', 'scorecard', 'handicap'] : isTeamEvent(e) ? ['bestBall', 'keeping'] : ['tournament', 'keeping', 'handicap'])
  .map(key => { const [title, ...lines] = TOPICS[key]; return card(`<h2>${title}</h2>${lines.map(l => `<p class="t3">${l}</p>`).join('')}`); }).join('');

// MARK: Scoring

const scoringHeader = () => `<header class="scoring-bar"><button ${act('back')} aria-label="Back"><i>${icon('left', 18, 1.5)}</i></button><div><h1>${league.name}</h1><p>Match Play</p></div><button class="green" ${act('rules')} aria-label="Rules"><i>${icon('rules', 18, 1.5)}</i></button></header>`;

const parOf = (s, id, hole) => parsFor(s.event, store.player(id))[hole];
/** "Par 4", or both when men's and women's par differ and the group plays both. */
function parLabel(s, hole) {
  const pars = [['mens', 'M'], ['womens', 'F']].flatMap(([tees, letter]) => {
    const id = s.ids.find(p => store.player(p).tees === tees);
    return id ? [[parOf(s, id, hole), letter]] : [];
  });
  return `Par ${new Set(pars.map(p => p[0])).size > 1 ? pars.map(([par, letter]) => `${par} (${letter})`).join(', ') : pars[0][0]}`;
}
const unsaved = s => holesOf(s.event).map((_, i) => i).filter(i => s.ids.some(id => store.card(s.event, id).strokes[i] == null));
/** The next hole, or null for the review once no other hole is missing. */
function nextHole(s) {
  const missed = unsaved(s).find(i => i !== s.hole);
  return missed == null ? null : s.hole < s.event.holeCount - 1 ? s.hole + 1 : missed;
}
/** What saving a hole now would start from: its saved scores, or par. */
const startingStrokes = (s, hole) => Object.fromEntries(s.ids.map(id => [id, store.card(s.event, id).strokes[hole] ?? parOf(s, id, hole)]));
/** Every hole changed since it was last saved, the one on screen included. */
function unsavedChanges(s) {
  const all = { ...s.drafts, ...(s.isReviewing ? {} : { [s.hole]: s.strokes }) };
  return Object.fromEntries(Object.entries(all).filter(([hole, strokes]) => {
    const start = startingStrokes(s, Number(hole));
    return s.ids.some(id => strokes[id] !== start[id]);
  }));
}
/** Asks before leaving a round, unless there is nothing to keep. */
function stopScoring(s) {
  const hasScores = s.view === 'score' && (Object.keys(unsavedChanges(s)).length || s.ids.some(id => store.card(s.event, id).strokes.some(x => x != null)));
  if (hasScores) openSheet({ name: 'stop', session: s }); else leaveScoring();
}
function showHole(s, hole) {
  s.hole = hole;
  s.strokes = { ...startingStrokes(s, hole), ...s.drafts[hole] };
  s.isReviewing = false;
}
function openScoring(event, ids) {
  const s = { view: 'score', event, ids, isLeague: event.kind === 'league', drafts: { ...store.drafts[event.id] }, isReviewing: false };
  const hole = unsaved(s)[0];
  if (hole == null) s.isReviewing = true; else showHole(s, hole);
  return s;
}

const stepButton = (id, by, off) => `<button class="step" ${act('stroke', `${id}/${by}`)}${off ? ' disabled' : ''} aria-label="One ${by > 0 ? 'more' : 'less'} stroke for ${esc(store.player(id).name)}"><i>${icon(by > 0 ? 'plus' : 'minus', 22, 2)}</i></button>`;
const strokeCount = (s, id) => `<output aria-label="${esc(store.player(id).name)}, ${s.strokes[id]} strokes">${s.strokes[id]}</output>`;

/** One green dot beside a name for each handicap stroke. More than five show as one dot and a number. */
const strokeDots = (id, n) => (n ? `<span class="given" role="img" aria-label="${esc(first(id))} gets ${n === 1 ? 'a stroke' : `${n} strokes`}">${'<i></i>'.repeat(n > 5 ? 1 : n)}${n > 5 ? n : ''}</span>` : '');

/** Figma's hole circles, drawn on a 12 by 12 grid. */
const holeMark = o => `<svg viewBox="0 0 12 12" aria-hidden="true"><circle cx="6" cy="6" r="5"/>${{ won: '<path d="M8 4.5 5.25 7.25 4 6"/>', lost: '<path d="m7.5 4.5-3 3m0-3 3 3"/>', tied: '<path d="M4 6h4"/>' }[o] ?? ''}</svg>`;

/** A golfer, how their match is going, and one button on each side of the score. */
function golferRow(s, id) {
  const outcomes = store.outcomes(s.event, id), count = what => outcomes.filter(o => o === what).length, given = store.strokesReceived(s.event, id)[s.hole];
  const spoken = count('won') + count('lost') + count('tied') ? `Holes won ${count('won')}, lost ${count('lost')}, tied ${count('tied')}` : `${count('played')} holes played`;
  return `<div class="golfer">${avatar(id, 36)}<div class="who"><div class="named"><b>${esc(first(id))}</b>${strokeDots(id, given)}</div><span class="dots" role="img" aria-label="${spoken}">${outcomes.map((o, i) => `<i class="${o === 'notPlayed' && i === s.hole ? 'played' : o}">${holeMark(o === 'notPlayed' && i === s.hole ? 'played' : o)}</i>`).join('')}</span></div>
    ${stepButton(id, -1, s.strokes[id] <= 1)}${strokeCount(s, id)}${stepButton(id, 1, s.strokes[id] >= parOf(s, id, s.hole) * 2)}</div>`;
}

function leagueEntry(s) {
  const e = s.event, holes = holesOf(e), next = nextHole(s);
  const groups = pairings(store.matchup(e, s.ids[0])).map(p => [p.home, p.away].filter(id => s.ids.includes(id))).filter(g => g.length);
  return {
    top: scoringHeader(), cls: 'scoring entry', key: `hole${s.hole}`,
    body: `<div class="holes"><button ${act('previousHole')} ${s.hole ? `aria-label="Back to Hole ${holes[s.hole - 1].number}"` : 'class="off" disabled'}>${icon('left', 16, 1.5)}Hole ${holes[Math.max(0, s.hole - 1)].number}</button>
      <div aria-live="polite"><h2>Hole ${holes[s.hole].number}</h2><p>${parLabel(s, s.hole)}</p></div>
      <button ${act('nextHole')} aria-label="${next == null ? 'Review Scores' : `Go to Hole ${holes[next].number}`}">${next == null ? 'Review' : `Hole ${holes[next].number}`}${icon('right', 16, 1.5)}</button></div>
      ${saveError()}${groups.map(g => `<div class="pair">${g.map(id => golferRow(s, id)).join('')}</div>`).join('<hr>')}
      <button class="view-card" ${act('scorecard')}>${icon('scorecard', 20, 1.5)}View Scorecard</button>`,
  };
}

const coverBar = e => `<header class="bar"><button class="glass" ${act('back')}>Close</button><h1>${e.name}</h1><button class="glass" ${act('rules')}>Rules</button></header>`;

function tournamentEntry(s) {
  const holes = holesOf(s.event), next = nextHole(s);
  return {
    top: coverBar(s.event), cls: 'pushed', key: `hole${s.hole}`,
    body: `<div class="hole-title" aria-live="polite"><h2 class="huge">Hole ${holes[s.hole].number}</h2><p class="t2 semi soft">${parLabel(s, s.hole)}</p></div>
      ${s.ids.map(id => `<div class="card solo"><div><b class="t3">${esc(store.player(id).name)}</b><p class="soft">${holeName(s.strokes[id], parOf(s, id, s.hole))}</p></div>${stepButton(id, -1, s.strokes[id] <= 1)}${strokeCount(s, id)}${stepButton(id, 1, s.strokes[id] >= 15)}</div>`).join('')}
      ${isTeamEvent(s.event) ? card(`<p class="fact">Team score on this hole<b class="t1">${Math.min(...s.ids.map(id => s.strokes[id]))}</b></p>`, 'mine team-score') : ''}
      <p class="callout soft center">Scores start at par. Tap + or − to change them.</p>${saveError()}`,
    bottom: `${s.hole ? button(`Previous Hole (${holes[s.hole - 1].number})`, 'previousHole', '', { plain: true }) : ''}${button(next == null ? 'Review Scores' : `Go to Hole ${holes[next].number}`, 'nextHole')}`,
  };
}

function review(s) {
  const cards = s.ids.map(id => ({ id, strokes: store.card(s.event, id).strokes }));
  return {
    top: s.isLeague ? scoringHeader() : coverBar(s.event), cls: s.isLeague ? 'scoring' : 'pushed', key: 'review',
    body: `<h2 class="huge">Check your scores</h2>${card(cards.map(({ id, strokes }) => {
      const gross = strokes.includes(null) ? null : strokes.reduce((a, b) => a + b, 0);
      return `<p class="fact">${esc(store.player(id).name)}<b>${gross == null ? '' : `${gross}&nbsp; (${toPar(gross, parFor(s.event, store.player(id)))})`}</b></p>`;
    }).join('') + (isTeamEvent(s.event) && !unsaved(s).length ? `<p class="fact team-total">Team best ball<b>${bestBall(cards.map(c => c.strokes)).reduce((a, b) => a + b, 0)}</b></p>` : ''))}<p class="headline">Tap a hole to fix it</p>
      ${holesOf(s.event).map((h, i) => `<button class="card review" ${act('fixHole', i)}><span class="t3"><b>Hole ${h.number}</b> <span class="soft">${parLabel(s, i)}</span>${icon('pencil', 20)}</span><span class="semi">${cards.map(c => `<span>${esc(first(c.id))} ${c.strokes[i] ?? '–'}</span>`).join('')}</span></button>`).join('')}`,
    bottom: button('Submit final scores', 'submit', '', { off: unsaved(s).length > 0 }),
  };
}

// MARK: Sheets

/** Hole by hole scores for a whole match, or for one golfer and their opponent. */
function scoreTable(e, m, golfer) {
  const holes = holesOf(e), pairs = pairings(m).filter(p => !golfer || p.home === golfer || p.away === golfer), strokes = n => (n === 1 ? '1 Stroke' : `${n} Strokes`);
  const total = list => list.reduce((a, b) => a + b, 0);
  const line = (title, values, end, extra = '') => `<div class="line ${extra}"><span>${title}</span>${values.map(v => `<span>${v}</span>`).join('')}<b>${end}</b></div>`;
  const parLines = tees => {
    const pars = holes.map(h => (tees === 'womens' ? h.womensPar : h.par));
    return line(tees === 'womens' ? 'HCP (F)' : 'HCP', holes.map(h => h.strokeIndex), '') + line(tees === 'womens' ? 'Par (F)' : 'Par (M)', pars, total(pars));
  };
  const scores = id => {
    const mine = store.card(e, id).strokes, pars = parsFor(e, store.player(id)), outcomes = store.outcomes(e, id), given = store.strokesReceived(e, id), saved = mine.filter(x => x != null), changed = store.correctionsIn(e, [id]).map(c => c.hole);
    const cells = mine.map((x, i) => {
      const over = (x ?? pars[i]) - pars[i];
      return `<i class="mark${outcomes[i] === 'won' ? ' won' : ''}${over < 0 ? ' under' : over > 0 ? ' over' : ''}${Math.abs(over) > 1 ? ' double' : ''}">${x ?? ''}${changed.includes(i) ? '<sup>*</sup>' : ''}${given[i] ? `<em>${'<u></u>'.repeat(given[i])}</em>` : ''}</i>`;
    });
    const spoken = saved.length ? `${mine.flatMap((x, i) => (x == null ? [] : [`hole ${holes[i].number}, ${x}${given[i] ? ` with ${strokes(given[i])}` : ''}${outcomes[i] === 'won' ? ', won' : ''}${changed.includes(i) ? ', changed by the director' : ''}`])).join('; ')}. Total ${total(saved)}` : 'no scores yet';
    return `<div role="img" aria-label="${esc(first(id))}: ${spoken}">${line(esc(first(id)), cells, saved.length ? `${total(saved)}${changed.length ? '*' : ''}` : '', 'scores')}</div>`;
  };
  const teesOf = p => [...new Set([store.player(p.home).tees, store.player(p.away).tees])];
  return `<div class="table">${line('HOLE', holes.map(h => h.number), 'Total', 'head')}${pairs.map((p, i) => `<div class="match">${teesOf(p).filter(t => !(i && teesOf(pairs[i - 1]).includes(t))).map(parLines).join('')}${scores(p.home)}${scores(p.away)}</div>`).join('')}</div>`;
}

function scorecard(s) {
  const e = s.event, m = store.matchup(e, s.ids[0]), all = store.correctionsIn(e, inMatch(m)), r = s.showsResult && store.result(e, m);
  const named = id => `${esc(first(id))} (${store.index(id).toFixed(1)})`, total = list => list.reduce((a, b) => a + b, 0);
  return `<div class="center"><h2 class="card-title">${m.home.name} vs. ${m.away.name}</h2>${s.showsResult ? `<p class="sub">${longDay(e.date)} • ${holesLabel(e)}</p>` : ''}</div>
    ${!s.showsResult ? '' : r ? `<div>${matchPoints(e, m)}</div>` : `<p class="semi center">${esc(store.missing(e, m))}</p>`}
    <div class="versus"><b>${m.home.name}</b><b>${m.away.name}</b>${pairings(m).map(({ home, away }) => {
    const h = total(store.strokesReceived(e, home)), a = total(store.strokesReceived(e, away));
    return `<span class="named">${named(home)}${strokeDots(home, h)}</span><span class="named">${strokeDots(away, a)}${named(away)}</span>`;
  }).join('')}</div>
    ${scoreTable(e, m)}${r ? `<div class="how"><h3>How the points were won</h3>${r.lines.map(l => `<p>${esc(store.explain(m, l))}</p>`).join('')}${store.strokeNotes(e, m).map(n => `<p class="soft">${esc(n)}</p>`).join('')}</div>` : ''}${all.length ? `<div class="changes"><h3>* Changed by the league director</h3>${all.map(correctionDetails).join('')}</div>` : ''}`;
}

/** Each sheet: its title, the button that closes it, and what it shows. */
const sheets = {
  golferWeek: ({ event, id }) => ({ title: event.name, left: 'x', body: golferWeek(event, id) }),
  teamRound: ({ event, team }) => ({ title: event.name, left: 'x', body: teamRound(event, team) }),
  teamSeason: ({ id }) => { const team = teams.find(t => t.id === id); return { title: team.name, left: 'x', body: teamSeason(team) }; },
  makeup: ({ id }) => ({ title: 'Schedule Makeup', left: 'x', body: makeup(id) }),
  leagueRules: () => ({
    title: 'League Rules', left: 'x',
    body: `${label(info(18), 'Sample rules. Your league director will add the real ones.', 'small')}${listCard('Local Rules', localRules.map(([title, text]) => `<div class="list-row rule"><h3>${title}</h3><p>${text}</p></div>`))}
      <p>For everything else, play by the USGA Rules of Golf.</p><a class="link-out" href="https://www.usga.org/rules-hub.html" target="_blank" rel="noopener">USGA Rules of Golf${icon('out', 20, 2)}</a>`,
  }),
  contact: sheet => ({ title: sheet.title, left: 'x', body: contact(sheet) }),
  scorecard: ({ session }) => ({ title: session.showsResult ? session.event.name : 'Scorecard', left: 'x', cls: 'white', body: scorecard(session) }),
  stop: () => ({
    title: 'Stop scoring?', large: true, cls: 'stop',
    body: `<p class="t3">Finish later keeps every score. You can pick up at the same hole.</p>${button('Keep Scoring', 'back')}${button('Finish Later', 'finishLater', '', { plain: true })}<button class="erase" ${act('deleteScores')}>Delete These Scores</button>`,
  }),
  rules: ({ event, title = 'Rules' }) => ({ title, right: 'Done', large: true, body: rules(event) }),
  /** From an event's page: who gets handicap strokes in this match, then the rules. */
  details: ({ event: e }) => {
    const m = store.matchup(e);
    return { title: 'Details', right: 'Done', large: true, body: (m ? card(`<h2>Handicap strokes</h2>${store.strokeNotes(e, m).map(n => `<p class="t3">${esc(n)}</p>`).join('')}`) : '') + rules(e) };
  },
  player: ({ id }) => ({ title: store.player(id).name, right: 'Done', large: true, body: playerDetail(id) }),
  profiles: () => ({
    title: 'Demo Profiles', right: 'Done',
    body: `<p class="t3">See the app as a different golfer. Each one keeps their own scores.</p>${profiles.map(p => `<button class="card row${p.id === store.profile?.id ? ' mine' : ''}" ${act('profile', p.id)} aria-pressed="${p.id === store.profile?.id}"><span><b class="t3">${p.name}</b><span class="soft">${p.summary}</span></span>${p.id === store.profile?.id ? check(24) : ''}</button>`).join('')}
      ${button(`Start ${store.me.firstName} Over`, 'startOver', '', { plain: true })}`,
  }),
  connect: sheet => {
    const m = store.currentWeek.matchups.find(x => inMatch(x).includes(store.userID));
    const steps = {
      code: () => `<h2 class="huge">Enter your league code</h2><p class="t3">Your league director sent it to you by text or email.</p>
        <form id="code-form"><input class="card code" id="code" placeholder="League code" aria-label="League code" autocomplete="off" autocapitalize="characters" spellcheck="false" enterkeyhint="go" value="${esc(sheet.code ?? '')}">
        <div role="alert" id="code-problem"></div><button class="big" id="code-go"${sheet.code?.trim() ? '' : ' disabled'}>Find My League</button></form>${label(info(18), `Demo code: ${league.code}`, 'small')}`,
      confirm: () => `<h2 class="huge">Is this you?</h2>${card(`<h3 class="t1">${esc(store.me.name)}</h3><p class="t3">Team: ${store.team(store.userID)?.name}</p><p class="t3">${league.name}</p>`)}
        ${button("Yes, That's Me", 'connectStep', 'done')}${button("No, That's Not Me", 'connectStep', 'notListed', { plain: true })}`,
      notListed: () => `<h2 class="huge">${league.name}</h2><p class="t3">You're not on this league's list yet. Ask ${league.director}, the league director, to add your name. Then enter the code again.</p>${button('OK', 'back')}`,
      done: () => `<h2 class="huge connected">${check(32)}You're connected</h2><h2>Your next match</h2>${m ? card(`<h2>${m.home.name} vs. ${m.away.name}</h2><p>${longDay(store.currentWeek.date)}<br>${store.currentWeek.course.name}, 9 holes</p>`) : ''}${button('Done', 'back')}`,
    };
    return { title: 'Connect', left: sheet.step === 'done' ? '' : 'Close', body: steps[sheet.step]() };
  },
};

// MARK: Drawing

const layers = {};
function buildApp() {
  app.innerHTML = `<div id="tabs">${Object.keys(state.stacks).map(t => `<section class="pane" data-tab="${t}"></section>`).join('')}</div>
    <div id="search-back" hidden><button ${act('closeSearch')} aria-label="Close search"></button></div><div id="drawer" hidden></div>
    <nav id="tabbar" aria-label="Main"><div class="tab-group">${['home', 'league', 'tournaments', 'settings'].map(t => `<button ${act('tab', t)}>${icon(t, 24, 1)}<span>${t[0].toUpperCase()}${t.slice(1)}</span></button>`).join('')}</div>
      <button class="search-button" ${act('search')} aria-label="Search">${icon('search', 24, 1.5)}</button>
      <button class="search-return" ${act('closeSearch')} aria-label="Close search"></button>
      <form class="search-field" role="search">${icon('search', 20, 2)}<input id="search" type="search" placeholder="Search" aria-label="Search" autocomplete="off" spellcheck="false" enterkeyhint="search"></form>
      <button class="search-x" ${act('closeSearch')} aria-label="Close">${icon('close', 24, 2)}</button></nav>
    <div id="cover"></div><div id="sheet"></div><div id="alert"></div>`;
  for (const id of ['tabs', 'search-back', 'drawer', 'tabbar', 'cover', 'sheet', 'alert']) layers[id] = document.getElementById(id);
}

/** Fills a page in place, keeping how far it was scrolled unless it now shows something else. */
function fill(el, { top = '', body, bottom = '', cls = '', key = '' }) {
  if (!el.firstChild) el.innerHTML = '<div class="top"></div><div class="scroll"><div class="content"></div></div><div class="bottom"></div>';
  const [topEl, scroll, bottomEl] = el.children;
  el.className = `page ${cls}${el.classList.contains('entering') ? ' entering' : ''}`;
  topEl.innerHTML = top; scroll.firstChild.innerHTML = body; bottomEl.innerHTML = bottom;
  if (el.dataset.key !== key) scroll.scrollTop = 0;
  el.dataset.key = key;
}

/** Draws a stack of pages, sliding in any page that was just opened. */
function drawStack(root, stack) {
  for (const old of [...root.children]) if (!stack.some(entry => entry.el === old)) old.remove();
  stack.forEach((entry, i) => {
    if (!entry.el) {
      entry.el = document.createElement('div');
      if (i > 0 || root === layers.cover) {
        entry.el.className = 'entering';
        entry.el.addEventListener('animationend', () => entry.el.classList.remove('entering'), { once: true });
      }
      root.append(entry.el);
    }
    entry.el.hidden = i < stack.length - 1;
    if (!entry.el.hidden) fill(entry.el, views[entry.view](entry));
  });
}

const stack = () => state.stacks[state.tab];

function render() {
  const active = document.activeElement, focus = active?.dataset?.a ? `[data-a="${active.dataset.a}"][data-v="${CSS.escape(active.dataset.v)}"]` : null;
  for (const pane of layers.tabs.children) pane.hidden = pane.dataset.tab !== state.tab;
  drawStack($(`[data-tab="${state.tab}"]`, layers.tabs), stack());
  drawStack(layers.cover, state.cover ? [state.cover] : []);
  layers.cover.hidden = !state.cover;
  for (const b of layers.tabbar.querySelectorAll('[data-a="tab"]')) b.toggleAttribute('aria-current', b.dataset.v === state.tab);
  drawSheet(); drawAlert(); drawSearch();
  // Only the front layer can be reached.
  const front = state.alert ? 'alert' : state.sheet ? 'sheet' : state.cover ? 'cover' : null;
  for (const [name, el] of Object.entries(layers)) el.inert = front ? name !== front : name === 'tabs' && !!state.search;
  document.querySelectorAll('.next canvas').forEach(drawCardGradient);
  if (focus && !document.contains(active)) document.querySelector(focus)?.focus({ preventScroll: true });
  holdHistory();
}

let returnFocus = null;
function drawSheet() {
  const root = layers.sheet, sheet = state.sheet;
  if (!sheet) {
    if (root.firstChild && !root.classList.contains('closing')) {
      root.classList.add('closing');
      const finish = () => { if (!state.sheet) { root.replaceChildren(); root.classList.remove('closing'); } };
      setTimeout(finish, lessMotion.matches ? 0 : 300);
      if (returnFocus?.isConnected) requestAnimationFrame(() => returnFocus.focus({ preventScroll: true }));
    }
    return;
  }
  const { title, left, right, large, cls = '', body } = sheets[sheet.name](sheet);
  const close = text => (text === 'x' ? `<button class="glass round" ${act('back')} aria-label="Close">${icon('close', 22)}</button>` : text ? `<button class="glass" ${act('back')}>${text}</button>` : '<span></span>');
  if (!sheet.el) {
    root.classList.remove('closing');
    root.innerHTML = `<div class="dim" ${act('back')}></div><div class="sheet" role="dialog" aria-modal="true" aria-label="${esc(title)}" tabindex="-1"></div>`;
    sheet.el = root.lastChild;
    requestAnimationFrame(() => { if (state.sheet === sheet && !sheet.el.contains(document.activeElement)) sheet.el.focus({ preventScroll: true }); });
  }
  const scrolled = $('.scroll', sheet.el)?.scrollTop ?? 0;
  sheet.el.className = `sheet ${cls}`;
  sheet.el.innerHTML = `<div class="grabber"></div><header>${close(left)}<h1${large ? ' class="hide"' : ''}>${esc(title)}</h1>${close(right)}</header><div class="scroll"><div class="content">${large ? `<h1 class="large">${esc(title)}</h1>` : ''}${body}</div></div>`;
  $('.scroll', sheet.el).scrollTop = sheet.step === sheet.shown ? scrolled : 0;
  sheet.shown = sheet.step;
}

function drawAlert() {
  const a = state.alert;
  if (!a) { layers.alert.replaceChildren(); return; }
  if (layers.alert.firstChild) return;
  layers.alert.innerHTML = `<div class="dim"></div><div class="alert" role="alertdialog" aria-modal="true" aria-labelledby="alert-title" aria-describedby="alert-text"><h2 id="alert-title">${esc(a.title)}</h2><p id="alert-text">${esc(a.text)}</p>
    <div><button ${act('back')}>${a.no}</button><button class="${a.isRisky ? 'risky' : 'yes'}" ${act('confirm')}>${a.yes}</button></div></div>`;
  $('.alert button', layers.alert).focus({ preventScroll: true });
}

// MARK: Search

function drawSearch() {
  const search = state.search, bar = layers.tabbar;
  bar.classList.toggle('searching', !!search);
  bar.classList.toggle('typing', !!search?.isTyping);
  layers['search-back'].hidden = !search;
  bar.hidden = !!state.cover;
  if (search) $('.search-return', bar).innerHTML = icon(state.tab, 24, 1);
  for (const el of bar.querySelectorAll('.tab-group, .search-button')) el.inert = !!search;
  for (const el of bar.querySelectorAll('.search-return, .search-field')) el.inert = !search;
  $('.search-x', bar).inert = !search?.isTyping;
  const query = plain(search?.query.trim() ?? ''), drawer = layers.drawer;
  drawer.hidden = !query;
  if (!query) return;
  const hasWord = text => plain(text).startsWith(query) || plain(text).includes(` ${query}`);
  const team = p => store.team(p.id)?.name ?? 'Not in a league';
  const all = [...store.players].sort((a, b) => a.name.localeCompare(b.name)), byName = all.filter(p => hasWord(p.name));
  const found = [...byName, ...all.filter(p => !byName.includes(p) && hasWord(team(p)))];
  const events = store.shownTournaments.filter(t => hasWord(`${t.name} ${kindLabel(t)}`));
  const row = (mark, title, detail, action, value) => `<button ${act(action, value)}>${mark}<span><b class="t3">${title}</b><span class="soft">${detail}</span></span></button>`;
  drawer.innerHTML = `<h2 class="headline soft">Suggestions</h2>${events.map(t => row(flagIcon, t.name, isTeamEvent(t) ? 'Fundraiser Tournament' : 'Tournament', 'openTournament', t.id)).join('')}${found.map(p => row(personIcon, esc(p.name), team(p), 'openPlayer', p.id)).join('')}
    ${events.length || found.length ? '' : `<p class="t3" role="status">${store.isNew ? 'Join a league to search for its players.' : `Nothing matches “${esc(search.query.trim())}”.`}</p>`}`;
}

function closeSearch() {
  state.search = null;
  const field = $('#search');
  field.value = ''; field.blur();
}

// MARK: Going back

/** Closes whatever is in front. Used by back buttons, Escape and the browser's own Back button. */
function goBack() {
  if (state.alert) state.alert = null;
  else if (state.sheet) {
    // As in the app, the league appears once the sheet closes.
    if (state.sheet.name === 'connect' && state.sheet.step === 'done') store.connect();
    state.sheet = null;
  } else if (state.cover) stopScoring(state.cover);
  else if (state.search) closeSearch();
  else if (['score', 'whoIsPlaying'].includes(stack().at(-1).view)) stopScoring(stack().at(-1));
  else if (stack().length > 1) stack().pop();
  else return false;
  return true;
}
const canGoBack = () => !!(state.alert || state.sheet || state.cover || state.search || stack().length > 1);
/** Back to where the round was started. */
function leaveScoring() {
  if (state.cover) { state.cover = null; return; }
  state.stacks.league.length = 1; state.tab = state.scoredFrom;
}

/** Keeps one spare step in the browser's history while there is something to close, so Back closes it instead of leaving. */
let isHolding = false;
function holdHistory() {
  if (canGoBack() && !isHolding) { history.pushState({ hold: true }, ''); isHolding = true; }
}
window.addEventListener('popstate', () => {
  if (!isHolding) return;
  isHolding = false;
  if (goBack()) render(); else history.back();
});

// MARK: Taps

const push = path => { const [view, id] = path.split('/'); stack().push({ view, id }); };
const openSheet = sheet => { returnFocus = document.activeElement; state.sheet = sheet; };
const session = () => state.cover ?? stack().at(-1);

function play(id) {
  const e = eventByID(id), status = store.status(e);
  if (e.kind !== 'league') { state.cover = openScoring(e, status.playerIDs); return; }
  const open = state.stacks.league;
  state.scoredFrom = state.tab;
  if (!['score', 'whoIsPlaying'].includes(open.at(-1).view)) {
    open.length = 1;
    open.push(status.is === 'underway' || status.playerIDs.length === 1 ? openScoring(e, status.playerIDs) : { view: 'whoIsPlaying', id });
  }
  state.tab = 'league';
}

const actions = {
  back: goBack,
  tab: tab => { if (state.tab === tab && !['score', 'whoIsPlaying'].includes(stack().at(-1).view)) stack().length = 1; state.tab = tab; },
  push,
  play,
  manage: () => { state.stacks.league.length = 1; state.tab = 'league'; push('manage'); },
  answer: v => { const [id, answer] = v.split('/'); store.answer(id, answer || null); },
  substitute: v => { const [id, golfer] = v.split('/'); store.setSubstitute(id || null, golfer); if (id) stack().pop(); },
  pickWeek: by => { stack().at(-1).week += Number(by); },
  correctHole: hole => { const s = stack().at(-1), id = s.id.split('~')[1]; s.hole = Number(hole); s.strokes = { [id]: store.card(s.event, id).strokes[s.hole] }; },
  reason: reason => { stack().at(-1).reason = reason; },
  changeScore: () => {
    const s = stack().at(-1), id = s.id.split('~')[1], from = store.card(s.event, id).strokes[s.hole], to = s.strokes[id], total = gross(s.event, id);
    state.alert = {
      title: `Change ${first(id)}'s score?`, text: `Hole ${holesOf(s.event)[s.hole].number} goes from ${from} to ${to}, and the total from ${total} to ${total + to - from}. Both teams will be told.`, yes: 'Change Score', no: 'Cancel',
      then: () => { store.correctScore(s.event, id, s.hole, to, s.reason); s.hole = s.reason = null; },
    };
  },
  togglePlayer: id => { const e = eventByID(stack().at(-1).id); if (e.playerIDs.includes(id)) store.removePlayer(e, id); else store.addPlayer(e, id); },
  tees: tees => { stack().at(-1).tees = tees; },
  addNewPlayer: () => {
    const s = stack().at(-1), typed = parseFloat((s.handicap ?? '').replace(',', '.'));
    s.problem = store.addNewPlayer(eventByID(s.id), { name: s.name ?? '', tees: s.tees, handicap: typed });
    if (!s.problem) stack().pop();
  },
  pickTeammate: id => { const s = stack().at(-1); s.picked = s.picked.includes(id) ? s.picked.filter(p => p !== id) : [...s.picked, id]; },
  saveTeam: () => {
    const s = stack().at(-1), [eventID, teamID] = s.id.split('~');
    s.problem = store.saveTeam(eventByID(eventID), teamID || null, s.name, s.picked);
    if (!s.problem) stack().pop();
  },
  deleteTeam: () => {
    const [eventID, teamID] = stack().at(-1).id.split('~'), e = eventByID(eventID);
    state.alert = {
      title: `Delete ${e.teams.find(t => t.id === teamID).name}?`, text: 'Its players stay in the tournament, without a team.', yes: 'Delete Team', no: 'Cancel', isRisky: true,
      then: () => { store.deleteTeam(e, teamID); stack().pop(); },
    };
  },
  payFor: who => { stack().at(-1).forTeam = who === 'team'; },
  payBy: method => { stack().at(-1).method = method; },
  recordPayment: () => {
    const s = stack().at(-1), [eventID, id] = s.id.split('~'), e = eventByID(eventID), team = teammatesOwing(e, id);
    store.recordPayment(e, s.forTeam && team.length > 1 ? team : [id], s.method);
    s.method = null;
  },
  takeBack: kind => {
    const [eventID, id] = stack().at(-1).id.split('~'), e = eventByID(eventID), paid = store.paid(e, id);
    state.alert = {
      ...(kind === 'refund' ? { title: `Record a $${paid} refund?`, text: `Give ${first(id)} the money yourself. Sandbagger only keeps the record.`, yes: 'Record Refund' }
        : { title: `Take back the $${paid} payment?`, text: `Use this if ${first(id)} never paid. The history will show both entries.`, yes: 'Take It Back' }),
      no: 'Cancel', then: () => store.takeBack(e, id, kind),
    };
  },
  removePlayer: () => {
    const [eventID, id] = stack().at(-1).id.split('~'), e = eventByID(eventID), paid = store.paid(e, id);
    state.alert = {
      title: `Take ${first(id)} out of ${e.name}?`, text: paid ? `They paid $${paid}, so they'll stay under Payments until you record a refund.` : 'You can add them again later.', yes: 'Take Out', no: 'Cancel', isRisky: true,
      then: () => { store.removePlayer(e, id); if (!paid) stack().pop(); },
    };
  },
  markRead: id => store.markRead(id),
  correctionCard: id => { const c = store.corrections.find(x => x.id === id); openSheet({ name: 'scorecard', session: { event: store.matchOf(c).event, ids: [c.player] } }); },
  finishLater: () => {
    const s = state.sheet.session;
    store.pause(s.event, s.ids, unsavedChanges(s));
    state.sheet = null;
    if (!store.saveError) leaveScoring(); // otherwise stay, so the error shows and nothing is lost
  },
  deleteScores: () => {
    const s = state.sheet.session;
    state.alert = {
      title: 'Delete these scores?', text: 'Every score entered for this round will be erased. It cannot be undone.', yes: 'Delete', no: 'Keep Them', isRisky: true,
      then: () => { store.deleteScores(s.event, s.ids); state.sheet = null; leaveScoring(); },
    };
  },
  week: by => { state.week += Number(by); },
  leagueSection: v => { state.leagueSection = v; }, tourSection: v => { state.tourSection = v; },
  tour: by => { const all = store.shownTournaments; state.tour = all[Math.max(0, all.findIndex(t => t.id === state.tour)) + Number(by)].id; },
  teamRound: v => { const [id, team] = v.split('/'), event = eventByID(id); openSheet({ name: 'teamRound', event, team: event.teams.find(t => t.id === team) }); },
  tournamentRules: id => openSheet({ name: 'rules', event: eventByID(id), title: 'Tournament Rules' }),
  contactTournament: id => { const e = eventByID(id); openSheet({ name: 'contact', step: 'write', message: '', filledIn: '', title: 'Contact Director', director: e.director.name, role: 'tournament director', about: e.name }); },
  request: name => store.toggleRequest(name),
  profiles: () => openSheet({ name: 'profiles' }),
  connect: () => openSheet({ name: 'connect', step: 'code' }),
  connectStep: step => { state.sheet.step = step; },
  details: id => openSheet({ name: 'details', event: eventByID(id) }),
  rules: () => openSheet({ name: 'rules', event: session().event ?? eventByID(session().id) }),
  scorecard: () => openSheet({ name: 'scorecard', session: session() }),
  matchCard: v => {
    const [id, matchup, shows] = v.split('/'), event = store.weeks.find(w => w.id === id), m = event.matchups.find(x => x.id === matchup);
    openSheet({ name: 'scorecard', session: { event, ids: inMatch(m), showsResult: !!shows || !!store.result(event, m) } });
  },
  golferWeek: v => { const [week, id] = v.split('/'); openSheet({ name: 'golferWeek', event: eventByID(week), id }); },
  teamSeason: id => openSheet({ name: 'teamSeason', id }),
  makeup: id => openSheet({ name: 'makeup', id }),
  leagueRules: () => openSheet({ name: 'leagueRules' }),
  contact: topic => { const s = { name: 'contact', title: 'Contact League', director: league.director, role: 'league director', about: store.season[state.week].name, step: 'write', message: '', filledIn: '' }; if (topic) startMessage(s, topic); openSheet(s); },
  contactTopic: topic => startMessage(state.sheet, topic),
  sendMessage: () => { state.sheet.step = 'sent'; },
  profile: id => { if (id !== store.profile?.id) start(new Store(id, { storage })); else state.sheet = null; },
  startOver: () => {
    const name = store.me.firstName;
    state.alert = {
      title: `Start ${name} over?`, text: `This erases the scores and league requests saved as ${name} in this browser. It cannot be undone.`, yes: 'Start Over', no: 'Cancel', isRisky: true,
      then: () => { store.erase(); start(new Store(store.profile?.id, { name: store.me.name, storage })); },
    };
  },
  confirm: () => { const { then } = state.alert; state.alert = null; then(); },
  scoreFor: who => {
    const e = eventByID(stack().at(-1).id);
    stack().splice(-1, 1, openScoring(e, who === 'me' ? [store.userID] : store.status(e).playerIDs));
    stack().at(-1).el = null;
  },
  stroke: v => { const [id, by] = v.split('/'); session().strokes[id] += Number(by); },
  previousHole: () => { const s = session(); s.drafts[s.hole] = s.strokes; showHole(s, s.hole - 1); },
  nextHole: () => {
    const s = session(), next = nextHole(s);
    store.saveHole(s.event, s.hole, s.strokes);
    delete s.drafts[s.hole];
    if (next == null) s.isReviewing = true; else showHole(s, next);
  },
  fixHole: hole => showHole(session(), Number(hole)),
  submit: () => {
    const s = session();
    state.alert = {
      title: 'Submit final scores?', text: `Everyone will see them on the leaderboard. ${s.isLeague ? 'After this, only your league director can change them.' : "You can't change them after this."}`, yes: 'Submit', no: 'Keep checking',
      then: () => { if (store.submit(s.event, s.ids) && !store.saveError) leaveScoring(); },
    };
  },
  search: () => { state.search = { query: '', isTyping: false }; if (!isPhone.matches) requestAnimationFrame(() => $('#search').focus()); },
  closeSearch,
  openTournament: id => { closeSearch(); state.stacks.tournaments.length = 1; state.tab = 'tournaments'; state.tour = id; },
  openPlayer: id => openSheet({ name: 'player', id }),
};

app.addEventListener('click', event => {
  const el = event.target.closest('[data-a]');
  if (!el || el.disabled || splash) return;
  actions[el.dataset.a](el.dataset.v);
  render();
});
app.addEventListener('input', ({ target }) => {
  if (target.id === 'search') { Object.assign(state.search, { query: target.value, isTyping: true }); drawSearch(); }
  if (target.id === 'message') { state.sheet.message = target.value; $('[data-a="sendMessage"]').disabled = !target.value.trim(); }
  if (target.dataset.field) stack().at(-1)[target.dataset.field] = target.value;
  if (target.id === 'code') { state.sheet.code = target.value; $('#code-go').disabled = !target.value.trim(); $('#code-problem').textContent = ''; }
});
app.addEventListener('focusin', ({ target }) => { if (target.id === 'search' && state.search) { state.search.isTyping = true; drawSearch(); } });
app.addEventListener('submit', event => {
  event.preventDefault();
  if (event.target.id === 'code-form') {
    const clean = text => text.toUpperCase().replace(/[^\p{L}\p{N}]/gu, '');
    if (clean(state.sheet.code ?? '') === league.code) { state.sheet.step = store.isOnRoster ? 'confirm' : 'notListed'; render(); }
    else $('#code-problem').innerHTML = label(warning, "That code didn't match a league. Check it and try again.");
  }
  if (event.target.id === 'login') submitLogIn();
  if (event.target.matches('.search-field')) $('#search').blur();
});
app.addEventListener('keydown', ({ key, target }) => { if (key === 'Enter' && target.dataset.field) target.blur(); });
document.addEventListener('keydown', event => { if (event.key === 'Escape' && !splash && goBack()) render(); });

// MARK: Splash and log in

const ACCOUNTS = 'sandbagger-v2/accounts';
const accounts = () => { try { return JSON.parse(storage?.getItem(ACCOUNTS)) ?? {}; } catch { return {}; } };
/** Never stores a typed password, only a scrambled form that can be compared. */
async function scramble(password, salt) {
  const text = new TextEncoder(), key = await crypto.subtle.importKey('raw', text.encode(password), 'PBKDF2', false, ['deriveBits']);
  const bits = await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt: text.encode(salt), iterations: 200000 }, key, 256);
  return btoa(String.fromCharCode(...new Uint8Array(bits)));
}
const demoNames = () => profiles.map(p => p.name.split(' ')[0].toLowerCase());

/** Returns what went wrong, or nothing once the golfer is in. */
async function enter(mode, name, password) {
  const key = name.toLowerCase(), saved = accounts(), account = Object.hasOwn(saved, key) ? saved[key] : null;
  const demo = profiles[demoNames().indexOf(key)];
  if (mode === 'signUp') {
    if (demo || account) return 'That username is taken. Try another one.';
    const salt = crypto.randomUUID();
    try { storage.setItem(ACCOUNTS, JSON.stringify({ ...saved, [key]: { name, salt, password: await scramble(password, salt) } })); }
    catch { return 'Your account could not be saved in this browser.'; }
    start(new Store(null, { name, storage }));
  } else if (demo && password === PASSWORD) start(new Store(demo.id, { storage }));
  else if (account && await scramble(password, account.salt) === account.password) start(new Store(null, { name: account.name, storage }));
  else return "That username and password don't match. Check them and try again.";
}

/** The app as this golfer, from the beginning. */
function start(next) {
  store = next; state = freshState();
  buildApp(); render();
}

let splash = null;
let mode = 'logIn';
const formHTML = () => `<div class="fields"><input id="username" placeholder="Username" aria-label="Username" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false" enterkeyhint="next">
    <input id="password" type="password" placeholder="Password" aria-label="Password" autocomplete="off" enterkeyhint="${mode === 'logIn' ? 'go' : 'next'}">
    ${mode === 'signUp' ? '<input id="confirmation" type="password" placeholder="Confirm Password" aria-label="Confirm Password" autocomplete="off" enterkeyhint="go">' : ''}</div>
  <div role="alert" id="problem"></div><button class="go" disabled>${mode === 'logIn' ? 'Log In' : 'Sign Up'}</button>
  <button type="button" class="switch">${mode === 'logIn' ? 'New here? <b>Sign up</b>' : 'Have an account? <b>Log in</b>'}</button>
  <p>${mode === 'logIn' ? `Demo: ${list(demoNames(), 'disjunction')}. Password: ${PASSWORD}` : "Demo: your account stays in this browser. Please don't use a real password."}</p>
  <p class="preview-note">Web preview of the iPhone app. <a href="${CODE_URL}">View the Swift code</a></p>`;

const loadImage = src => new Promise(done => { const i = new Image(); i.onload = () => i.decode().then(() => done(i), () => done(i)); i.onerror = () => done(null); i.src = src; });
let ballDrop = [];

async function openSplash() {
  splash = document.createElement('div');
  splash.className = 'splash';
  splash.innerHTML = `<div class="picture"><div><img src="assets/splash.jpg" alt=""><canvas width="526" height="360"></canvas></div></div><div class="shade"></div>
    <div class="log-in"><div><div class="logo"><img src="assets/logo-icon.png" alt=""><img src="assets/logo-name.png" alt="Sandbagger"></div><form id="login" inert>${formHTML()}</form></div></div>`;
  $('#screen').append(splash);
  const form = $('#login', splash), logo = $('.logo', splash);
  form.addEventListener('submit', event => { event.preventDefault(); submitLogIn(); });
  form.addEventListener('input', () => { $('#problem').textContent = ''; $('.go', form).disabled = !isFilled(); });
  form.addEventListener('click', event => {
    if (!event.target.closest('.switch')) return;
    const name = $('#username').value;
    mode = mode === 'logIn' ? 'signUp' : 'logIn';
    form.innerHTML = formHTML(); $('#username').value = name; $('#username').focus({ preventScroll: true });
  });
  await Promise.all([loadImage('assets/splash.jpg'), loadImage('assets/logo-icon.png'), loadImage('assets/logo-name.png')]);
  // The full logo in the middle first. Then the name moves up above the form, and the icon shrinks into it and fades out.
  const area = $('.log-in > div', splash);
  logo.style.transform = `translateY(${area.clientHeight / 2 + 256 / 2 - (logo.offsetTop + logo.offsetHeight)}px)`;
  void logo.offsetWidth;
  const quick = lessMotion.matches;
  splash.classList.add('picture-in');
  if (!quick) Promise.all(Array.from({ length: 46 }, (_, i) => loadImage(`assets/drop/ball-drop-${String(i).padStart(2, '0')}.jpg`))).then(frames => { if (frames.every(Boolean)) ballDrop = frames; });
  await wait(quick ? 0.3 : 1.7);
  splash.classList.add('logo-up'); logo.style.transform = '';
  await wait(quick ? 0 : 0.7);
  splash.classList.add('form-in'); form.inert = false;
  if (!isPhone.matches) $('#username').focus({ preventScroll: true });
}

const field = id => $(`#${id}`, splash)?.value ?? '';
const isFilled = () => !!(field('username').trim() && field('password') && (mode === 'logIn' || field('confirmation')));
let isEntering = false;

async function submitLogIn() {
  if (!isFilled() || isEntering) return;
  isEntering = true;
  const problem = mode === 'signUp' && field('password') !== field('confirmation')
    ? "The two passwords don't match. Type them again." : await enter(mode, field('username').trim(), field('password'));
  if (problem) { isEntering = false; $('#problem').innerHTML = label(warning, problem); return; }
  document.activeElement?.blur();
  $('#login').inert = true; app.inert = true;
  splash.classList.remove('form-in');
  await wait(0.4);
  if (ballDrop.length) {
    const canvas = $('canvas', splash).getContext('2d');
    await new Promise(done => {
      let begin;
      const draw = now => {
        begin ??= now;
        const frame = Math.floor((now - begin) / 1000 * 60);
        canvas.drawImage(ballDrop[Math.min(frame, ballDrop.length - 1)], 0, 0, 526, 360);
        if (frame < ballDrop.length) requestAnimationFrame(draw); else done();
      };
      requestAnimationFrame(draw);
      setTimeout(done, 3000); // a hidden browser tab stops drawing
    });
    await wait(1.5);
  }
  splash.classList.add('fade-out'); document.documentElement.classList.remove('dark');
  $('[name=theme-color]').content = '#F9F9F9';
  await wait(0.5);
  splash.remove(); splash = null; ballDrop = []; app.inert = false;
}

// MARK: The phone around it

/** On a computer the phone shrinks to fit the window. On a phone the app fills the screen, above the keyboard. */
function fit() {
  const root = document.documentElement.style, view = window.visualViewport;
  root.setProperty('--fit', Math.min(1, (innerHeight - 40) / 898));
  root.setProperty('--height', `${view?.height ?? innerHeight}px`);
  root.setProperty('--top', `${view?.pageTop ?? 0}px`);
  $('#screen').classList.toggle('keyboard', isPhone.matches && !!view && innerHeight - view.height > 150);
}
fit();
window.addEventListener('resize', fit);
visualViewport?.addEventListener('resize', fit);
visualViewport?.addEventListener('scroll', fit);
const tick = () => { $('#clock').textContent = clock(new Date()).replace(/\s?[AP]M/, ''); };
tick(); setInterval(tick, 10000);
// Keeps the greeting and dates right when the page is opened again later.
document.addEventListener('visibilitychange', () => { if (!document.hidden && !splash && !document.activeElement?.matches('input')) render(); });

app.inert = false;
openSplash();
