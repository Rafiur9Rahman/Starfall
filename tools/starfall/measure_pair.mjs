// Separate committed trees, with the same diagnostic scripts on both.
// Only touch a fresh directory. Every launch gets a separate profile.
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, realpathSync, rmSync } from 'node:fs';
import { cpus, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { stripVTControlCharacters } from 'node:util';
import { godot, testEnvironment } from '../astra/test-profile.mjs';

const root = resolve(import.meta.dirname, '../..');
export const oak = '65107f113aa3d5a285961c6191c288f1304321ca';

function run(cmd,args,cwd,profile) {
  const result = spawnSync(cmd,args, { cwd, encoding: 'utf8', windowsHide: true,
    env: profile ? testEnvironment(profile) : process.env, timeout: 900_000 });
  if (result.error) throw result.error;
  const text = stripVTControlCharacters(result.stdout+'\n'+result.stderr);
  if (result.status !== 0 || /\bERROR:|^FAIL /m.test(text)) throw Error(text.slice(-4000));
  return text;
}

function tree(scratch,name,sha) {
  const dir = join(scratch,name);
  mkdirSync(dir);
  const archive = dir+'.tar';
  run('git',['archive','--format=tar','-o',archive,sha,'room_3d','autoload','data','tools/astra',
    'tools/starfall','project.godot','default_bus_layout.tres','export_presets.cfg'],root);
  run('tar',['-xf',archive],dir);
  return dir;
}

export function compare(base,files,measure) {
  const temp = realpathSync(tmpdir());
  const scratch = mkdtempSync(join(temp,'StarfallChecks-pair-'));
  function launch(dir,args,{display=false,collect=null}={}) {
    const profile = mkdtempSync(join(scratch,'StarfallChecks-run-'));
    const flags = display ? [] : ['--headless'];
    const log = run(godot,[...flags,'--path',dir,...args],dir,profile);
    return collect ? collect(log,profile) : log;
  }
  try {
    const sha = run('git',['rev-parse','HEAD'],root).trim();
    const current = tree(scratch,'current',sha);
    const original = tree(scratch,'base',base);
    for (const file of files) copyFileSync(join(current,file),join(original,file));
    console.log(JSON.stringify({base,sha,cpu:cpus()[0].model,godot:launch(current,['--version']).trim()}));
    for (const directory of [current,original]) launch(directory,['--import']);
    measure({current,original,sha,launch});
  } finally {
    if (dirname(realpathSync(scratch))===temp)
      rmSync(scratch,{ recursive:true, force:true, maxRetries:5 });
  }
}
