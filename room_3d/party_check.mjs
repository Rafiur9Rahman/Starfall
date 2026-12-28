// node room_3d/party_check.mjs
// Real-time ENet peers, each with a disposable user://.
import { spawn, spawnSync } from 'node:child_process';
import { createSocket } from 'node:dgram';
import { once } from 'node:events';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { godot as defaultGodot, testEnvironment } from '../tools/astra/test-profile.mjs';
import { dirname, join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { setTimeout as sleep } from 'node:timers/promises';
import { stripVTControlCharacters } from 'node:util';

const project = resolve(import.meta.dirname, '..');
// Pass --packs from the desktop checker to use the two verified release
// packs in a clean working directory, with the test itself kept external.
const packs = ['--packs','--wild-packs','--guild-packs','--branches-packs','--depths-packs','--homes-packs','--trades-packs','--welcome-packs'].includes(process.argv[2]) ? process.argv.slice(3,5).map(file => realpathSync(file)) : null;
if (packs && packs.length !== 2) throw Error('Expected Windows and macOS packs');
const godot = (packs && process.argv[5]) || defaultGodot;
const road = process.argv[2] === '--suncrest';
const privatePack = ['--living-pack', '--combat-pack', '--guild-pack', '--kitchens-pack', '--welcome-pack', '--halls-pack', '--desks-pack'].includes(process.argv[2]) ? realpathSync(process.argv[3]) : null;
const halls = ['--halls','--halls-pack'].includes(process.argv[2]);
const kitchens = ['--kitchens','--kitchens-pack'].includes(process.argv[2]);
const welcome = ['--welcome','--welcome-packs','--welcome-pack'].includes(process.argv[2]);
const trades = ['--trades','--trades-packs'].includes(process.argv[2]);
const homes = ['--homes','--homes-packs'].includes(process.argv[2]);
const depths = ['--depths','--depths-packs'].includes(process.argv[2]);
const desks = ['--desks','--desks-pack'].includes(process.argv[2]);
const branches = desks || ['--branches','--branches-packs'].includes(process.argv[2]);
const guild = ['--guild','--guild-pack','--guild-packs'].includes(process.argv[2]);
const combat = ['--combat','--combat-pack'].includes(process.argv[2]);
const wild = ['--wild','--wild-packs'].includes(process.argv[2]);
const living = ['--living','--living-pack'].includes(process.argv[2]);
const relay = process.argv[2] === '--relay';
const keeper = process.argv[2] === '--keeper';
const test = halls ? 'halls' : kitchens ? 'kitchen' : welcome ? 'welcome' : trades ? 'quay' : homes ? 'cottage' : depths ? 'depth' : branches ? 'branch' : guild ? 'guild' : keeper ? 'keeper' : relay ? 'relay' : living ? 'living' : wild ? 'wild' : combat ? 'combat' : road ? 'suncrest' : '';
const scene = 'res://room_3d/'+(test ? test+'_' : '')+'party_check.tscn';
// The original campaign uses 18 full processes across three launches.
const timeoutMs = !test ? 1_320_000 : welcome ? 1_080_000 : relay ? 960_000 : living || halls ? 780_000 : 480_000, pollMs = 40, historyLines = 20, maxFps = 60;
const temp = realpathSync(tmpdir());
const sandbox = mkdtempSync(join(temp, 'starfall-party-'));
const hostProfile = join(sandbox, 'host');
const peers = [];
let failure = '';
const deadline = Date.now() + timeoutMs;
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => { failure ||= signal; });
}

async function reservePort() {
  const socket = createSocket('udp4');
  socket.bind(0, '127.0.0.1');
  await once(socket, 'listening');
  const { port } = socket.address();
  socket.close();
  await once(socket, 'close');
  return port;
}

