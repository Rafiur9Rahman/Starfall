// Starfall headless checks. By default run the room and town suites.
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '../..');
const godot = join(homedir(), 'Desktop/Godot_v4.7.2-stable_win64_console.exe');
const fps = 60, frameLimit = 12000, timeoutMs = 90000, detailLimit = 8;
const suites = {
  room: ['room_3d/check', 'AUDIT failures: 0'],
  lodge: ['room_3d/lodge_check', 'LODGE failures: 0'],
  town: ['room_3d/town_check', 'TOWN failures: 0'],
  clock: ['room_3d/world_time_check', 'WORLD TIME failures: 0'],
  saves: ['room_3d/party_save_check', 'PARTY SAVE failures: 0'],
  character: ['room_3d/character_check', 'CHARACTER failures: 0'],
  bag: ['room_3d/bag_check', 'BAG failures: 0'],
};
const [requested = 'both', ...extra] = process.argv.slice(2);
const scope = requested === '--all' ? 'all' : requested;
const scopes = [...Object.keys(suites), 'both', 'all'];
if (extra.length || !scopes.includes(scope)) {
  console.error('Usage: node tools/astra/check.mjs [' + scopes.join('|') + ']');
  process.exit(2);
}
const names = scope === 'all' ? Object.keys(suites) : scope === 'both' ? ['room', 'town'] : [scope];
const temp = realpathSync(tmpdir());

function launch(name, profile, resume = false) {
  const [scene, marker] = suites[name];
  const result = spawnSync(godot, [
    '--headless', '--path', root, '--fixed-fps', String(fps),
    '--scene', `res://${scene}.tscn`, '--quit-after', String(frameLimit),
    ...(resume ? ['--', '--resume'] : []),
  ], { env: { ...process.env, APPDATA: profile }, windowsHide: true, timeout: timeoutMs, encoding: 'utf8' });
  if (result.error) throw result.error;
  const lines = (result.stdout + '\n' + result.stderr).split(/\r?\n/).filter(Boolean);
  const errors = lines.filter(line => /^(?:.*\bERROR:|\[FAIL\]|FAIL\b|FAILED\b)|\.gd :: /.test(line));
  if (result.status !== 0 || !lines.includes(marker) || errors.length) {
    const why = result.status !== 0 ? `exit ${result.signal ?? result.status}` :
      !lines.includes(marker) ? 'missing completion marker' : 'unexpected error';
    const detail = errors.length ? errors.slice(0, detailLimit) : lines.slice(-detailLimit);
    throw new Error(`${name} ${why}\n${detail.join('\n')}`);
  }
  // Starfall keeps the original user data path so existing players can resume.
  const log = join(profile, 'Godot/app_userdata/Oracle Inc/logs/godot.log');
  if (!readFileSync(log, 'utf8').startsWith('Godot Engine v4.7.2.')) {
    throw new Error('Isolated Godot 4.7.2 profile not confirmed. Stopping checks.');
  }
  return lines.filter(line => /^(?:PASS |\[PASS\] )/.test(line)).length;
}

function run(name) {
  const profile = mkdtempSync(join(temp, 'StarfallChecks-'));
  try {
    let count = launch(name, profile);
    // The second process must use the bag checkpoint from this same suite.
    if (name === 'bag') count += launch(name, profile, true);
    return count ? `${name} ${count}` : name;
  } finally {
    if (dirname(realpathSync(profile)) === temp && realpathSync(profile) === profile)
      rmSync(profile, { recursive: true, force: true });
  }
}

try {
  console.log('PASS ' + names.map(run).join(' · '));
} catch (error) {
  console.error('FAIL ' + error.message);
  process.exitCode = 1;
}
