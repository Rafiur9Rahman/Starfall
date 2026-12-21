// Project-local MCP tools for Starfall 3D. Keep broad editor and file
// operations private. The inner session speaks MCP to the pinned Godot server.
import { createRequire } from 'node:module';
import { execFile } from 'node:child_process';
import { join } from 'node:path';
import { promisify } from 'node:util';
import { upstream } from './session.mjs';
import { play, stop, buttons } from './play.mjs';

const require = createRequire(join(upstream,'package.json'));
const { Server } = require('@modelcontextprotocol/server');
const { serveStdio } = require('@modelcontextprotocol/server/stdio');
const exec = promisify(execFile);
const axis = {type:'number',minimum:-1,maximum:1};
const obj = (properties,required=[])=>({type:'object',properties,required,additionalProperties:false});
const scopes = ['room','lodge','camera','sight','doors','walks','hearth','atlas','postings','needs','dining','shifts','homes','farm','garden','supper','stable','ward','museum','water','apron','artisan','town','clock','saves','character','slots','week','economy','journey','suncrest','highroads','combat','wild','habitat','bag','evening','routes','scenery','both','all'];
const tools = [
  {name:'godot_playtest',description:'Starfall 3D isolated gamepad tests. controller walks, runs and turns, door exits, market runs to square. shop/street start free play. Steps hold sticks (up = ly -1) and buttons for ms then release. Keep open to continue within 75s. Optional final PNG.',
    inputSchema:obj({
      route:{type:'string',enum:['controller','door','market','shop','street','continue','stop']},
      steps:{type:'array',maxItems:16,items:obj({
        ms:{type:'integer',minimum:1,maximum:5000},lx:axis,ly:axis,rx:axis,ry:axis,
        buttons:{type:'array',items:{type:'string',enum:buttons}}
      },['ms'])},
      screenshot:{type:'boolean'},keep_open:{type:'boolean'}
    },['route'])},
  {name:'godot_checks',description:'Run isolated Starfall tests. Default both runs room and town. All runs every registered check, including save relaunches and town streaming. Allow several minutes.',
    inputSchema:obj({scope:{type:'string',enum:scopes}})},
  {name:'godot_reference',description:'Look up one Godot 4.7.2 class or Class.member offline, e.g. Input.get_vector.',
    inputSchema:obj({query:{type:'string',pattern:'^[A-Za-z_][A-Za-z0-9_.]{0,120}$'}},['query']),
    annotations:{readOnlyHint:true,openWorldHint:false}}
];
const respond = (text,isError=false)=>({content:[{type:'text',text}],isError});
let busy=false;

async function call({name,arguments:args={}}) {
  if (busy) return respond('Finish the current request before starting another.',true);
  busy=true;
  try {
    if (name==='godot_playtest') {
      const {text,png,failed}=await play(args);
      const reply=respond(text,failed);
      if (png) reply.content.push({type:'image',mimeType:'image/png',data:png.toString('base64')});
      return reply;
    }
    let argv;
    if (name==='godot_reference' && /^[A-Za-z_][A-Za-z0-9_.]{0,120}$/.test(args.query||''))
      argv=['docs.mjs',args.query];
    else if (name==='godot_checks' && scopes.includes(args.scope??'both'))
      argv=['check.mjs',args.scope??'both'];
    else return respond('Unknown tool or invalid parameters.',true);
    const {stdout}=await exec(process.execPath,argv,{cwd:import.meta.dirname,windowsHide:true});
    return respond(stdout.trim());
  } catch (e) { return respond((e.stderr||e.message).trim().slice(0,1100),true); }
  finally { busy=false; }
}

const handle=serveStdio(()=>{
  const server=new Server({name:'oracle-godot',version:'1.0.0'},{capabilities:{tools:{}}});
  server.setRequestHandler('tools/list',()=>({tools}));
  server.setRequestHandler('tools/call',req=>call(req.params));
  return server;
},{onerror:e=>console.error(e.message)});
async function close() {
  await stop();
  await handle.close();
}
process.stdin.once('end',close);
process.once('SIGINT',close);
process.once('SIGTERM',close);