function launch(role, port, resume = false) {
  const profile = join(sandbox, role === 'duplicate' ? 'guest' : role);
  if (!resume) mkdirSync(profile);
  // Limit rendering work without changing the rate of the network clock.
  const env = testEnvironment(profile);
  if (branches) env.STARFALL_CHECK_DESKS = desks ? '1' : '0';
  const cwd = packs || privatePack ? sandbox : project;
  let entry = ['--scene', scene];
  if (privatePack) {
    entry = ['--main-pack', privatePack, '--script', join(project, 'tools/starfall/party_packs.gd')];
    env.STARFALL_PACK_CHECK = join(project, 'room_3d/'+test+'_party_check.gd');
    if (role === 'host') console.log('Four peers using the extracted private playtest PCK');
  } else if (packs) {
    // Switch data sets at restart, including the host and its saved world.
    const useMac = ['guest','late','duplicate','visitor'].includes(role) !== Boolean(resume);
    const pack = packs[useMac ? 1 : 0];
    entry = ['--main-pack', pack, '--script', join(project, 'tools/starfall/party_packs.gd')];
    env.STARFALL_PACK_CHECK = join(project, 'room_3d/'+(test ? test+'_' : '')+'party_check.gd');
    if (role === 'host') console.log('Host pack ' + (useMac ? 'macOS' : 'Windows') + ' on ' + process.platform + ' Godot');
  }
  if (welcome) {
    // Use the actual main scene from each project and keep the driver outside the PCK.
    const driver = join(project, 'tools/starfall/welcome_party.gd');
    entry = packs || privatePack ? ['--main-pack', entry[1], '--script', driver] : ['--script', driver];
    delete env.STARFALL_PACK_CHECK;
  }
  const child = spawn(godot, [
    '--headless', '--path', cwd, '--max-fps', String(maxFps), ...entry,
    '--', role, String(port), hostProfile.replaceAll('\\', '/'),
    ...(resume ? [resume === true ? 'resume' : resume] : []),
  ], { cwd, windowsHide: true, env });
  const peer = { role, child, output: [], markers: new Set(), closed: false, canExit: ['flow','invalid','full','duplicate'].includes(role) };
  peers.push(peer);
  child.once('error', error => { failure ||= role + ' ' + error.message; });
  for (const input of [child.stdout, child.stderr]) {
    createInterface({ input }).on('line', raw => {
      const line = stripVTControlCharacters(raw).trim();
      if (!line) return;
      peer.output.push(line);
      if (peer.output.length > historyLines) peer.output.shift();
      if (/\bERROR:|^FATAL:|^\[FAIL\]|^FAIL(?:ED)?\b/.test(line)) failure ||= role + ' ' + line;
      if ((living || relay || keeper) && line.startsWith('LIFE ')) console.log(line);
      if (combat && line.startsWith('YARD ')) console.log(line);
      if (halls && line.startsWith('HALLS ')) console.log(role, line);
      if (kitchens && line.startsWith('KITCHEN ')) console.log(line);
      if (welcome && line.startsWith('MENU ')) console.log(role, line);
      if (trades && line.startsWith('STORE ')) console.log(line);
      if (homes && line.startsWith('HOME ')) console.log(line);
      if (depths && line.startsWith('SHAFT ')) console.log(line);
      if ((guild || branches) && line.startsWith('GUILD ')) console.log(line);
      if (combat && role === 'host' && /^PASS (four simultaneous kits|packet gap)/.test(line)) console.log(line);
      if (process.env.STARFALL_PARTY_TRACE && (line.startsWith('KIT ') || line.startsWith('MARKET '))) console.log(role, line);
      if (role === 'guest' && line.startsWith('PASS lavender remaining on return ')) console.log(line);
      if (input === child.stdout && ['LOADED ' + role, 'READY ' + role, 'PASS ' + role, 'FREE slot'].includes(line)) {
        peer.markers.add(line);
        console.log(line);
      }
    });
  }
  child.once('close', (code, signal) => {
    peer.closed = true;
    if (code !== 0) failure ||= role + ' exit ' + (signal ?? code);
    else if (!peer.canExit) failure ||= role + ' exited prematurely';
    else if (!peer.markers.has('PASS ' + role)) failure ||= 'Missing PASS ' + role;
  });
  return peer;
}

async function waitFor(label, ready) {
  while (!failure && !ready()) {
    if (Date.now() > deadline) throw Error('Timeout waiting for ' + label);
    await sleep(pollMs);
  }
  if (failure) throw Error(failure);
}

async function start(role, port, resume = false) {
  const peer = launch(role, port, resume);
  const marker = 'READY ' + role;
  await waitFor(marker, () => peer.markers.has(marker));
  return peer;
}

async function leaveSlot(host, peer) {
  peer.canExit = true;
  host.markers.delete('FREE slot');
  writeFileSync(join(hostProfile, 'drop-' + peer.role), '');
  await waitFor(peer.role + ' to leave and host to free the slot',
    () => peer.closed && host.markers.has('FREE slot'));
}

async function cleanup() {
  if (peers.some(peer => !peer.closed)) {
    mkdirSync(hostProfile, { recursive: true });
    writeFileSync(join(hostProfile, 'abort'), '');
    for (let i = 0; i < 60 && peers.some(peer => !peer.closed); i++) await sleep(pollMs);
  }
  for (const { child, closed } of peers) {
    if (closed || !child.pid || child.exitCode !== null || child.signalCode !== null) continue;
    // On Windows the console wrapper starts a second process. Only target
    // the live wrapper we launched and its own engine child.
    if (process.platform === 'win32') {
      spawnSync('taskkill.exe', ['/PID', String(child.pid), '/T', '/F'], { windowsHide: true });
    } else child.kill();
  }
  const real = realpathSync(sandbox);
  if (real === sandbox && dirname(real) === temp) {
    rmSync(real, { recursive: true, force: true, maxRetries: 8 });
  }
}

// Resolve the checkpoint written by this isolated host. A scenario
// (e.g. the older Underways trip) can run on a newer pair of packs.
function hostSave() {
  const names = ['Oracle Inc'];
  if (privatePack || packs) {
    for (const build of ['North Bridge', 'Living World', 'Eight Guilds', 'Underways', 'Clover Row', 'Quay Stores', 'Welcome', 'Oak and Road'])
      names.push('Starfall ' + build + ' playtest');
  }
  const files = names.map(name => join(hostProfile,'Godot/app_userdata',name,'starfall_coop.json')).filter(existsSync);
  if (files.length !== 1) throw Error('Expected one isolated host checkpoint, found ' + files.length);
  return files[0];
}

