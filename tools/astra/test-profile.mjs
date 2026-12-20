// Keep Godot's custom user:// (including the visitor key) inside the
// runner's own directory. Linux ignores APPDATA and prefers XDG_DATA_HOME.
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
