// node tools/astra/check.mjs [room|town|all]   (default: both 3D checks)
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '../..');
const godot = join(homedir(), 'Desktop/Godot_v4.7.2-stable_win64_console.exe');
const fps = 60, frameLimit = 12000, timeoutMs = 90000, detailLimit = 8;
const suites = {
  room: ['room_3d/check', 'AUDIT failures: 0'],
  town: ['room_3d/town_check', 'TOWN failures: 0'],
  prototype: ['prototype_3d/check', 'AUDIT shop failures=0'],
  campaign: ['tests/run_all', 'ALL SUITES PASSED'],
  smoke: ['tools/world_smoke', 'world_smoke: OK'],
};
const [scope, ...extra] = process.argv.slice(2);
if (extra.length || ![undefined, 'room', 'town', 'all'].includes(scope)) {
  console.error('Usage: node tools/astra/check.mjs [room|town|all]');
  process.exit(2);
}
const names = scope === 'all' ? Object.keys(suites) : scope ? [scope] : ['room', 'town'];
const temp = realpathSync(tmpdir());
const profile = mkdtempSync(join(temp, 'oracle-check-'));
const log = join(profile, 'Godot/app_userdata/Oracle Inc/logs/godot.log');

function run(name) {
  const [scene, marker] = suites[name];
  const result = spawnSync(godot, [
    '--headless', '--path', root, '--fixed-fps', String(fps),
    '--scene', `res://${scene}.tscn`, '--quit-after', String(frameLimit),
  ], { env: { ...process.env, APPDATA: profile }, windowsHide: true, timeout: timeoutMs, encoding: 'utf8' });
  if (result.error) throw result.error;
  const lines = (result.stdout + '\n' + result.stderr).split(/\r?\n/).filter(Boolean);
  const errors = lines.filter((line, index) => {
    // Only these two fixtures intentionally load broken JSON. Check their stack frames.
    if (name === 'campaign' && line.startsWith('ERROR: Parse JSON failed.') &&
        lines.slice(index + 1, index + 6).some(s =>
          / (_bak_recovers_a_corrupt_primary|_corrupt_with_no_bak_returns_empty) \(res:\/\/tests\/test_save\.gd:/.test(s))) return false;
    return /^(?:.*\bERROR:|\[FAIL\]|FAIL\b|FAILED\b)|\.gd :: /.test(line);
  });
  if (result.status !== 0 || !lines.includes(marker) || errors.length) {
    const why = result.status !== 0 ? `exit ${result.signal ?? result.status}` :
      !lines.includes(marker) ? 'missing completion marker' : 'unexpected error';
    const detail = errors.length ? errors.slice(0, detailLimit) : lines.slice(-detailLimit);
    throw new Error(`${name} ${why}\n${detail.join('\n')}`);
  }
  // The campaign tests overwrite save slots. Require evidence from a preceding
  // 3D check that Godot actually used this invocation's new profile.
  if (!readFileSync(log, 'utf8').startsWith('Godot Engine v4.7.2.')) {
    throw new Error('Isolated Godot 4.7.2 profile not confirmed. Stopping checks.');
  }
  const count = lines.filter(line => /^(?:PASS |\[PASS\] )/.test(line)).length;
  return count ? `${name} ${count}` : name;
}

try {
  console.log('PASS ' + names.map(run).join(' · '));
} catch (error) {
  console.error('FAIL ' + error.message);
  process.exitCode = 1;
} finally {
  if (dirname(realpathSync(profile)) === temp) rmSync(profile, { recursive: true, force: true });
}
