// node room_3d/party_check.mjs
// Real-time ENet peers, each with a disposable user:// in its own APPDATA.
import { spawn, spawnSync } from 'node:child_process';
import { createSocket } from 'node:dgram';
import { once } from 'node:events';
import { mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { setTimeout as sleep } from 'node:timers/promises';
import { stripVTControlCharacters } from 'node:util';

const project = resolve(import.meta.dirname, '..');
const godot = join(homedir(), 'Desktop/Godot_v4.7.2-stable_win64_console.exe');
const scene = 'res://room_3d/party_check.tscn';
const timeoutMs = 180_000, pollMs = 40, historyLines = 12, maxFps = 60;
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
  const child = spawn(godot, [
    '--headless', '--path', project, '--max-fps', String(maxFps), '--scene', scene,
    '--', role, String(port), hostProfile.replaceAll('\\', '/'),
    ...(resume ? ['resume'] : []),
  ], { cwd: project, windowsHide: true, env: { ...process.env, APPDATA: profile } });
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
      if (input === child.stdout && ['READY ' + role, 'PASS ' + role, 'FREE slot'].includes(line)) {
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

try {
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
  // P2 and P3 swap places, one has renamed their character.
  const restartPort = await reservePort();
  await start('host', restartPort, true);
  await start('late', restartPort, true);
  await start('guest', restartPort, true);
  const duplicate = launch('duplicate', restartPort, true);
  await waitFor('duplicate profile rejection', () => duplicate.closed);
  await start('rejoin', restartPort, true);
  for (const peer of peers) peer.canExit = true;
  writeFileSync(join(hostProfile, 'resumed'), '');
  await waitFor('rejoined guests and host shutdown', () => peers.every(peer => peer.closed));
  const save = join(hostProfile, 'Godot/app_userdata/Oracle Inc/starfall_coop.json');
  if (JSON.parse(readFileSync(save, 'utf8')).world.day !== 2) throw Error('Missing final checkpoint on window close');
  console.log('PASS persisted rain, host restart, guest slot swap, renamed guest, duplicate key rejection, trade and inventory recovery');
} catch (error) {
  console.error('FAIL ' + error.message);
  for (const peer of peers) console.error('[' + peer.role + ']\n' + peer.output.join('\n'));
  process.exitCode = 1;
} finally {
  await cleanup();
}