async function suncrest() {
  const port = await reservePort();
  const host = await start('host', port);
  const guest = await start('guest', port);
  await start('late', port);
  await start('fourth', port);
  guest.canExit = true;
  writeFileSync(join(hostProfile, 'split'), '');
  await waitFor('departure with the flour', () => guest.closed && host.markers.has('FREE slot'));
  await start('guest', port, 'reconnect');
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'restart'), '');
  await waitFor('road checkpoint', () => peers.every(peer => peer.closed));
  const save = hostSave();
  const before = JSON.parse(readFileSync(save, 'utf8'));
  const entries = Object.entries(before.players);
  const runner = entries.filter(([,p]) => p.story.flour.stage === 1);
  if (entries.length !== 4 || !before.shared.evening.beacon || runner.length !== 1 ||
      runner[0][1].story.coins !== 0 || runner[0][1].position[2] > -399 || !runner[0][1].story.outside)
    throw Error('Expected one unpaid sack on the hill, one public light and four travellers');
  console.log('PASS four split players, guest collision, rain, shared lamp and mid-road reconnect');
  const returnPort = await reservePort();
  for (const name of ['host','fourth','late','guest']) await start(name, returnPort, 'return');
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'return'), '');
  await waitFor('delivery at the Stag', () => peers.every(peer => peer.closed));
  const after = JSON.parse(readFileSync(save, 'utf8'));
  for (const [id, original] of entries) {
    const saved = after.players[id].story;
    const paid = id === runner[0][0];
    if (!paid && (!saved.outside || original.position.some((v,i) => Math.abs(v-after.players[id].position[i]) > 0.1)))
      throw Error('Changed the outlying town position on resume');
    if (saved.flour.stage !== (paid ? 2 : 0) || saved.coins !== original.story.coins + (paid ? 100 : 0) ||
        saved.horse !== original.story.horse || JSON.stringify(saved.bag) !== JSON.stringify(original.story.bag) ||
        (paid && (saved.outside || saved.flour.slice !== 'middle')))
      throw Error('Wrong courier, payment, location, horse or inventory after restart');
  }
  console.log('PASS split across Mossbell, Suncrest, Cairnwatch and Driftlight, three distant positions preserved');
  console.log('PASS host restart, P2 returns as P4, full box, one saved payment and duplicate answer refused');
}

async function stage(name,order,resume) {
  const port = await reservePort();
  for (const role of order) await start(role,port,resume);
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile,name),'');
  if (halls && name === 'lighthouse') {
    await waitFor('mid-meal departure', () =>
      peers.find(p => p.role === 'fourth').closed && existsSync(join(hostProfile,'vacant')));
    const returning = await start('fourth',port,'rejoin');
    returning.canExit = true;
  }
  if (trades && name === 'counter') {
    await waitFor('open quote released on disconnect', () =>
      peers.find(p => p.role === 'fourth').closed && existsSync(join(hostProfile,'shopper-away')));
    const shopper = await start('fourth',port,'return-buyer');
    shopper.canExit = true;
    await waitFor('Willa’s sale while the keeper is away', () =>
      peers.find(p => p.role === 'guest').closed && existsSync(join(hostProfile,'offline-sale')));
    const back = await start('guest',port,'join-counter');
    back.canExit = true;
  }
  await waitFor('the '+name+' checkpoint', () => peers.every(peer => peer.closed));
  return JSON.parse(readFileSync(hostSave(),'utf8'));
}

async function hallsParty() {
  const lunch = await stage('lighthouse',['host','guest','late','fourth'],false);
  const outing = await stage('regional',['host','fourth','guest','late'],'regional');
  if (Object.keys(lunch.players).length !== 4 || Object.keys(outing.players).length !== 4)
    throw Error('Missing travellers');
  for (const world of [lunch, outing]) {
    if (world.shared.memories.contacts.tess) throw Error('A private meeting leaked into the shared story');
  }
  const start = 500, silver = 10;
  const due = Object.values(lunch.players).map(p => p.story.coins);
  if (due.filter(x => x === start - silver).length !== 3 || !due.includes(start))
    throw Error('Expected three chowders and one interrupted meal');
  let cards = 0, loaves = 0;
  const loaf = 26;
  for (const [id, record] of Object.entries(lunch.players)) {
    const first = record.story, next = outing.players[id]?.story;
    if (!next || first.shop_id !== 'light_kitchen' || first.outside || first.guild.member ||
        next.shop_id || !next.outside || Object.keys(first.bag).length)
      throw Error('Wrong location, registration or inventory saved');
    // One traveller goes to two halls. The other three pay for
    // a seated meal, then either a night portion or a packed loaf.
    const pack = next.bag.loaf === 1;
    if (next.guild.member) cards++;
    if (pack) loaves++;
    for (const story of [first, next]) {
      const tess = story.memories.contacts.tess;
      if (next.guild.member ? !tess?.named || tess.promise !== 1 || tess.kept || tess.confidence : tess)
        throw Error('The reading hall changed a promise or moved it to a different traveller');
    }
    const night = next.guild.member ? 0 : pack ? loaf : silver;
    if (Object.keys(next.bag).length !== Number(pack) || (pack && next.guild.member) ||
        first.coins - next.coins !== silver + night)
      throw Error('Incorrect regional bill on disk');
  }
  if (cards !== 1 || loaves !== 1) throw Error('Expected one travelling member and one loaf');
  console.log('PASS private promise at the Crownmere chart while three friends finish lunch, one reader in both saves');
  console.log('PASS shared chair, four seated orders, interrupted bite, live reconnect, slot swap, seven kitchens, rain, one saved loaf and one Guild card');
}

