// Starfall headless checks. By default run the room and town suites.
import { spawnSync } from 'node:child_process';
import { stripVTControlCharacters } from 'node:util';
import { mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { scopes, suites } from './suites.mjs';
import { godot, testEnvironment } from './test-profile.mjs';

const root = resolve(import.meta.dirname, '../..');
const fps = 60, cameraFps = 120, frameLimit = 12000, timeoutMs = 300_000, detailLimit = 8;
// Simulated pad input, all 112 chairs, all three bites on the 56 dining orders.
const seats = {frames: 250_000, timeout: 1_800_000};
const longRoutes = ['post','delivery','guard','wardjob','mine','oak','halls','publicrooms','saddles','doors','outing','tradewalk','homewalk'];
const [requested = 'both', ...extra] = process.argv.slice(2);
const scope = requested === '--all' ? 'all' : requested;
if (extra.length || !scopes.includes(scope)) {
  console.error('Usage: node tools/astra/check.mjs [' + scopes.join('|') + ']');
  process.exit(2);
}
const names = scope === 'all' ? Object.keys(suites) : scope === 'both' ? ['room', 'town'] : [scope];
const temp = realpathSync(tmpdir());

function launch(name, profile, resume = false) {
  const [scene, marker, route] = suites[name];
  const entry = scene.endsWith('.gd') ? ['--script', 'res://'+scene] : ['--scene', 'res://'+scene+'.tscn'];
  const frames = name === 'seats' ? seats.frames : name === 'publicrooms' ? 82000 : name === 'suncrest' ? 62000 : longRoutes.includes(name) ? 48000 :
    ['stable','town'].includes(name) ? 21000 : frameLimit;
  const result = spawnSync(godot, [
    '--headless', '--path', root, '--fixed-fps', String(name === 'camera' ? cameraFps : fps),
    ...entry, '--quit-after', String(frames),
    ...(resume ? ['--', '--resume'] : route ? ['--', route] : []),
  ], { env: testEnvironment(profile), windowsHide: true, timeout: name === 'seats' ? seats.timeout : name === 'suncrest' || longRoutes.includes(name) ? 600_000 : timeoutMs, encoding: 'utf8' });
  if (result.error) throw result.error;
  const lines = stripVTControlCharacters(result.stdout + '\n' + result.stderr).split(/\r?\n/).filter(Boolean);
  if (process.env.STARFALL_CHECK_TRACE === '1') {
    console.log('RUN ' + name + (resume ? ' --resume' : ''));
    console.log(lines.join('\n'));
  }
  const errors = lines.filter(line => /^(?:.*\bERROR:|\[FAIL\]|FAIL\b|FAILED\b)|\.gd :: /.test(line));
  if (result.status !== 0 || !lines.includes(marker) || errors.length) {
    const why = result.status !== 0 ? `exit ${result.signal ?? result.status}` :
      !lines.includes(marker) ? 'missing completion marker' : 'unexpected error';
    // A single script error can cause dozens of failed checks on stdout.
    // Preserve the original cause and line before showing consequences.
    const important = lines.filter(line => /\bERROR:|\.gd:\d+\b/.test(line));
    const detail = errors.length ? [...new Set([...important, ...errors])].slice(0, detailLimit) : lines.slice(-detailLimit);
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
    // The second process must use the checkpoint from this same suite.
    if (['post','delivery','guard','wardjob','mine','oak','halls','tradewalk','homewalk','breakfast','bag','evening','slots','opening','welcome','week','suncrest','combat','wild','hollows'].includes(name)) count += launch(name, profile, true);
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
