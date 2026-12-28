// Compare the committed game with Highroads, or run --oak for matched
// populations on both sides of the regional building work. Both modes use
// isolated archives, four host bodies and no open socket.
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, realpathSync, rmSync } from 'node:fs';
import { cpus, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { stripVTControlCharacters } from 'node:util';
import { godot, testEnvironment } from '../astra/test-profile.mjs';

const root = resolve(import.meta.dirname, '../..');
const matched = process.argv[2] === '--oak';
if (process.argv.length !== (matched ? 3 : 2)) throw Error('Use measure_living.mjs [--oak]');
const base = matched ? '65107f113aa3d5a285961c6191c288f1304321ca' : 'e5b1da907306b801770ab171b4714d9c6bc033d6';
const temp = realpathSync(tmpdir());
const scratch = mkdtempSync(join(temp, 'StarfallChecks-scale-'));
const trials = [
  ['base', 0, 512, 1024],
  [512, 1024, 0, 'base'],
  [1024, 'base', 512, 0],
];
const paired = [[0,512,1024],[512,1024,0],[1024,512,0],[0,1024,512]];
function run(cmd,args,cwd,profile) {
  const result = spawnSync(cmd,args, { cwd, encoding: 'utf8', windowsHide: true,
    env: profile ? testEnvironment(profile) : process.env, timeout: 300_000 });
  if (result.error) throw result.error;
  const text = stripVTControlCharacters(result.stdout+'\n'+result.stderr);
  if (result.status !== 0 || /\bERROR:|^FAIL /m.test(text)) throw Error(text.slice(0,4000));
  return text;
}
function tree(name,sha) {
  const dir = join(scratch,name);
  mkdirSync(dir);
  const archive = dir+'.tar';
  run('git',['archive','--format=tar','-o',archive,sha,'room_3d','autoload','data','tools/astra',
    'tools/starfall','project.godot','default_bus_layout.tres','export_presets.cfg'],root);
  run('tar',['-xf',archive],dir);
  return dir;
}
function launch(dir,args) {
  const profile = mkdtempSync(join(scratch,'StarfallChecks-run-'));
  return run(godot,['--headless','--path',dir,...args],dir,profile);
}
try {
  const sha = run('git',['rev-parse','HEAD'],root).trim();
  const current = tree('current',sha);
  const original = tree('base',base);
  for (const ext of ['gd','tscn']) {
    const file = 'room_3d/life_scale_check.'+ext;
    copyFileSync(join(current,file),join(original,file));
  }
  console.log(JSON.stringify({base,sha,cpu:cpus()[0].model,godot:launch(current,['--version']).trim()}));
  for (const directory of [current,original]) launch(directory,['--import']);
  function take(dir,round,test) {
    const reference = test === 'base';
    const args = reference ? ['--reference'] : ['--population',String(test)];
    if (matched) args.push('--footprint');
    const log = launch(dir, ['--fixed-fps','60','--scene',
      'res://room_3d/life_scale_check.tscn','--quit-after','2600','--',...args]);
    if (!log.includes('LIFE SCALE failures: 0')) throw Error(log.slice(-4000));
    const read = label => JSON.parse(log.match(new RegExp('^'+label+' (.+)$','m'))[1]);
    const sample = {round,...read('SCALE'),followUp:reference ? null : read('DISTANT')};
    if (matched) {
      sample.revision = dir === original ? base : sha;
      sample.views = read('VIEWS');
    }
    console.log(JSON.stringify(sample));
    return sample;
  }
  if (matched) {
    // Match the gameplay results, active set and player payload. The
    // geometry, idle nodes, memory and time are measured independently.
    function work(s) {
      return JSON.stringify([s.population,s.scene_bodies_start,s.scene_bodies_end,s.work,
        s.active_mean,s.active_peak,s.drawn_mean,s.awake_ids,s.peak_due,s.followUp.detail,
        s.followUp.dispatches,s.followUp.events,s.followUp.searches,s.views.traveller_bytes,
        s.views.meal_bytes]);
    }
    for (const [i,order] of paired.entries()) {
      for (const size of order) {
        const dirs = (i===1 || i===2) ? [current,original] : [original,current];
        const [a,b] = dirs.map(dir=>take(dir,i+1,size));
        if (work(a)!==work(b)) throw Error('Different simulation or road payload, extra '+size);
      }
    }
  } else {
    for (const [i,order] of trials.entries()) {
      for (const test of order) take(test==='base' ? original : current,i+1,test);
    }
  }
} finally {
  if (dirname(realpathSync(scratch)) === temp) rmSync(scratch,{ recursive:true, force:true, maxRetries:5 });
}
