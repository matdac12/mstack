#!/usr/bin/env node
// Starts a prepared cloud task and lists it in Mattia's sidebar. Behind the play button of cloud.md, so it must work from PowerShell and bash.
// Usage: node cloud-start.mjs <task id trig_...> <T3 project id> <tracer thread id> "<title>" "<summary>"
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const [task, project, tracer, title, summary] = process.argv.slice(2);
if (!/^trig_\w+$/.test(task ?? "") || !project || !tracer || !title || !summary) {
  console.error('Usage: cloud-start.mjs <trig_...> <T3 project id> <tracer thread id> "<title>" "<summary>"');
  process.exit(2);
}

// Read the list before starting: a broken file must stop us while nothing runs yet.
const folder = join(homedir(), ".t3", "cloud-workers");
const file = join(folder, `${encodeURIComponent(project)}.json`);
const read = () => (existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : { version: 1, tracer, workers: [] });
read();

console.log(`Starting "${title}" in the cloud...`);
const answer = execFileSync(
  "claude",
  ["-p", `Call RemoteTrigger with action run and trigger_id ${task}, exactly once, never again even if it fails. Reply only with the session_id it returned, or with the error.`,
    "--model", "claude-haiku-5-5", "--allowedTools", "RemoteTrigger,ToolSearch", "--no-session-persistence"],
  { encoding: "utf8", stdio: ["ignore", "pipe", "inherit"], timeout: 120_000 },
);
const session = answer.match(/\b(?:cse|session)_(0\w{15,})/)?.[1];
if (!session) {
  console.error(`No session came back, so no sidebar row was added. Check https://claude.ai/code before starting it again.\n${answer}`);
  process.exit(1);
}

const url = `https://claude.ai/code/session_${session}`;
const now = new Date().toISOString();
const list = read();
const others = list.workers.filter((worker) => worker.id !== `cse_${session}`);
const row = { id: `cse_${session}`, title, status: "running", summary, url, startedAt: now, updatedAt: now };
mkdirSync(folder, { recursive: true });
writeFileSync(`${file}.tmp`, JSON.stringify({ version: 1, updatedAt: now, tracer: others.length ? list.tracer : tracer, workers: [...others, row] }, null, 2));
renameSync(`${file}.tmp`, file);
console.log(`Running, and in your sidebar: ${url}`);