async function kitchenParty() {
  const initial = await stage('kitchen',['host','guest','late','fourth'],false);
  const restored = await stage('second-helping',['host','fourth','guest','late'],'second-helping');
  const entries = Object.entries(initial.players);
  if (entries.length !== 4 || Object.keys(restored.players).length !== 4)
    throw Error('Missing hosted diner');
  let completed = 0;
  for (const [id, record] of entries) {
    const previous = record.story, current = restored.players[id]?.story;
    if (!current || previous.last_breakfast || current.checkout_day !== previous.checkout_day)
      throw Error('Changed kitchen receipt on reconnect');
    if (current.last_breakfast) {
      if (current.last_breakfast !== 1 || current.checkout_day !== 1 || previous.coins !== 500 ||
          Object.keys(previous.bag).length || current.coins !== 474 || current.bag.loaf !== 1 || Object.keys(current.bag).length !== 1)
        throw Error('Unexpected breakfast day, charge or packed loaf');
      completed++;
    } else if (current.coins !== previous.coins || JSON.stringify(current.bag) !== JSON.stringify(previous.bag)) {
      throw Error('Changed street receipt after changing seats');
    }
  }
  if (completed !== 1) throw Error('Expected a single breakfast across both visits');
  console.log('PASS four diners, distant counters, cancelled and replayed tickets, slot swap, one saved breakfast and one packed loaf');
}

async function welcomeParty() {
  const first = await stage('start',['host','guest','late','fourth'],false);
  const last = await stage('return',['host','fourth','guest','late'],'return');
  for (const save of [first,last]) {
    const origins = Object.values(save.players).map(p => p.story.evening.origin).sort();
    if (origins.join(',') !== 'adventurer,citizen,later,later' ||
        /"(hide_welcome|interface_scale|high_contrast|reduced_motion)":/.test(JSON.stringify(save)))
      throw Error('Expected four origins and no local setting in the shared world');
  }
  for (const [id,p] of Object.entries(first.players)) {
    const restored = last.players[id]?.story;
    if (!restored || restored.evening.origin !== p.story.evening.origin ||
        ['room_id','room_key','coins'].some(field => restored[field] !== p.story[field]))
      throw Error('Guest identity, booking or purse did not survive a seat change');
  }
  console.log('PASS four production menus, private address on F2 and Start, local About, host save, Rejoin and seat swap');
}

async function stores() {
  const first = await stage('counter',['host','guest','late','fourth'],false);
  const last = await stage('next-shift',['host','fourth','guest','late'],'next-shift');
  const key = first.wares.keeper;
  const a = first.wares.accounts[key], b = last.wares.accounts[key];
  if (key === 'host' || Object.keys(first.players).length !== 4 ||
      Object.keys(first.wares.accounts).length !== 1 || !a || !b ||
      a.stock.shell !== 1 || a.helpers.length !== 1 || a.made !== 1 ||
      a.earned !== 28 || a.taken || a.sales !== 2 || a.log.length !== 2 ||
      a.log[0].source !== 'Willa' || a.log[0].clerk !== 'Helper' ||
      a.log[1].source !== 'Traveller' || first.players[key].story.coins !== 482)
    throw Error('Missing keeper, customer or unpaid sale');
  const sales = Object.values(first.players).filter(p => p.story.bag.nuts === 1);
  if (sales.length !== 1 || sales[0].story.coins !== 490 ||
      first.wares.porter.spent !== 18 || first.wares.porter.supplied !== 1 ||
      last.wares.porter.spent !== 18 || last.wares.porter.supplied !== 1)
    throw Error('Expected one buyer at each price and one supplier payment');
  if (last.wares.keeper || last.wares.sign || b.earned !== 28 || b.taken !== 28 ||
      b.sales !== 2 || Object.keys(b.stock).length || b.helpers.length ||
      b.log.length !== 3 || b.log[0].source !== 'Collected' || b.log[0].left ||
      last.players[key].story.bag.shell !== 1 || last.depths.shafts[0].floor !== 1)
    throw Error('Expected one withdrawal, one returned shell and a working mine');
  for (const [id, player] of Object.entries(first.players)) {
    if (last.players[id].story.coins !== player.story.coins + (id === key ? 28 : 0))
      throw Error('A payment followed a seat change');
  }
  console.log('PASS four live players, till race, helper with absent keeper, reconnect, restart, private balances and goods');
}

