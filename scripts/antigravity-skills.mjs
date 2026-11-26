#!/usr/bin/env node
// Lets Google Antigravity (agy) load the skills linked into ~/.agents/skills
// and ~/.claude/skills.
//
// Antigravity skips junctions and symlinks in its skill folders, and on Windows it
// accepts only absolute paths. So this script resolves every linked skill to its
// real folder and writes a skills.json that lists each real parent folder with an
// include_only list. Antigravity then sees exactly the linked skills, nothing more
// from those parent folders.
//
// It writes ~/.gemini/config/skills.json (the agy CLI) and the skills.json of every
// T3 Code Antigravity profile (~/.t3/userdata/providers/antigravity/*/config).
// A file that differs from the new one is kept as skills.json.bak first.
// Rerun it after linking or removing a skill.
//
// Usage: node scripts/antigravity-skills.mjs [--dry-run]

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const home = os.homedir();
const dryRun = process.argv.includes('--dry-run');
const sources = [path.join(home, '.agents', 'skills'), path.join(home, '.claude', 'skills')];

const toPosix = (p) => p.split(path.sep).join('/');

// parent folder -> set of skill folder names; a skill name is taken once
const parents = new Map();
const seen = new Set();
for (const dir of sources) {
  if (!fs.existsSync(dir)) continue;
  for (const name of fs.readdirSync(dir).sort()) {
    let real;
    try {
      real = fs.realpathSync(path.join(dir, name));
    } catch {
      continue; // broken link
    }
    if (!fs.existsSync(path.join(real, 'SKILL.md'))) continue;
    const skill = path.basename(real);
    if (seen.has(skill)) continue;
    seen.add(skill);
    const parent = toPosix(path.dirname(real));
    if (!parents.has(parent)) parents.set(parent, new Set());
    parents.get(parent).add(skill);
  }
}

const config = {
  entries: [...parents.keys()].sort().map((p) => ({
    path: p,
    include_only: [...parents.get(p)].sort(),
  })),
};
const text = `${JSON.stringify(config, null, 2)}\n`;

const targets = [path.join(home, '.gemini', 'config')];
const t3 = path.join(home, '.t3', 'userdata', 'providers', 'antigravity');
if (fs.existsSync(t3)) {
  for (const profile of fs.readdirSync(t3)) {
    const dir = path.join(t3, profile, 'config');
    if (fs.existsSync(dir)) targets.push(dir);
  }
}

console.log(`${seen.size} skills from ${parents.size} folders`);
for (const dir of targets) {
  if (!fs.existsSync(dir)) {
    console.log(`  skip     ${dir} (no Antigravity config here)`);
    continue;
  }
  const file = path.join(dir, 'skills.json');
  const old = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null;
  if (old === text) {
    console.log(`  ok       ${file}`);
    continue;
  }
  if (dryRun) {
    console.log(`  would write ${file}`);
    continue;
  }
  if (old !== null) fs.writeFileSync(`${file}.bak`, old);
  fs.writeFileSync(file, text);
  console.log(`  written  ${file}${old !== null ? ' (old copy in skills.json.bak)' : ''}`);
}
if (dryRun) process.stdout.write(text);
