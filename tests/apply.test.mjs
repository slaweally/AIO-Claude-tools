import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const apply = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'lib', 'apply.mjs');
const run = (dir, ...a) => execFileSync(process.execPath, [apply, '--dir', dir, ...a], { encoding: 'utf8' });
const tmp = () => {
  const d = fs.mkdtempSync(path.join(os.tmpdir(), 'aio-'));
  execFileSync('git', ['init', '-q', d]);
  return d;
};

test('install is idempotent and merges existing settings', () => {
  const d = tmp();
  fs.mkdirSync(path.join(d, '.claude'));
  fs.writeFileSync(path.join(d, '.claude', 'settings.json'), JSON.stringify({ theme: 'dark', enabledPlugins: { 'ponytail@ponytail': false } }));
  run(d);
  const first = fs.readFileSync(path.join(d, '.claude', 'settings.json'), 'utf8');
  const s = JSON.parse(first);
  assert.equal(s.theme, 'dark');
  assert.equal(s.enabledPlugins['ponytail@ponytail'], false, 'user choice is kept');
  assert.equal(s.enabledPlugins['graphify@graphify'], true);
  run(d);
  assert.equal(fs.readFileSync(path.join(d, '.claude', 'settings.json'), 'utf8'), first);
});

test('CLAUDE.md block is added once and keeps user text', () => {
  const d = tmp();
  fs.writeFileSync(path.join(d, 'CLAUDE.md'), '# Mine\n\nKeep me.\n');
  run(d); run(d);
  const t = fs.readFileSync(path.join(d, 'CLAUDE.md'), 'utf8');
  assert.match(t, /Keep me\./);
  assert.equal(t.split('AIO-CLAUDE-TOOLS:START').length - 1, 1);
});

test('--without removes that tool from settings and rules', () => {
  const d = tmp();
  run(d, '--without', 'headroom,humanizer');
  const s = JSON.parse(fs.readFileSync(path.join(d, '.claude', 'settings.json'), 'utf8'));
  assert.ok(!('headroom@headroom-marketplace' in s.enabledPlugins));
  const t = fs.readFileSync(path.join(d, 'CLAUDE.md'), 'utf8');
  assert.doesNotMatch(t, /Humanizer/);
  assert.match(t, /Graphify/);
});

test('uninstall restores the project', () => {
  const d = tmp();
  fs.writeFileSync(path.join(d, 'CLAUDE.md'), 'Keep me.\n');
  run(d); run(d, '--uninstall');
  assert.equal(fs.readFileSync(path.join(d, 'CLAUDE.md'), 'utf8'), 'Keep me.\n');
  assert.ok(!fs.existsSync(path.join(d, '.claude', 'settings.json')));
  assert.doesNotMatch(fs.readFileSync(path.join(d, '.git', 'info', 'exclude'), 'utf8'), /AIO-Claude-tools/);
});

test('invalid settings.json is never overwritten', () => {
  const d = tmp();
  fs.mkdirSync(path.join(d, '.claude'));
  const p = path.join(d, '.claude', 'settings.json');
  fs.writeFileSync(p, '{ broken');
  const r = spawnSync(process.execPath, [apply, '--dir', d], { encoding: 'utf8' });
  assert.equal(r.status, 1);
  assert.equal(fs.readFileSync(p, 'utf8'), '{ broken');
});

test('--dry-run writes nothing', () => {
  const d = tmp();
  run(d, '--dry-run');
  assert.ok(!fs.existsSync(path.join(d, '.claude')));
  assert.ok(!fs.existsSync(path.join(d, 'CLAUDE.md')));
});