async function cottages() {
  const first = await stage('leases',['host','guest','late','fourth'],false);
  const last = await stage('second-day',['host','fourth','guest','late'],'second-day');
  const owners = Object.keys(first.homes);
  if (owners.length !== 1 || owners[0] === 'host' || !first.homes[owners[0]].until ||
      Object.keys(first.homes[owners[0]].guests).length !== 1)
    throw Error('Expected a guest tenant and one lent key');
  const key = owners[0], title = last.homes[key];
  if (!title || title.id !== 'clover' || title.until || Object.keys(title.guests).length ||
      title.layout.rush.join(',') !== '-9,5,2' || last.depths.shafts[0].floor !== 1)
    throw Error('Expected a protected permanent title, furnishing and open mine');
  for (const [id, player] of Object.entries(first.players)) {
    const difference = id === key ? title.credit - first.homes[key].credit : 0;
    if (last.players[id].story.coins !== player.story.coins - difference)
      throw Error('Restart lost rent credit or charged a different identity');
  }
  console.log('PASS four live players, contested lease, visitor help, concurrent delver, changed seats, revocation and purchase');
}

async function underways() {
  const first = await stage('lifts',['host','guest','late','fourth'],false);
  const last = await stage('revisit',['host','fourth','guest','late'],'revisit');
  const holds = Object.values(first.players).map(p => p.story.finds);
  if (holds.length!==4 || holds.filter(f => f.cleared===1).length!==2 ||
      holds.filter(f => Object.keys(f.held).length===1).length!==1 || first.depths.shafts[0].floor!==2 ||
      first.depths.shafts[1].floor!==1 || first.depths.shafts.slice(2).some(s => s.floor))
    throw Error('Wrong delvers on disk or inconsistent floors');
  for (const [identity,p] of Object.entries(first.players)) {
    const after = last.players[identity].story, f = p.story.finds;
    if (after.finds.cleared!==f.cleared || Object.keys(after.finds.held).length ||
        ['bell_brass','moth_silk','glowcap'].reduce((total,item) => total+(after.bag[item]||0),0)!==f.cleared ||
        after.coins!==p.story.coins)
      throw Error('Wrong haul after exchanging seats and attempting to replay the chest');
  }
  console.log('PASS split group, two independent shafts, bell relay, vault shares, three occupied floors, different seats, one find per delver');
}

async function branchOffices() {
  const queued = await stage('branches',['host','guest','late','fourth'],false);
  const final = await stage('accounts',['host','fourth','guest','late'],'accounts');
  const stored = Object.entries(queued.players);
  const awards = stored.filter(([, p]) => p.story.guild.book.totals.orders);
  const pending = stored.filter(([, p]) => p.story.guild.book.escort.ready);
  if (stored.length !== 4 || awards.length !== 1 || pending.length !== 1 ||
      !queued.shared.guild.book.filled.graft || awards[0][0] === pending[0][0])
    throw Error('Wrong offices, supplies or escort saved');
  for (const [id, player] of stored) {
    const before = player.story, after = final.players[id].story;
    const carrier = id === pending[0][0];
    if (after.coins !== before.coins + (carrier ? 140 : 0) ||
        Object.keys(after.guild.book.counter.held).length ||
        Boolean(after.guild.book.totals.walk) !== carrier ||
        (carrier && (before.guild.book.counter.held.horn !== 1 || after.bag.horn !== 1 || after.bag.hide !== 1)))
      throw Error('An item or payment changed hands across the restart');
  }
  if (desks) {
    const winner = awards[0][0], carrier = pending[0][0];
    if ([queued, final].some(world => world.players[winner].story.shop_id !== 'bell_nursery') ||
        final.players[carrier].story.shop_id !== 'chart_hall')
      throw Error('Expected the same two members in separate Guild rooms');
    const buyers = stored.filter(([,p]) => p.story.bag.iron_pan);
    if (buyers.length !== 1 || buyers[0][0] === winner || buyers[0][0] === carrier ||
        buyers[0][1].story.bag.pear !== 2 || final.players[buyers[0][0]].story.bag.iron_pan !== 1)
      throw Error('The customer and the reader must be two separate returning players');
    console.log('PASS delayed delivery, live market board, one purchase and a private receipt after restart');
    console.log('PASS indoor and express settlement, linked desk, collection and promotion across two saved interiors');
  }
  console.log('PASS four Guild records, contention, private collection, escort, seat swap and replay');
}

