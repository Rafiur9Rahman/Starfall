// Build the private atlas locally. The game supplies all routes and positions.
// This comparison stays outside the runtime, as does the recorded timetable.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join, resolve } from 'node:path';
import { godot, testEnvironment } from '../../astra/test-profile.mjs';

const project = resolve(import.meta.dirname, '../../..');
const output = resolve(process.argv[2] || '.');
if (process.argv.length !== 3 || extname(output).toLowerCase() !== '.html')
  throw Error('Usage: node tools/starfall/living_atlas/build.mjs path/to/atlas.html');
if (existsSync(output)) throw Error('Choose a new file. This one already exists.');
const temp = realpathSync(tmpdir());
const profile = mkdtempSync(join(temp, 'StarfallChecks-atlas-'));
const minutesPerDay = 24 * 60, first = 7 * 60, days = 5, coachSpeed = 8;
const tolerance = 0.01;

// A separate all-pairs distance table for the open graph and each repair.
// Walk the actual legs too. A matching total alone cannot prove connectivity.
function verifyRoutes({ places, roads, links, paths }) {
  const towns = Object.keys(places);
  const pairs = towns.length * (towns.length - 1);
  assert.equal(pairs, 56);
  assert.equal(roads.length, 11);
  assert.equal(Object.keys(links).length, pairs * (roads.length + 1));
  let longer = 0, extra = 0;
  for (let closed = -1; closed < roads.length; closed++) {
    const table = {};
    for (const a of towns) table[a] = Object.fromEntries(towns.map(b => [b, a === b ? 0 : Infinity]));
    roads.forEach(([, a, b, m], i) => {
      if (i !== closed) table[a][b] = table[b][a] = m;
    });
    for (const k of towns) for (const a of towns) for (const b of towns)
      table[a][b] = Math.min(table[a][b], table[a][k] + table[k][b]);
    for (const a of towns) for (const b of towns) {
      if (a === b) continue;
      const key = [a, b, closed].join('/');
      const [distance, legs] = links[key];
      assert(Math.abs(distance - table[a][b]) < tolerance, key);
      let town = a, metres = 0;
      for (const leg of legs) {
        const i = Number(leg.split('/')[1]);
        assert(paths[leg] && i !== closed, leg);
        const [, start, end, m] = roads[i];
        const back = leg.endsWith('/back');
        assert.equal(town, back ? end : start, leg);
        town = back ? start : end;
        metres += m;
      }
      assert.equal(town, b, key);
      assert(Math.abs(metres - distance) < tolerance, key);
      const delta = distance - links[[a, b, -1].join('/')][0];
      extra = Math.max(extra, delta);
      if (delta > tolerance) longer++;
    }
  }
  // The template describes this particular map revision.
  assert.equal(longer, 100);
  assert.equal(extra.toFixed(1), '2498.4');
  console.log('PASS', Object.keys(links).length, 'routes,', longer, 'longer, largest detour', extra.toFixed(1), 'metres');
}

function verifyDays({ span, samples, people, step, paths }) {
  assert.deepEqual(span, [-1128, -1752, 2256, 2472]);
  assert.equal(step, 5);
  assert.equal(samples.length, (days * minutesPerDay - first) / step);
  const [x, z, width, height] = span;
  const residents = Object.keys(people);
  assert.equal(residents.length, 17);
  const maxStep = coachSpeed * step + 0.3; // 1 real second per minute, rounded XZ
  for (const [i, [t,,, cast]] of samples.entries()) {
    assert.equal(t, first + i * step);
    for (const name of residents) {
      const row = cast[name];
      assert(paths[row[3]] && row[6] >= 0, name);
      assert(row[0] >= x && row[0] <= x + width && row[1] >= z && row[1] <= z + height);
      if (i === 0) continue;
      const before = samples[i - 1][3][name];
      for (const entry of [7, 8]) assert([0, 1].includes(row[entry] - before[entry]), name);
      assert(Math.hypot(row[0] - before[0], row[1] - before[1]) <= maxStep, name + ' at ' + t);
    }
  }
  // The navigation shortcuts point into this recording. Fail visibly if
  // one of the illustrated events has moved to a different time.
  const at = (day, h, m = 0) => samples[((day - 1) * minutesPerDay + h * 60 + m - first) / step][3];
  assert.equal(at(4, 16).ena[3], 'link/3/back');
  assert.equal(at(5, 9).ena[9], 4);
  assert.equal(at(1, 10).bryn[2], 'wait');
  assert.equal(at(2, 7, 45).bryn[9], 3);
  assert.equal(at(2, 0, 5).tess[3], 'link/4');
  assert(at(1, 16).lark[11] && at(1, 16).elsie[11]);
  assert.equal(at(1, 14, 20).nima[3], 'link/8/back');
  assert.equal(at(5, 11).nima[3], 'link/9');
  assert.equal(at(5, 16).nima[3], 'link/5');
  assert.equal(at(5, 23).nima[2], 'lodging');
  assert.equal(at(5, 23).nima[7], at(5, 9).nima[7]);
  const traffic = new Set();
  for (const [,,, cast] of samples) {
    for (const row of Object.values(cast)) {
      if (row[2] === 'out' || row[2] === 'return') {
        const leg = /^link\/(\d+)(?:\/back)?$/.exec(row[3]);
        if (leg) traffic.add(Number(leg[1]));
      }
    }
  }
  assert.deepEqual([...traffic].sort((a,b) => a-b), Array.from({length:11}, (_,i) => i));
  console.log('PASS all eleven links carry an authored walker in the five-day recording');
  assert.equal(at(1, 18, 5).rue[5], 'coach');
  assert.equal(at(5, 18, 20).rue[5], 'saving');
  console.log('PASS', samples.length, 'samples of', residents.length, 'residents, five days and ten event shortcuts');
}

try {
  const result = spawnSync(godot, ['--headless', '--path', project, '--scene',
    'res://tools/starfall/living_atlas/record.tscn', '--fixed-fps', '60', '--quit-after', '120'],
    { cwd: project, env: testEnvironment(profile), timeout: 300_000, encoding: 'utf8' });
  if (result.error) throw result.error;
  if (result.status !== 0 || !result.stdout.includes('Godot Engine v4.7.2.') ||
      !result.stdout.includes('SURVEY ') || /ERROR:/.test(result.stdout + result.stderr))
    throw Error(result.stdout + result.stderr);
  console.log(result.stdout.trim());
  const folder = join(profile, 'Godot/app_userdata/Oracle Inc');
  const data = JSON.parse(readFileSync(join(folder, 'survey.json'), 'utf8'));
  verifyRoutes(data);
  verifyDays(data);
  const chart = readFileSync(join(folder, 'survey.png')).toString('base64');
  const html = readFileSync(join(import.meta.dirname, 'atlas.html'), 'utf8')
    .replace('__CHART__', () => chart)
    .replace('__RECORDING__', () => JSON.stringify(data).replaceAll('<', '\\u003c'));
  writeFileSync(output, html, { flag: 'wx' });
  console.log('PASS wrote', output);
} finally {
  if (dirname(realpathSync(profile)) === temp && realpathSync(profile) === profile)
    rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
}
