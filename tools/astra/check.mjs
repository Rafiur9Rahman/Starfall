// Starfall headless checks. By default run the room and town suites.
import { spawnSync } from 'node:child_process';
import { stripVTControlCharacters } from 'node:util';
import { mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { godot, testEnvironment } from './test-profile.mjs';

const root = resolve(import.meta.dirname, '../..');
const fps = 60, cameraFps = 120, frameLimit = 12000, timeoutMs = 300_000, detailLimit = 8;
const suites = {
  room: ['room_3d/check', 'AUDIT failures: 0'],
  lodge: ['room_3d/lodge_check', 'LODGE failures: 0'],
  sight: ['room_3d/sight_check', 'SIGHT failures: 0'],
  camera: ['room_3d/camera_check', 'CAMERA failures: 0'],
  doors: ['room_3d/portal_check', 'PORTALS failures: 0'],
  walks: ['room_3d/front_walk_check', 'WALKS failures: 0'],
  hearth: ['room_3d/hearth_check', 'HEARTH failures: 0'],
  atlas: ['room_3d/atlas_check', 'ATLAS failures: 0'],
  postings: ['room_3d/postings_check', 'POSTINGS failures: 0'],
  needs: ['room_3d/needs_check', 'NEEDS failures: 0'],
  dining: ['room_3d/dining_check', 'DINING failures: 0'],
  homes: ['room_3d/home_check', 'HOMES failures: 0'],
  shifts: ['room_3d/shifts_check', 'SHIFTS failures: 0'],
  farm: ['room_3d/farm_check', 'FARM failures: 0'],
  garden: ['room_3d/garden_check', 'GARDEN failures: 0'],
  supper: ['room_3d/supper_check', 'SUPPER failures: 0'],
  stable: ['room_3d/stable_check', 'STABLE failures: 0'],
  ward: ['room_3d/ward_check', 'WARD failures: 0'],
  museum: ['room_3d/museum_check', 'MUSEUM failures: 0'],
  water: ['room_3d/water_check', 'WATER failures: 0'],
  apron: ['room_3d/apron_check', 'APRON failures: 0'],
  artisan: ['room_3d/town_check', 'TOWN failures: 0', '--artisan'],
  town: ['room_3d/town_check', 'TOWN failures: 0'],
  clock: ['room_3d/world_time_check', 'WORLD TIME failures: 0'],
  saves: ['room_3d/party_save_check', 'PARTY SAVE failures: 0'],
  week: ['room_3d/week_check', 'WEEK failures: 0'],
  economy: ['room_3d/economy_check', 'ECONOMY failures: 0'],
  coach: ['room_3d/mail_coach_check', 'MAIL COACH failures: 0'],
  companions: ['room_3d/companions_check', 'COMPANIONS failures: 0'],
  book: ['room_3d/road_book_check', 'ROAD BOOK failures: 0'],
  ledger: ['room_3d/ledger_check', 'LEDGER failures: 0'],
  relay: ['room_3d/relay_check', 'RELAY failures: 0'],
  traffic: ['room_3d/traffic_check', 'TRAFFIC failures: 0'],
  scale: ['room_3d/life_scale_check', 'LIFE SCALE failures: 0'],
  keeper: ['room_3d/keeper_check', 'KEEPER failures: 0'],
  watch: ['room_3d/watch_check', 'WATCH failures: 0'],
  residents: ['room_3d/regional_lives_check', 'REGIONAL LIVES failures: 0'],
  living: ['room_3d/living_check', 'LIVING failures: 0'],
  highroads: ['room_3d/highroad_check', 'HIGHROADS failures: 0'],
  suncrest: ['room_3d/suncrest_check', 'SUNCREST failures: 0'],
  combat: ['room_3d/combat_check', 'COMBAT failures: 0'],
  wild: ['room_3d/wild_check', 'WILD failures: 0'],
  habitat: ['room_3d/habitat_check', 'HABITAT failures: 0'],
  journey: ['room_3d/journey_check', 'JOURNEY failures: 0'],
  slots: ['room_3d/slots_check', 'SLOTS failures: 0'],
  character: ['room_3d/character_check', 'CHARACTER failures: 0'],
  bag: ['room_3d/bag_check', 'BAG failures: 0'],
  evening: ['room_3d/first_evening_check', 'EVENING failures: 0'],
  routes: ['room_3d/town_check', 'TOWN failures: 0', '--evening-walk'],
  scenery: ['room_3d/scenery_bench', 'SCENERY failures: 0'],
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
  const [scene, marker, route] = suites[name];
  const result = spawnSync(godot, [
    '--headless', '--path', root, '--fixed-fps', String(name === 'camera' ? cameraFps : fps),
    '--scene', `res://${scene}.tscn`, '--quit-after', String(name === 'suncrest' ? 62000 : ['stable','town'].includes(name) ? 21000 : frameLimit),
    ...(resume ? ['--', '--resume'] : route ? ['--', route] : []),
  ], { env: testEnvironment(profile), windowsHide: true, timeout: name === 'suncrest' ? 600_000 : timeoutMs, encoding: 'utf8' });
  if (result.error) throw result.error;
  const lines = stripVTControlCharacters(result.stdout + '\n' + result.stderr).split(/\r?\n/).filter(Boolean);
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
    if (['bag','evening','slots','week','suncrest','combat','wild'].includes(name)) count += launch(name, profile, true);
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
