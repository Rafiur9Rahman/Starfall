// Private client to the pinned Vollkorn Godot MCP server. No original project
// path or normal save profile is passed to run_interactive.
import { spawn } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import { lstatSync, cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:net';
import { homedir, tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import { createInterface } from 'node:readline';
import { setTimeout as sleep } from 'node:timers/promises';

export const upstream = join(homedir(), 'AppData/Local/OracleIncTools/godot-mcp');
const root = join(import.meta.dirname, '../..');
const engine = join(homedir(), 'Desktop/Godot_v4.7.2-stable_win64.exe');
const scratch = realpathSync(tmpdir());
const prefix = 'Starfall-MCP-';
const port = 9876; // Pinned upstream receiver
const timeout = 12500;
const scene = 'res://room_3d/room.tscn';

function prepare(stage) {
  // Starfall's runtime uses procedural geometry, system fonts and a baked road mask.
  for (const name of ['room_3d','autoload','data/theme']) {
    const src = join(root,name);
    cpSync(src,join(stage,name),{recursive:true,filter: file => !lstatSync(file).isSymbolicLink()});
  }
  cpSync(join(import.meta.dirname,'probe.gd'), join(stage,'probe.gd'));
  const original = readFileSync(join(root,'project.godot'),'utf8');
  // Use the temporary project name under its own APPDATA. Skip the window
  // icon so a playtest doesn't depend on the editor's imported texture cache.
  const config = original.replace('[autoload]','[autoload]\nOracleProbe="*res://probe.gd"')
    .replace('config/name="Starfall"', 'config/name="'+basename(stage)+'"')
    .replace(/^config\/(?:icon|use_custom_user_dir|custom_user_dir_name)=.*\r?\n/gm,'');
  if (!config.includes('OracleProbe=') || !config.includes('config/name="'+basename(stage)+'"')
      || config.includes('config/use_custom_user_dir') || config.includes('config/custom_user_dir_name'))
    throw Error('Review the new project layout before playtesting.');
  writeFileSync(join(stage,'project.godot'),config);
}

export class Session {
  serial = 0;
  lastError = '';
  async start(area) {
    for (const part of ['tcp-client.js','scripts/input_receiver.gd']) {
      if (!readFileSync(join(upstream,'build',part),'utf8').includes('ORACLE_MCP_SESSION'))
        throw Error('Run node tools/astra/secure-mcp.mjs after rebuilding Godot MCP.');
    }
    const test = createServer();
    test.listen(port,'127.0.0.1');
    await once(test,'listening');
    test.close();
    this.stage = mkdtempSync(join(scratch,prefix));
    prepare(this.stage);
    const profile = join(this.stage,'.profile');
    mkdirSync(profile);
    this.shot = join(this.stage,'frame.png');
    const env = {...process.env, APPDATA:profile, GODOT_PATH:engine,
      ORACLE_MCP_SESSION:randomBytes(32).toString('hex'), ORACLE_MCP_SCREEN:this.shot,
      ORACLE_MCP_START:area, MCP_TOOLSETS:'interactive,process'};
    this.proc = spawn(process.execPath,[join(upstream,'build/index.js')],{
      cwd:this.stage, env, windowsHide:true, stdio:'pipe'
    });
    this.proc.stderr.on('data', b=>{ this.lastError=(this.lastError+b).slice(-500); });
    this.proc.once('error', e=>this.pending?.reject(e));
    this.proc.once('exit', ()=>this.pending?.reject(Error('Godot MCP closed. '+this.lastError)));
    createInterface({input:this.proc.stdout}).on('line',line=>{
      try {
        const {id,result,error} = JSON.parse(line);
        if (id !== this.pending?.id) return;
        if (error) this.pending.reject(Error(error.message));
        else this.pending.resolve(result);
      } catch (e) { this.pending?.reject(e); }
    });
    await this.rpc('initialize',{protocolVersion:'2025-06-18',capabilities:{},clientInfo:{name:'oracle',version:'1'}});
    this.proc.stdin.write(JSON.stringify({jsonrpc:'2.0',method:'notifications/initialized'})+'\n');
    const {tools} = await this.rpc('tools/list',{});
    for (const name of ['run_interactive','send_joypad_motion','send_joypad_button','evaluate_expression','stop_project'])
      if (!tools.some(t=>t.name===name)) throw Error('Missing MCP tool '+name);
    await this.tool('run_interactive',{projectPath:this.stage,scene});
    const log = join(profile,'Godot/app_userdata',basename(this.stage),'logs/godot.log');
    for (let i=0; i<40; i++) {
      const trace = existsSync(log) ? readFileSync(log,'utf8') : '';
      if (/SCRIPT ERROR|Failed to listen/.test(trace)) throw Error(trace.slice(-850));
      if (trace.includes('Listening on 127.0.0.1')) return;
      await sleep(100);
    }
    throw Error('Isolated Godot log or receiver missing. '+this.lastError);
  }

  async rpc(method,params) {
    const id = ++this.serial;
    let timer;
    try {
      return await new Promise((resolve,reject)=>{
        this.pending={id,resolve,reject};
        timer=setTimeout(()=>reject(Error(method+' timed out. '+this.lastError)),timeout);
        this.proc.stdin.write(JSON.stringify({jsonrpc:'2.0',id,method,params})+'\n');
      });
    } finally { clearTimeout(timer); this.pending=null; }
  }

  async tool(name,args={}) {
    const response = await this.rpc('tools/call',{name,arguments:args});
    const text = response.content[0].text;
    if (response.isError) throw Error(name+': '+text.slice(0,420));
    if (!text.startsWith('{')) return text;
    const data = JSON.parse(text);
    if (data.error) throw Error(name+': '+data.error);
    return data;
  }

  async read() {
    const {result} = await this.tool('evaluate_expression',{expression:'OracleProbe.sample()'});
    if (result?.scene !== 'Starfall') throw Error('Unexpected playtest scene: '+JSON.stringify(result)?.slice(0,140));
    return result;
  }

  async close() {
    if (this.proc && this.proc.exitCode===null) {
      try { await this.tool('stop_project'); }
      catch (e) { this.lastError=e.message; }
      this.proc.stdin.end();
      if (this.proc.exitCode===null) {
        const timer = setTimeout(()=>this.proc.kill(),1500);
        await once(this.proc,'exit');
        clearTimeout(timer);
      }
    }
    const dir = this.stage;
    if (dir && existsSync(dir) && dirname(realpathSync(dir))===scratch && basename(dir).startsWith(prefix)
        && realpathSync(dir)===dir) rmSync(dir,{recursive:true,force:true,maxRetries:4});
  }
}