async function guildDelivery() {
  const first = await stage('guild',['host','guest','late','fourth'],false);
  const receipts = data => Object.entries(data.players).filter(([,p]) => p.story.guild.tin.role)
    .sort(([,a],[,b]) => a.story.guild.tin.role - b.story.guild.tin.role);
  const pair = receipts(first);
  if (pair.length !== 2 || first.shared.guild.tin.stage !== 3 ||
      pair.some(([,p]) => p.story.guild.tin.paid) || pair[0][0] === pair[1][0])
    throw Error('Expected two distinct unpaid legs');
  const paid = await stage('payout',['host','fourth','late'],'payout');
  const final = await stage('receipt',['host','late','fourth','guest'],'receipt');
  for (const world of [paid, final]) {
    const shelf = world.shared.guild.tin;
    if (receipts(world).length !== 2 || Object.keys(world.players).length !== 4 ||
        shelf.loaves !== 3 || shelf.stage !== 6) throw Error('Inconsistent world stock or roster');
    for (const [id, p] of Object.entries(world.players)) {
      const leg = pair.findIndex(([key]) => key === id);
      const price = leg === 1 ? 26 : 0;
      if (p.story.guild.tin.paid !== (leg >= 0) ||
          p.story.coins !== first.players[id].story.coins + (leg >= 0 ? 50 : 0) - price)
        throw Error('Missing, duplicate or misdirected reward');
    }
  }
  console.log('PASS two desks, disputed job, one tin, two restarts, offline payout, one sale and no replay');
}

async function aid() {
  const first = await stage('hollow',['host','guest','late','fourth'],false);
  const after = await stage('home',['host','late','fourth','guest'],'home');
  const helpers = world => Object.keys(world.players).filter(key =>
    world.players[key].story.memories.contacts.fenn?.rescue === 1);
  const now = first.living.fenn.care;
  const saved = after.living.fenn.care;
  if (Object.keys(first.players).length !== 4 || Object.keys(after.players).length !== 4 ||
      !now.hurt || now.aid < now.hurt || now.death || saved.hurt !== now.hurt || saved.aid !== now.aid || saved.death ||
      helpers(first).length !== 1 || helpers(after).length !== 1 || helpers(first)[0] !== helpers(after)[0]) {
    throw Error('Wrong injury, treatment or witness across the restart');
  }
  console.log('PASS real herd contact, last witness gone, two attempts, one rescue remembered by the same returning guest');
}

// One ledger and four observations across two processes per player.
// Check the disk as well as each client's view of the timed journey.
async function nightRoad() {
  const hills = await stage('hills',['host','guest','late','fourth'],false);
  if (hills.living.tess.wages !== 0 || hills.living.tess.trip.route !== 'link/3' ||
      Object.keys(hills.players).length!==4) throw Error('Expected one unfinished High Pass trip');
  console.log('PASS High Pass with four separate views, last observer leaves and all peers close');
  const coast = await stage('coast',['host','fourth','late','guest'],'coast');
  const bag = Object.keys(coast.players).filter(key => coast.players[key].story.bag.satchel);
  if (coast.living.tess.wages !== 1 || coast.living.tess.stock !== 1 || bag.length !== 1 ||
      Object.keys(coast.players).length !== 4 ||
      Object.keys(hills.players).some(key => !coast.players[key] ||
        (hills.players[key].story.coins-coast.players[key].story.coins)!==(key===bag[0]?180:0)) ||
      coast.players[bag[0]].story.bag.satchel !== 1) throw Error('Wrong owner, stock or payment after landing');
  console.log('PASS all four observers across midnight, reconnect at Tideglass, two claims for one sale and one delivery');
}

