// Keep Godot's custom user:// (including the visitor key) inside the
// runner's own directory. Linux ignores APPDATA and prefers XDG_DATA_HOME.
import { existsSync, lstatSync, readdirSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

export const godot = process.env.GODOT_BIN || (process.platform === 'win32'
  ? join(homedir(), 'Desktop/Godot_v4.7.2-stable_win64_console.exe') : 'godot');

export function testEnvironment(profile) {
  if (process.platform === 'win32') return { ...process.env, APPDATA: profile, LOCALAPPDATA: profile };
  if (process.platform !== 'linux') throw Error('Isolated Godot checks support Linux and Windows.');
  return {
    ...process.env, HOME: profile, APPDATA: profile, XDG_DATA_HOME: profile,
    XDG_CONFIG_HOME: join(profile, 'config'), XDG_CACHE_HOME: join(profile, 'cache'),
    XDG_STATE_HOME: join(profile, 'state'),
  };
}

// Search only this test host's temporary data. The harness can run older
// scenarios against a new pack, so its profile comes from the game it ran.
export function partyCheckpoint(hostProfile, packed) {
  const root = join(hostProfile, 'Godot/app_userdata');
  const files = [];
  for (const folder of readdirSync(root, { withFileTypes: true })) {
    if (!folder.isDirectory()) continue;
    const playtest = packed && (folder.name === 'Starfall Armoury 01' || /^Starfall .+ playtest$/.test(folder.name));
    if (folder.name !== 'Oracle Inc' && !playtest) continue;
    const path = join(root, folder.name, 'starfall_coop.json');
    if (existsSync(path) && lstatSync(path).isFile()) files.push(path);
  }
  if (files.length !== 1) throw Error('Expected one isolated host checkpoint, found ' + files.length);
  return files[0];
}
