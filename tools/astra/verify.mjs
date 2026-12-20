// Check the actual project registration, MCP handshake, offline docs,
// an isolated save and a real controller route. Run from a trusted checkout.
import { execFileSync, spawn } from 'node:child_process';
import { once } from 'node:events';
import { realpathSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';

const root = resolve(import.meta.dirname, '../..');
const server = join(import.meta.dirname, 'server.mjs');
const names = ['godot_checks', 'godot_playtest', 'godot_reference'];
const full = process.argv[2] === '--all';

function check(ok, message) {
  if (!ok) throw Error(message);
}
function registration() {
  const args = ['mcp', 'get', 'oracle_godot', '--json'];
  const config = JSON.parse(execFileSync('codex', args, {cwd:root, encoding:'utf8',
    stdio:['ignore','pipe','pipe'], windowsHide:true, timeout:20000}));
  const {cwd, command, args:argv} = config.transport;
  check(config.enabled && names.every(name => config.enabled_tools?.includes(name)),
    'Check the three oracle_godot tools in the trusted project config.');
  check(realpathSync(cwd) === realpathSync(root) && realpathSync(command) === realpathSync(process.execPath) &&
    argv.length === 1 && realpathSync(argv[0]) === realpathSync(server),
    'Codex is pointing to a different project, server or Node installation.');
  check(config.tool_timeout_sec >= 480, 'Set tool_timeout_sec to at least 480 for full checks.');
  console.log('PASS Codex registration in ' + cwd);
  return config.tool_timeout_sec * 1000;
}

async function verify() {
  check(process.argv.length === 2 || (full && process.argv.length === 3), 'Usage: node tools/astra/verify.mjs [--all]');
  const timeout = registration();
  // Launch just this file. Never evaluate a command taken from a config file.
  const child = spawn(process.execPath, [server], {cwd:root, windowsHide:true, stdio:['pipe','pipe','inherit']});
  const lines = createInterface({input:child.stdout})[Symbol.asyncIterator]();
  let serial = 0;
  const write = (method,params,id) => child.stdin.write(JSON.stringify({jsonrpc:'2.0',method,params,id})+'\n');
  async function request(method,params = {}) {
    const id = ++serial;
    const timer = setTimeout(() => child.stdin.end(), timeout);
    try {
      write(method,params,id);
      for (;;) {
        const {done,value} = await lines.next();
        check(!done,'MCP closed during '+method+'. Check the server and tool timeout.');
        const response = JSON.parse(value);
        if (response.id !== id) continue;
        if (response.error) throw Error(response.error.message);
        return response.result;
      }
    } finally { clearTimeout(timer); }
  }
  async function run(name, args, expected) {
    const res = await request('tools/call', {name, arguments:args});
    const text = res.content.find(item => item.type === 'text')?.text ?? '';
    check(!res.isError && expected.test(text), name + ' failed. ' + text.slice(0,1000));
    console.log(name + '  ' + text.split('\n')[0]);
  }
  try {
    const info = await request('initialize', {protocolVersion:'2025-06-18', capabilities:{},
      clientInfo:{name:'starfall-verify',version:'1.0'}});
    check(info.serverInfo.name === 'oracle-godot', 'Unexpected MCP server.');
    write('notifications/initialized',{});
    const {tools} = await request('tools/list');
    check(tools.length === names.length && names.every(name => tools.some(t => t.name === name)),
      'Unexpected MCP tool list.');
    await run('godot_reference', {query:'Input.get_vector'}, /Input\.get_vector/);
    await run('godot_checks', {scope:full?'all':'week'}, full?/^PASS room .*scenery /:/^PASS week /);
    await run('godot_playtest', {route:'controller'}, /^PASS input controller/);
  } finally {
    const closed = once(child, 'close');
    child.stdin.end();
    const [code] = await closed;
    check(code === 0, 'MCP closed abnormally.');
  }
}
verify().catch(err => {
  process.exitCode = 1;
  console.error('FAIL', err.message);
  console.error('See tools/astra/README.md. Open Codex in the trusted Starfall folder.');
});