async function lives() {
  const signal = name => writeFileSync(join(hostProfile,name),'');
  const checkpoint = () => JSON.parse(readFileSync(hostSave(),'utf8'));
  const stop = async name => {
    for (const peer of peers) peer.canExit = true;
    signal(name);
    await waitFor('closing '+name, () => peers.every(peer => peer.closed));
    return checkpoint();
  };
  const port = await reservePort();
  const host = await start('host',port);
  const guest = await start('guest',port);
  await start('late',port);
  await start('fourth',port);
  guest.canExit = true;
  signal('morning');
  await waitFor('leaving before lunch', () => guest.closed && host.markers.has('FREE slot'));
  const road = await stop('save-road');
  const entries = Object.entries(road.players);
  const owners = entries.filter(([,p]) => p.story.memories.contacts.rue?.promise);
  if (entries.length !== 4 || owners.length !== 1 || road.living.rue.wages !== 0 ||
      road.living.rue.stage !== 'out' || road.living.rue.trip.route !== road.living.rue.route ||
      owners[0][1].story.memories.contacts.kip.promise !== 1 || owners[0][1].story.memories.contacts.kip.missed ||
      owners[0][1].story.memories.incident.source !== 'kip' || owners[0][1].story.bag.biscuit !== 1 ||
      entries.some(([,p]) => 'living' in p.story)) throw Error('Expected one world ledger and one absent promise maker');
  const key = owners[0][0];
  console.log('PASS four views of one departure, last observer leaves, private report received while offline');
  const joinAgain = async (stage,order) => {
    const next = await reservePort();
    for (const name of order) await start(name,next,stage);
  };
  await joinAgain('oven',['host','fourth','late','guest']);
  signal('oven');
  await waitFor('third day at the oven', () => existsSync(join(hostProfile,'heard3')));
  const oven = await stop('last-save');
  function check(world) {
    const story = world.players[key].story;
    const peers = Object.entries(world.players).filter(([id]) => id !== key).map(([,p]) => p.story);
    if (Object.keys(world.shared.memories.contacts).length || world.shared.memories.incident.when ||
        story.memories.contacts.rue.slice !== 'soft' || peers.filter(p => p.memories.contacts.rue?.slice === 'crust').length !== 1)
      throw Error('The pastry choices escaped their owner or changed after a seat swap');
    if (peers.length !== 3 || !story.memories.contacts.rue.confidence || !story.memories.contacts.rue.kept ||
        !story.memories.contacts.kip.kept || story.memories.contacts.kip.days !== 2 || story.memories.contacts.kip.promise ||
        peers.some(p => p.memories.contacts.kip) ||
        story.memories.incident.paid <= 0 || story.bag.biscuit !== 1 || story.coins !== road.players[key].story.coins - 20 ||
        peers.some(p => p.memories.contacts.rue?.confidence || p.memories.incident.when || p.bag.biscuit) ||
        peers.filter(p => p.memories.contacts.rue?.shared).length !== 1 ||
        world.living.rue.wages !== 3 || world.living.rue.round_id !== 3 ||
        world.living.rue.fares > world.living.rue.wages) throw Error('A personal receipt, confidence or shared handover changed');
  }
  check(oven);
  console.log('PASS paused world, P2 returns as P4, continuous approach, one repayment, separate visits, three working days');
  await joinAgain('friends',['host','guest','late','fourth']);
  const final = await stop('friends');
  check(final);
  if (final.players[key].story.memories.incident.paid !== oven.players[key].story.memories.incident.paid ||
      final.living.rue.last_visit !== oven.living.rue.last_visit) throw Error('Repeated settlement on restart');
  console.log('PASS second restart, P4 returns as P2 with private confidence, unchanged payment and delivery timestamps');
}

async function practice() {
  const port = await reservePort();
  const host = await start('host', port);
  const guest = await start('guest', port);
  await start('late', port);
  await start('fourth', port);
  guest.canExit = true;
  writeFileSync(join(hostProfile, 'yard-ready'), '');
  await waitFor('two-way parry and exit', () => guest.closed && host.markers.has('FREE slot'));
  console.log('PASS late join during cast, split party, shared bow and spell impacts, no PvP, both shields');
  await start('guest', port, 'reconnect');
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'checkpoint'), '');
  await waitFor('practice checkpoint', () => peers.every(peer => peer.closed));
  const save = hostSave();
  const world = JSON.parse(readFileSync(save, 'utf8'));
  const players = Object.values(world.players);
  const player = players.find(p => p.story.horse === 'Lark');
  if (players.length !== 4 || !player || player.story.coins !== 0 ||
      Object.keys(player.story.bag).length !== 12 || Math.abs(player.position[2] + 129.08) > 0.1 ||
      players.some(p => 'combat' in p.story || 'training' in p.story || 'poise' in p.story)) {
    throw Error('Training checkpoint corrupted private progress');
  }
  const returned = 2; // MarketStory.KeyState.RETURNED
  if (players.some(p => p.story.room_key !== returned || p.story.checkout_due !== false)) {
    throw Error('A player kept an overnight room or still owes checkout after leaving for practice');
  }
  console.log('PASS disconnect while guarding, clean rejoin, full bag, empty wallet, horse and four checkouts on disk');
}

async function habitats() {
  const port = await reservePort();
  await start('host', port);
  await start('guest', port);
  await start('late', port);
  await start('fourth', port);
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'four-ready'), '');
  await waitFor('field trip and rescue', () => peers.every(peer => peer.closed));
  const path = hostSave();
  function verifySharedSave() {
    const world = JSON.parse(readFileSync(path, 'utf8'));
    const players = Object.values(world.players);
    const count = players.reduce((n,p) => n + (p.story.bag.ember_badge || 0), 0);
    const camp = world.habitats[1];
    if (players.length !== 4 || 'habitats' in world.shared || players.some(p => 'habitats' in p.story) ||
        count !== 1 || camp.toll !== 1 || camp.members[0].hp !== 0 || camp.members[0].drop.length)
      throw Error('Expected one world, one defeat and a single owner');
  }
  verifySharedSave();
  console.log('PASS sword combo, guest-only terrain, late join, two claims, separated groups, rescue');
  const again = await reservePort();
  for (const role of ['host','fourth','late','guest']) await start(role, again, 'reload');
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'restore'), '');
  await waitFor('reordered arrivals', () => peers.every(peer => peer.closed));
  verifySharedSave();
  console.log('PASS four players after restart, changed slots, safe re-entry and reward ownership');
}

