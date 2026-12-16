import { readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { setTimeout as sleep } from 'node:timers/promises';
import { Session } from './session.mjs';

const inputs = {lx:'left_x',ly:'left_y',rx:'right_x',ry:'right_y'};
export const buttons = ['a','b','x','y','lb','rb','left_stick','right_stick','dpad_up','dpad_down','dpad_left','dpad_right','start','back'];
const routes = {
  controller:[{ly:-1,ms:540},{ly:-1,buttons:['b'],ms:780},{ms:220},{rx:.55,ms:360}],
  door:[{ly:1,ms:740},{ms:180},{buttons:['a'],ms:680},{ly:-1,ms:1550},{ms:520}],
  market:[{ly:-1,buttons:['b'],ms:4950},{ms:220}],
  street:[], shop:[], continue:[]
};
const maxSteps = 16, maxStepMs = 5000, maxRouteMs = 30000;
const idleMs = 75000;
// Review cues, not assertions about player comfort or exact mesh intersection.
const closeLensFraction = .65, closeWalkerMetres = .70;
let game, expiry;
export async function stop() {
  clearTimeout(expiry);
  const current = game;
  game = undefined;
  await current?.close();
}

function validate(steps) {
  if (!Array.isArray(steps) || steps.length > maxSteps) throw Error('Use at most 16 controller steps.');
  let duration = 0;
  for (const step of steps) {
    if (!step || !Number.isInteger(step.ms) || step.ms<1 || step.ms>maxStepMs)
      throw Error('Set ms to 1–5000 per step.');
    duration += step.ms;
    for (const [key,value] of Object.entries(step)) {
      if (key==='ms') continue;
      if (key==='buttons' && Array.isArray(value) && value.every(b=>buttons.includes(b))) continue;
      if (Object.hasOwn(inputs,key) && Number.isFinite(value) && Math.abs(value)<=1) continue;
      throw Error('Invalid controller field: '+key);
    }
  }
  if (duration>maxRouteMs) throw Error('Use at most 30 seconds per request.');
}

async function drive(before, after) {
  for (const name of buttons) {
    const pressed = !!after.buttons?.includes(name);
    if (pressed !== !!before.buttons?.includes(name))
      await game.tool('send_joypad_button',{button:name,pressed});
  }
  for (const [key,axis] of Object.entries(inputs)) {
    const value = after[key] ?? 0;
    if (value!==(before[key] ?? 0)) await game.tool('send_joypad_motion',{axis,value});
  }
}

function describe(d) {
  const flags = [d.door?'door='+d.door:'', d.seated?'seated':'', d.talk,
    d.npcMin!=null?'npc='+d.npcMin:'', d.hint?.includes('WASD')?'':d.hint?.split('·')[0].trim()];
  return [d.area,d.x+','+d.z,'vMax='+d.peakSpeed,'yaw='+d.yaw,'pitch='+d.pitch,
    'zoom='+d.zoom,'lens='+d.actual+' ['+d.min+'..'+d.max+']',...flags].filter(Boolean).join(' ');
}

function report(route, samples, detailed) {
  const last=samples.at(-1);
  const min=Math.min(...samples.map(s=>s.min));
  const npc=Math.min(...samples.map(s=>s.npcMin??Infinity));
  const review=[];
  if (samples.some(s=>s.min<s.zoom*closeLensFraction)) review.push('camera pull-in');
  if (npc<closeWalkerMetres) review.push('pedestrian proximity');
  const brief=[
    route==='controller' ? 'walk/run '+samples[1].peakSpeed+'/'+samples[2].peakSpeed+' m/s, yaw '+samples[0].yaw+' to '+last.yaw : '',
    route==='door' ? 'A opened, crossed, closed' : '',
    last.area+' ('+last.x+','+last.z+')', 'zoom '+last.zoom+' m, min lens '+min+' m',
    Number.isFinite(npc)?'nearest walker '+npc+' m':''
  ].filter(Boolean).join(' • ');
  return (detailed ? samples.map(describe).join('\n') : brief) +
    (review.length?'\nReview: '+review.join(', '):'');
}

export async function play({route='controller',steps=[],screenshot=false,keep_open=false}={}) {
  if (route==='stop') { await stop(); return {text:'Stopped.'}; }
  if (!Object.hasOwn(routes,route)) throw Error('Unknown route');
  const sequence = routes[route].concat(steps);
  validate(sequence);
  clearTimeout(expiry);
  try {
    if (route==='continue') {
      if (!game) throw Error('No live test. Start shop or street with keep_open.');
    } else {
      await stop();
      game = new Session();
      await game.start(['controller','street','market'].includes(route)?'street':'shop');
    }
    const samples = [await game.read()];
    let held = {};
    for (const step of sequence) {
      await drive(held,step);
      held=step;
      await sleep(step.ms);
      samples.push(await game.read());
    }
    await drive(held,{});
    let png;
    if (screenshot) {
      await game.tool('game_screenshot',{outputPath:game.shot});
      png=readFileSync(game.shot);
    }
    const errors=await game.tool('get_runtime_errors');
    const [initial,walk,run,rest,look]=samples;
    let failure='';
    if (route==='controller') {
      if (walk.x<=initial.x || run.x<=walk.x || run.peakSpeed<=walk.peakSpeed ||
          Math.abs(look.yaw-rest.yaw)<2) failure='Check left stick, B sprint and right stick';
    }
    if (route==='door' && (samples[3].door<.99 || samples[5].area==='Shop' || samples[5].door>0))
      failure='Check A, crossing and automatic closure';
    if (route==='market' && samples[2].area!=='Central Square') failure='Did not reach Central Square';
    if (errors.count) failure+=' Runtime issues: '+JSON.stringify(errors.errors).slice(0,480);
    const summary=report(route,samples,!!failure || !!steps.length || !routes[route].length);
    const status = failure ? 'FAIL '+failure : routes[route].length ? 'PASS input '+route : 'OK '+route;
    if (keep_open) expiry=setTimeout(()=>stop().catch(console.error),idleMs);
    else await stop();
    return {text:status+' • '+samples.at(-1).coins+' Coin'+(keep_open?' • live':'')+'\n'+summary,png,failed:!!failure};
  } catch (err) {
    await stop();
    throw err;
  }
}

if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) {
  try {
    const [route, ...args] = process.argv.slice(2);
    const steps = args.find(s=>s.startsWith('['));
    const result=await play({route,steps:steps?JSON.parse(steps):[],screenshot:args.includes('--shot')});
    console.log(result.text);
    if (result.png) {
      const path=join(tmpdir(),'Oracle-playtest-'+Date.now()+'.png');
      writeFileSync(path,result.png,{flag:'wx'});
      console.log(path);
    }
    if (result.failed) process.exitCode=1;
  } catch (e) { console.error(e.message); process.exitCode=1; }
}
