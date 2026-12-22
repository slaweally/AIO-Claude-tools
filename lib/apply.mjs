#!/usr/bin/env node
// Shared project-config step of AIO-Claude-tools. Used by install.sh and install.ps1.
// Merges plugin entries into .claude/settings.json, adds a marked rules block to CLAUDE.md,
// and (unless --share) keeps the touched files out of git via .git/info/exclude.
// Idempotent: running it twice changes nothing. Never overwrites a file it cannot parse.

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const registry = JSON.parse(fs.readFileSync(path.join(here, 'registry.json'), 'utf8'));
const blockTemplate = fs.readFileSync(path.join(here, 'claude-block.md'), 'utf8');

const opt = { dir: process.cwd(), uninstall: false, dry: false, share: false, without: new Set() };
const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === '--dir') opt.dir = path.resolve(argv[++i]);
  else if (a === '--uninstall') opt.uninstall = true;
  else if (a === '--dry-run') opt.dry = true;
  else if (a === '--share') opt.share = true;
  else if (a === '--without') argv[++i].split(',').filter(Boolean).forEach((x) => opt.without.add(x.trim()));
  else { console.error(`unknown option: ${a}`); process.exit(2); }
}
const known = new Set(registry.tools.map((t) => t.id));
for (const w of opt.without) if (!known.has(w)) { console.error(`unknown tool in --without: ${w} (known: ${[...known].join(', ')})`); process.exit(2); }

const tools = registry.tools.filter((t) => !opt.without.has(t.id));
const selected = new Set(tools.map((t) => t.id));

const START = '<!-- AIO-CLAUDE-TOOLS:START -->';
const END = '<!-- AIO-CLAUDE-TOOLS:END -->';
const X_START = '# >>> AIO-Claude-tools';
const X_END = '# <<< AIO-Claude-tools';

const rel = (p) => path.relative(opt.dir, p) || '.';
const say = (m) => console.log(`${opt.dry ? '[dry-run] ' : ''}${m}`);
const exists = (p) => fs.existsSync(p);
const read = (p) => fs.readFileSync(p, 'utf8');
function write(p, text) {
  if (opt.dry) return;
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, text);
}
function remove(p) { if (!opt.dry) fs.rmSync(p, { force: true }); }

function readJson(p) {
  if (!exists(p)) return {};
  const raw = read(p).replace(/^\uFEFF/, '');
  if (!raw.trim()) return {};
  try { return JSON.parse(raw); }
  catch (e) { console.error(`${rel(p)} is not valid JSON (${e.message}). Fix it or move it away, then run again. Nothing was changed.`); process.exit(1); }
}

// Keep only the <!-- tool:ID --> sections of the selected tools, drop the marker lines.
function renderBlock() {
  const lines = blockTemplate.replace(/\r\n/g, '\n').split('\n');
  const out = [];
  let skip = false;
  for (const line of lines) {
    const open = line.match(/^<!-- tool:([a-z0-9-]+) -->$/);
    if (open) { skip = !selected.has(open[1]); continue; }
    if (line === '<!-- /tool -->') { skip = false; continue; }
    if (!skip) out.push(line);
  }
  return `${START}\n${out.join('\n').trim()}\n${END}\n`;
}

function stripMarked(text, start, end) {
  const s = text.indexOf(start);
  const e = text.indexOf(end);
  if (s === -1 || e === -1 || e < s) return { text, found: false };
  let after = e + end.length;
  if (text[after] === '\r') after++;
  if (text[after] === '\n') after++;
  const before = text.slice(0, s).replace(/\n+$/, '\n');
  return { text: (before + text.slice(after)).replace(/^\n+/, ''), found: true };
}

const settingsPath = path.join(opt.dir, '.claude', 'settings.json');
const claudeMdPath = path.join(opt.dir, 'CLAUDE.md');
const gitDir = path.join(opt.dir, '.git');
const excludePath = path.join(gitDir, 'info', 'exclude');

const created = { settings: !exists(settingsPath), claudeMd: !exists(claudeMdPath) };

