// After building the pinned Vollkorn release, restrict its local input receiver.
// Patch only the generated files. Rebuilding upstream drops these changes.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const base = join(homedir(), 'AppData/Local/OracleIncTools/godot-mcp');
const revision = '632530638448ea3e79394fbf74e9a5c92c4b67e5';
if (execFileSync('git', ['rev-parse', 'HEAD'], {cwd:base, encoding:'utf8'}).trim() !== revision)
  throw Error('Recheck the receiver guard before changing the pinned revision.');
const client = join(base, 'build/tcp-client.js');
const receiver = join(base, 'build/scripts/input_receiver.gd');
function patch(file, anchor, replacement) {
  const source = readFileSync(file, 'utf8');
  if (source.includes(replacement)) return source;
  if (source.split(anchor).length !== 2) throw Error('Unexpected build in ' + file);
  return source.replace(anchor, replacement);
}
const clientCode = patch(client, 'JSON.stringify(command)',
  'JSON.stringify({...command, oracle_session: process.env.ORACLE_MCP_SESSION})');
const guard = String.raw`var secret := OS.get_environment("ORACLE_MCP_SESSION")
	if secret.is_empty() or data.get("oracle_session", "") != secret:
		_send_response({"error": "Wrong playtest session"})
		return
	var cmd_type: String = data.get("type", "input")
	if cmd_type not in ["send_joypad_motion","send_joypad_button","get_runtime_errors","screenshot","evaluate_expression","quit"]:
		_send_response({"error": "Disabled in playtests"})
		return
	if cmd_type == "evaluate_expression" and data.get("expression") != "OracleProbe.sample()":
		_send_response({"error": "Only playtest measurements allowed"})
		return
	if cmd_type == "screenshot" and data.get("output_path") != OS.get_environment("ORACLE_MCP_SCREEN"):
		_send_response({"error": "Use the playtest capture path"})
		return`;
const receiverCode = patch(receiver, 'var cmd_type: String = data.get("type", "input")', guard);
writeFileSync(client, clientCode);
writeFileSync(receiver, receiverCode);
console.log('Godot MCP receiver restricted for Oracle Inc. ' + revision.slice(0, 8));
