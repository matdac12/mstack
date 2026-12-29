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

const ask = (prompt) =>
  execFileSync(
    "claude",
    // One tool call needs no settings, hooks, MCP servers, skills or other tools: each of these flags keeps the call small.
    ["-p", prompt, "--model", "claude-haiku-5-5", "--effort", "low", "--system-prompt", "Make the one tool call you are asked for and reply exactly as asked.",
      "--tools", "RemoteTrigger", "--allowedTools", "RemoteTrigger", "--setting-sources", "", "--strict-mcp-config", "--disable-slash-commands", "--no-session-persistence"],
    { encoding: "utf8", stdio: ["ignore", "pipe", "inherit"], timeout: 120_000 },
  );
const write = (list) => {
  writeFileSync(`${file}.tmp`, JSON.stringify(list, null, 2));
  renameSync(`${file}.tmp`, file);
};

console.log(`Starting "${title}" in the cloud...`);
const answer = ask(`Call RemoteTrigger with action run and trigger_id ${task}, exactly once, never again even if it fails. Reply only with the session_id it returned, or with the error.`);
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
write({ version: 1, updatedAt: now, tracer: others.length ? list.tracer : tracer, workers: [...others, row] });
console.log(`Running, and in your sidebar: ${url}\nWatching it: the row turns to done when it stops, if you leave this terminal open.`);

// Minutes between checks, each one a small Haiku call: about three hours in all.
const isRunning = (worker) => worker.id === row.id && worker.status === "running";
let idle = 0;
for (const minutes of [1, 2, ...Array(36).fill(5)]) {
  await new Promise((resolve) => setTimeout(resolve, minutes * 60_000));
  try {
    if (!read().workers.some(isRunning)) process.exit(0); // the tracer has dealt with it
    const state = ask(`Call RemoteTrigger with action list_runs and trigger_id ${task}. Never run, create or update anything. Reply with one word and nothing else: the worker_status of the session with id ${row.id}, or unknown if the call failed or that session is not listed.`).toLowerCase().replace(/\W/g, ""); // "Idle." is idle too
    // Twice in a row: a session that has only just started may not be busy yet. Anything else starts over.
    idle = state === "idle" ? idle + 1 : 0;
    if (idle < 2) continue;
    const latest = read(); // again: the check took a while
    const worker = latest.workers.find(isRunning);
    if (!worker) process.exit(0);
    const updatedAt = new Date().toISOString();
    Object.assign(worker, { status: "done", summary: `Stopped, open it for the result. Goal: ${summary}`, updatedAt });
    write({ ...latest, updatedAt });
    console.log(`Stopped, and marked done in your sidebar. Open it for the result: ${url}`);
    process.exit(0);
  } catch {
    idle = 0;
    console.error("Check failed, trying again later.");
  }
}
console.log(`Still not stopped after three hours, so I stop watching. The row stays running: ${url}`);
