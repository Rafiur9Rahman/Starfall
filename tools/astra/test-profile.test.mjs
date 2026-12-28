// node --test tools/astra/test-profile.test.mjs
import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { partyCheckpoint } from './test-profile.mjs';

const build = 'Starfall Halls and Watch playtest';
const file = 'starfall_coop.json';

function profiles(t) {
  const dir = mkdtempSync(join(tmpdir(), 'starfall-party-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const host = join(dir, 'host');
  function write(name, leaf = file, role = 'host') {
    const path = join(dir, role, 'Godot/app_userdata', name);
    mkdirSync(path, { recursive: true });
    const result = join(path, leaf);
    writeFileSync(result, '{}');
    return result;
  }
  return { host, write };
}

test('the pack can find its host when the playtest name changes', t => {
  const { host, write } = profiles(t);
  write('Starfall Oak and Road playtest', file, 'guest');
  write('Starfall Welcome playtest', file + '.bak');
  write('Starfall', file);
  const actual = write(build);
  assert.equal(partyCheckpoint(host, true), actual);
  assert.throws(() => partyCheckpoint(host, false), /found 0/);
});

test('a source run keeps its own checkpoint', t => {
  const { host, write } = profiles(t);
  write(build);
  const actual = write('Oracle Inc');
  assert.equal(partyCheckpoint(host, false), actual);
  assert.throws(() => partyCheckpoint(host, true), /found 2/);
});

test('the pack requires exactly one regular cooperative save', t => {
  const { host, write } = profiles(t);
  write(build, 'starfall_solo.json');
  assert.throws(() => partyCheckpoint(host, true), /found 0/);
  const previous = write('Starfall Oak and Road playtest');
  assert.equal(partyCheckpoint(host, true), previous);
  write(build);
  assert.throws(() => partyCheckpoint(host, true), /found 2/);
});
