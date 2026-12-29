// Compare the committed game with Highroads, or run --oak for matched
// populations on both sides of the regional building work. Both modes use
// isolated archives, four host bodies and no open socket.
import { compare, oak } from './measure_pair.mjs';

const matched = process.argv[2] === '--oak';
if (process.argv.length !== (matched ? 3 : 2)) throw Error('Use measure_living.mjs [--oak]');
const base = matched ? oak : 'e5b1da907306b801770ab171b4714d9c6bc033d6';
const trials = [
  ['base', 0, 512, 1024],
  [512, 1024, 0, 'base'],
  [1024, 'base', 512, 0],
];
const paired = [[0,512,1024],[512,1024,0],[1024,512,0],[0,1024,512]];
const scenes = ['room_3d/life_scale_check.gd','room_3d/life_scale_check.tscn'];
compare(base,scenes,({current,original,sha,launch}) => {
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
        s.bytes,s.followUp.records,s.followUp.dispatches,s.followUp.events,s.followUp.probes,
        s.views.traveller_bytes,s.views.meal_bytes]);
    }
    const forwardJunctions = ['Starfall','Mossbell'];
    for (const [i,order] of paired.entries()) {
      for (const size of order) {
        const dirs = (i===1 || i===2) ? [current,original] : [original,current];
        const [a,b] = dirs.map(dir=>take(dir,i+1,size));
        // In the later clock-only sample, some synthetic travellers finish
        // a break facing back along their incoming road. Halls caches one
        // way forward per junction (Starfall and Mossbell), shared by the
        // entire population. Neither game should search in the frame sample.
        for (const s of [a,b]) {
          const later = size > 0 && s.revision === sha ? forwardJunctions.length : 0;
          if (s.work.searches !== 0 || s.followUp.searches !== later)
            throw Error('Unexpected route searches for '+s.revision+', extra '+size);
        }
        if (work(a)!==work(b)) throw Error('Different simulation or road payload, extra '+size);
      }
    }
  } else {
    for (const [i,order] of trials.entries()) {
      for (const test of order) take(test==='base' ? original : current,i+1,test);
    }
  }
});
