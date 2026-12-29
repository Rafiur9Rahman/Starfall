// node tools/starfall/measure_pier.mjs [--full] [--draw] [--trace]
// JSON lines. Run on its own. Six pairs per setting with --full.
// --draw adds a separate matched pair using a real display.
// --trace includes every frame and streamed job for offline analysis.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { compare, oak } from './measure_pair.mjs';

const flags = process.argv.slice(2);
if (flags.some(arg=>!['--full','--draw','--trace'].includes(arg)))
  throw Error('Use measure_pier.mjs [--full] [--draw] [--trace]');
const views = [64,104,220];
const rounds = [
  [[104,64,220],true], [[64,220,104],false], [[220,104,64],false],
  [[220,64,104],true], [[104,64,220],false], [[64,104,220],true],
];
// On this ride the player always heads east. Use the same world bands
// on Oak (without towers) to isolate changes by landmark.
const bands = {eastgate:[90,200], orchard:[350,552], west_light:[680,827], village:[827,Infinity]};
const files = ['controller_oak','controller_pier','pier_bench'].map(name=>'tools/starfall/'+name+'.gd');
function collect(log,profile) {
  const trip = log.match(/^TRIP Tideglass gallop\s+([\d.]+) m\s+([\d.]+) s\s+peak ([\d.]+)\s+still (\d+)/m);
  if (!trip || !log.includes('CONTROLLER START failures: 0')) throw Error(log.slice(-4000));
  const stats = JSON.parse(readFileSync(join(profile,'Godot','app_userdata','Oracle Inc','pier.json'),'utf8'));
  const [metres,seconds,peak,stalled] = trip.slice(1).map(Number);
  return {stats,trip:trip[0],metres,seconds,peak,stalled,log};
}
function timings(rows) {
  if (!rows.length) throw Error('Missed a landmark');
  const sorted = rows.slice().sort((a,b)=>a[0]-b[0]);
  const percentile = fraction=>sorted[Math.floor(fraction*rows.length)][0];
  const [max,east] = sorted.at(-1);
  return {frames:rows.length, p50:percentile(.50),p95:percentile(.95),p99:percentile(.99),
    max, east, over_60hz:rows.filter(r=>r[0]>1e6/60).length,
    over_30hz:rows.filter(r=>r[0]>1e6/30).length};
}
compare(oak,files,({current,original,sha,launch})=>{
  function take(dir,round,metres,display=false) {
    const settings = display ? ['--windowed','--resolution','1280x720','--rendering-method','gl_compatibility',
      '--rendering-driver','opengl3','--audio-driver','Dummy','--disable-render-loop'] : [];
    const detail = views.indexOf(metres);
    const mode = display ? '--draw' : ['--near','--default','--far'][detail];
    const args = [...settings,'--fixed-fps','60','--quit-after','32000',
      '--script','res://tools/starfall/pier_bench.gd','--',mode];
    const run = launch(dir,args,{display,collect});
    const {trace:rows,jobs,draws,frames,lod,before_mem,after_mem} = run.stats;
    const builds = Object.values(jobs).flat();
    if (lod!==detail || rows.length!==frames || draws.length!==(display ? 11 : 0) ||
        rows[0][1]>=1 || rows.at(-1)[1]<=873 || builds.length!==rows.at(-1)[4] ||
        Math.abs(run.seconds-frames/60)>.002 || run.stalled || run.peak<=14)
      throw Error('Incomplete ride at '+metres+' m. '+run.trip);
    const revision = dir===current ? sha : oak;
    const info = {round,revision,view_m:metres,trip:run.trip,frames,before_mem,after_mem,
      max_cells:Math.max(...rows.map(r=>r[2])),max_details:Math.max(...rows.map(r=>r[3])),
      max_nodes:Math.max(...rows.map(r=>r[5])),builds:builds.length,max_job_us:Math.max(...builds)};
    if (display) {
      info.draws = draws;
    } else {
      info.wall_us = {whole:timings(rows)};
      for (const [name,[lo,hi]] of Object.entries(bands))
        info.wall_us[name]=timings(rows.filter(r=>r[1]>=lo && r[1]<hi));
    }
    if (flags.includes('--trace')) Object.assign(info,{trace:rows,jobs,log:run.log});
    console.log(JSON.stringify(info));
    return run.metres;
  }
  function pair(view,round,newFirst,display=false) {
    const dirs = newFirst ? [current,original] : [original,current];
    const [a,b] = dirs.map(dir=>take(dir,round,view,display));
    if (Math.abs(a-b)>1) throw Error('More than a metre difference in paired distance');
  }
  for (const [i,[order,newFirst]] of rounds.entries()) {
    for (const view of order) pair(view,i+1,newFirst);
    if (!flags.includes('--full')) break;
  }
  if (flags.includes('--draw')) pair(104,rounds.length+1,true,true);
});