async function market() {
  const port = await reservePort();
  const flow = launch('flow', port);
  await waitFor('solo save and menu flow', () => flow.closed);
  const host = await start('host', port);
  const invalid = launch('invalid', port);
  await waitFor('invalid character rejection', () => invalid.closed);
  await start('guest', port);
  await start('late', port);
  const fourth = await start('fourth', port);
  const full = launch('full', port);
  await waitFor('fifth player rejection', () => full.closed);

  await leaveSlot(host, fourth);
  const visitor = await start('visitor', port);
  await leaveSlot(host, visitor);
  await start('rejoin', port);

  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'finish'), '');
  await waitFor('host shutdown and guest disconnects', () => peers.every(peer => peer.closed));
  console.log('PASS four saved characters, invalid/full rejected, private bags, revised trade, mid-trade disconnect, slot reuse, host shutdown');

  // Reuse the exact profiles after terminating every Godot instance.
  // Check the timer on disk, then open the clients' menus before the
  // host's clock starts again. Keep slot order and actual time intact.
  const save = hostSave();
  const saved = JSON.parse(readFileSync(save, 'utf8'));
  const lavender = Object.values(saved.players).filter(p => p.cooldowns.lavender > 0);
  if (lavender.length !== 1 || lavender[0].story.equipped !== 'pin')
    throw Error('Missing personal gathering cooldown on disk');
  console.log('PASS lavender saved for the pin owner', lavender[0].cooldowns.lavender, 'ms');
  const restartPort = await reservePort();
  const returning = ['late', 'guest'].map(role => launch(role, restartPort, true));
  await waitFor('guests at the menu', () => returning.every(p => p.markers.has('LOADED ' + p.role)));
  await start('host', restartPort, true);
  for (const peer of returning) {
    writeFileSync(join(hostProfile, 'resume-' + peer.role), '');
    await waitFor('return ' + peer.role, () => peer.markers.has('READY ' + peer.role));
  }
  const duplicate = launch('duplicate', restartPort, true);
  await waitFor('duplicate profile rejection', () => duplicate.closed);
  await start('rejoin', restartPort, true);
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'resumed'), '');
  await waitFor('rejoined guests and host shutdown', () => peers.every(peer => peer.closed));
  const final = JSON.parse(readFileSync(save, 'utf8'));
  if (final.world.day !== 2) throw Error('Missing final checkpoint on window close');
  const horses = Object.values(final.players).map(p => p.story.horse).filter(Boolean).sort();
  if (horses.join(',') !== 'Bramble,Honey,Ink,Lark') throw Error('Missing private horse ownership on disk');
  console.log('PASS four individually purchased horses survive on disk');
  const wards = Object.values(final.players).map(player => player.story.ward);
  if (!final.shared.ward.stocked || final.shared.ward.projection !== 'ferry' ||
      wards.filter(ward => ward.helped && ward.memory === 'ferry' && ward.charted).length !== 1)
    throw Error('Missing visiting story or public window');
  console.log('PASS guest star wheel, personal chart and shared hospital on disk');
  const aprons = Object.values(final.players).map(player => player.story.apron);
  // Some visitors were offline for the entire evening. Their cached copy
  // is refreshed on arrival. Four active records should already match.
  const seen = aprons.filter(cloth => cloth.patches.includes('honey')).length;
  const sewn = aprons.filter(cloth => cloth.mine.includes('honey')).length;
  if (!final.shared.apron.patches.includes('honey') || final.shared.apron.mine.length ||
      seen !== 4 || sewn !== 1)
    throw Error(`Missing public cloth or wrong private stitch (${seen} active copies, ${sewn} letters)`);
  console.log('PASS supper square shared with four, guest letter kept private');
  const lives = Object.values(final.players).map(player => player.story.evening);
  if (!final.shared.evening.supper || !final.shared.evening.beacon ||
      final.players.host.story.evening.origin !== 'adventurer' ||
      lives.filter(life => life.origin === 'citizen' && life.tray === 2).length !== 1 ||
      lives.filter(life => life.watch === 2).length !== 1) throw Error('Missing private work or public changes');
  console.log('PASS separate first jobs, origin records and shared town on disk');
  const morning = await reservePort();
  for (const name of ['host', 'visitor', 'fourth', 'guest']) await start(name, morning, 'morning');
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'morning'), '');
  await waitFor('returning and previously absent players', () => peers.every(peer => peer.closed));
  console.log('PASS new morning, two absent friends see the cloth, one guest keeps their letter and chart');
  console.log('PASS persisted rain, host restart, guest slot swap, renamed guest, duplicate key rejection, trade and inventory recovery');
}

try {
  if (halls) await hallsParty();
  else if (kitchens) await kitchenParty();
  else if (welcome) await welcomeParty();
  else if (trades) await stores();
  else if (homes) await cottages();
  else if (depths) await underways();
  else if (branches) await branchOffices();
  else if (guild) await guildDelivery();
  else if (keeper) await aid();
  else if (relay) await nightRoad();
  else if (living) await lives();
  else if (wild) await habitats();
  else if (combat) await practice();
  else if (road) await suncrest();
  else await market();
} catch (error) {
  console.error('FAIL ' + error.message);
  for (const peer of peers) console.error('[' + peer.role + ']\n' + peer.output.join('\n'));
  process.exitCode = 1;
} finally {
  await cleanup();
}