function installSettings() {
  const s = readJson(settingsPath);
  s.extraKnownMarketplaces ??= {};
  s.enabledPlugins ??= {};
  let changed = 0;
  for (const t of tools) {
    if (!t.marketplace) continue;
    if (!s.extraKnownMarketplaces[t.marketplace]) {
      s.extraKnownMarketplaces[t.marketplace] = { source: { source: 'github', repo: t.repo } };
      changed++;
    }
    for (const p of t.plugins) {
      if (!(p in s.enabledPlugins)) { s.enabledPlugins[p] = true; changed++; }
    }
  }
  if (changed) write(settingsPath, JSON.stringify(s, null, 2) + '\n');
  say(changed ? `settings: ${changed} entries added to ${rel(settingsPath)}` : `settings: ${rel(settingsPath)} already up to date`);
}

function installClaudeMd() {
  const block = renderBlock();
  let text = exists(claudeMdPath) ? read(claudeMdPath) : '';
  const stripped = stripMarked(text, START, END);
  const base = stripped.found ? stripped.text : text;
  const next = (base.trim() ? base.replace(/\s+$/, '') + '\n\n' : '') + block;
  if (next === text) { say(`CLAUDE.md: rules block already up to date`); return; }
  write(claudeMdPath, next);
  say(`CLAUDE.md: rules block ${stripped.found ? 'updated' : 'added'} in ${rel(claudeMdPath)}`);
}

function installExclude() {
  if (opt.share) { say('git: --share given, leaving files visible to git'); return; }
  if (!exists(gitDir) || !fs.statSync(gitDir).isDirectory()) { say('git: no .git folder here, skipped git exclusions'); return; }
  const lines = [...registry.excludeAlways];
  // Only hide files this run created. Pre-existing project files stay as they were.
  if (created.settings) lines.push('/.claude/settings.json');
  if (created.claudeMd) lines.push('/CLAUDE.md');
  if (selected.has('playwright')) lines.push('/.claude/skills/playwright-cli/');
  let text = exists(excludePath) ? read(excludePath) : '';
  const stripped = stripMarked(text, X_START, X_END);
  if (stripped.found) {
    // keep what an earlier run excluded (it created those files), merge with this run
    const old = text.slice(text.indexOf(X_START), text.indexOf(X_END)).split('\n').slice(1).map((l) => l.trim()).filter(Boolean);
    for (const l of old) if (!lines.includes(l)) lines.push(l);
  }
  const merged = `${X_START}\n${[...new Set(lines)].sort().join("\n")}\n${X_END}\n`;
  const base = stripped.found ? stripped.text : text;
  const next = (base.trim() ? base.replace(/\s+$/, '') + '\n\n' : '') + merged;
  if (next === text) { say('git: exclusions already up to date'); return; }
  write(excludePath, next);
  say(`git: ${lines.length} paths kept out of git (${rel(excludePath)})`);
}

function uninstall() {
  // settings.json
  if (exists(settingsPath)) {
    const s = readJson(settingsPath);
    let changed = 0;
    for (const t of registry.tools) {
      if (t.marketplace && s.extraKnownMarketplaces?.[t.marketplace]) { delete s.extraKnownMarketplaces[t.marketplace]; changed++; }
      for (const p of t.plugins) if (s.enabledPlugins && p in s.enabledPlugins) { delete s.enabledPlugins[p]; changed++; }
    }
    if (s.extraKnownMarketplaces && !Object.keys(s.extraKnownMarketplaces).length) delete s.extraKnownMarketplaces;
    if (s.enabledPlugins && !Object.keys(s.enabledPlugins).length) delete s.enabledPlugins;
    if (changed) {
      if (Object.keys(s).length) write(settingsPath, JSON.stringify(s, null, 2) + '\n');
      else remove(settingsPath);
    }
    say(`settings: ${changed} entries removed from ${rel(settingsPath)}`);
  }
  // CLAUDE.md
  if (exists(claudeMdPath)) {
    const r = stripMarked(read(claudeMdPath), START, END);
    if (r.found) {
      if (r.text.trim()) write(claudeMdPath, r.text.replace(/\s+$/, '') + '\n'); else remove(claudeMdPath);
      say('CLAUDE.md: rules block removed');
    } else say('CLAUDE.md: no AIO-Claude-tools block found');
  }
  // git exclude
  if (exists(excludePath)) {
    const r = stripMarked(read(excludePath), X_START, X_END);
    if (r.found) { write(excludePath, r.text); say('git: exclusions removed'); }
  }
  say('Global tools (Graphify, Headroom, Playwright CLI) were left installed. See the README to remove them.');
}

if (!exists(opt.dir)) { console.error(`folder not found: ${opt.dir}`); process.exit(1); }
if (opt.uninstall) uninstall();
else { installSettings(); installClaudeMd(); installExclude(); }
