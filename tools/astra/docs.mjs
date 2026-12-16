// One class or member from this project's Godot build. No network or project import.
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { join } from 'node:path';

const GODOT = join(homedir(), 'Desktop', 'Godot_v4.7.2-stable_win64_console.exe');
const MAX_CHARS = 1000;
const TIMEOUT_MS = 30000;
const USAGE = 'node tools/astra/docs.mjs Class [member]   e.g. Input get_vector, Camera3D.fov, Global JOY_AXIS_RIGHT_X';

function engine(cwd, ...args) {
  return execFileSync(GODOT, args, { cwd, env: { ...process.env, APPDATA: cwd },
    windowsHide: true, encoding: 'utf8', timeout: TIMEOUT_MS }).trim();
}

function reference() {
  const version = engine(tmpdir(), '--version');
  // Codex gives each command a new %TEMP%. Keep the cache in the user's stable temp folder.
  const dir = join(homedir(), 'AppData/Local/Temp/OracleInc-Godot-API', version);
  const read = () => JSON.parse(readFileSync(join(dir, 'extension_api.json'), 'utf8'));
  try {
    return read();
  } catch (err) {
    if (err.code !== 'ENOENT' && !(err instanceof SyntaxError)) throw err;
    mkdirSync(dir, { recursive: true });
    engine(dir, '--headless', '--dump-extension-api-with-docs');
    return read();
  }
}

function members(cls) {
  const kinds = ['properties', 'members', 'methods', 'signals', 'constants', 'enums'];
  const rows = kinds.flatMap(kind => (cls[kind] ?? []).map(item => ({ kind, ...item })));
  return rows.concat((cls.enums ?? []).flatMap(group => group.values));
}

function signature(item) {
  if (item.values) return item.name + ' = ' + item.values.map(v => v.name).join(', ');
  if ('value' in item) return item.name + ' = ' + item.value;
  if (item.type) return item.name + ': ' + item.type;
  const args = (item.arguments ?? []).map(a =>
    a.name + ': ' + a.type + (a.default_value === undefined ? '' : ' = ' + a.default_value));
  if (item.is_vararg) args.push('...');
  const result = item.kind === 'signals' ? ' [signal]' : ' -> ' + (item.return_type ?? item.return_value?.type ?? 'void');
  return item.name + '(' + args.join(', ') + ')' + result;
}

function lookup(name, member) {
  const api = reference();
  const classes = [...api.classes, ...api.builtin_classes, {
    name: 'Global', methods: api.utility_functions, enums: api.global_enums, constants: api.global_constants
  }];
  const find = key => classes.find(c => c.name.toLowerCase() === key.toLowerCase());
  const cls = find(name);
  if (!cls) throw Error('Unknown Godot class ' + name);
  const title = api.header.version_full_name + ' | ' + cls.name;
  if (!member) return title + (cls.inherits ? ' extends ' + cls.inherits : '') +
    '\n' + (cls.brief_description ?? '') + '\n' + members(cls).map(m => m.name).join(', ');
  const query = member.toLowerCase();
  const matches = [];
  for (let c = cls; c; c = c.inherits && find(c.inherits)) {
    for (const item of members(c)) {
      const key = item.name.toLowerCase();
      if (key === query) return api.header.version_full_name + ' | ' + c.name + '.' +
        signature(item) + '\n' + (item.description ?? '').replace(/\s+/g, ' ');
      if (key.includes(query)) matches.push(item.name);
    }
  }
  if (!matches.length) throw Error(title + ' has no member matching ' + member);
  return title + ' matches | ' + matches.join(', ');
}

try {
  const [name, member] = process.argv.slice(2).join('.').split('.');
  const text = !name || name === '--help' ? USAGE : lookup(name, member);
  console.log(text.length > MAX_CHARS ? text.slice(0, MAX_CHARS - 1) + '…' : text);
} catch (err) {
  console.error(err.message.slice(0, MAX_CHARS));
  process.exitCode = 1;
}
