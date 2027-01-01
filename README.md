<div align="center">
  <!-- Banner goes here once the artwork is ready: <img src="assets/banner.png" alt="mstack"> -->
  <h1><samp>mstack</samp></h1>
  <p><em>An agentic toolbox for Windows.</em></p>
  <img alt="Platform: Windows" src="https://img.shields.io/badge/platform-windows-0b0f14?style=flat&amp;labelColor=0b0f14">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-ff9e0b?style=flat&amp;labelColor=0b0f14">
</div>

<br>

Small, sharp tools I build and use every day to work alongside coding agents: talk instead of type, track work with your agents, point at the screen, park files, keep music on, reach everything from one key.

Each tool is its own repo with its own history and releases. mstack is where they meet, plus the agent skills that drive them.

## Tools

| Tool | What it does | Built with |
| --- | --- | --- |
| [**parla**](https://github.com/matdac12/parla) | Dictation. Hold <kbd>Ctrl</kbd>+<kbd>Alt</kbd>, talk, and the transcript is pasted into the focused app. Cloud or fully local transcription. | Tauri · Rust · TypeScript |
| [**traccia**](https://github.com/matdac12/traccia) | A self-hosted issue tracker for you and your agents. Agents reach it over MCP; you use the dashboard. | TypeScript |
| [**annota**](https://github.com/matdac12/annota) | Annotated screenshots for agent chats. Drag a region, box what matters, add a note, paste one PNG. | Tauri · Rust · TypeScript |
| [**tasca**](https://github.com/matdac12/tasca) | A file shelf that slides out of the screen edge, and a clipboard history. Park files mid-drag, drag them out later. <kbd>Alt</kbd>+<kbd>V</kbd> opens the history at the mouse pointer: type to search, <kbd>Alt</kbd>+<kbd>1</kbd> to <kbd>9</kbd> pastes, pins stay. It keeps formatted text, images and copied files across restarts. Tray icon, shelf shortcut (<kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>D</kbd> by default), prebuilt `.exe` on its Releases page. | Rust · Win32 |
| [**hyperkey**](https://github.com/matdac12/hyperkey) | Caps Lock as a hyper key: open or focus apps, switch virtual desktops. | Python · AutoHotkey v2 |
| [**musica**](https://github.com/matdac12/musica) | Background music from YouTube, from the tray. Search, play, keep working. No browser tab, no ads. *Prototype.* | Rust · Win32 · mpv |
| [**scrivi**](https://github.com/matdac12/scrivi) | A minimal Notepad replacement. Every plain-text file opens in tabs in one window; markdown gets light styling and a rendered view on <kbd>Ctrl</kbd>+<kbd>E</kbd>. Prebuilt `.exe` on its Releases page. | Rust · Win32 |
| [**calcola**](https://github.com/matdac12/calcola) | A notepad calculator, inspired by Numi on macOS. Type lines of plain text and the results appear on the right: variables, percentages (`20% off 50`), labels, sums. Click a result to copy it. About 2 MB of memory. Build it from source for now. | Rust · Win32 |
| [**m3-code**](https://github.com/matdac12/m3-code) | My interface for the [T3 Code](https://t3.codes) desktop app: a tracer's workers under it in the sidebar, cloud workers included, and a work map. Based on [refurnish](https://github.com/maria-rcks/refurnish) by Maria. | TypeScript · React |

They are separate apps that compose. Hyperkey is the glue: <kbd>Caps</kbd>+<kbd>S</kbd> opens annota, <kbd>Caps</kbd>+<kbd>D</kbd> opens tasca, <kbd>Caps</kbd>+<kbd>M</kbd> opens musica, <kbd>Caps</kbd>+<kbd>N</kbd> opens a new scrivi tab, and you dictate into annota's notes with parla like into any text box.

## Skills

Agent skills for [Claude Code](https://claude.com/claude-code) and other agents that read `SKILL.md` folders.

| Skill | What it does |
| --- | --- |
| [**tracer**](skills/tracer/SKILL.md) | Turns a [T3 Code](https://github.com/pingdotgg/t3code) session into an orchestrator: plans with you, spawns worker threads in their own worktrees, reviews and merges their branches, and keeps Traccia up to date. |
| [**tracer-herdr**](skills/tracer-herdr/SKILL.md) | The same orchestrator on [Herdr](https://herdr.dev): workers are agents in Herdr terminals you see in the sidebar, started and reached with `hc`, on Windows or WSL. Shares tracer's merge, review and tracker rules. |
| [**tracer-handoff**](skills/tracer-handoff/SKILL.md) | Moves a context-heavy tracer session to a fresh one instead of compacting it: records its state in Traccia, writes a handoff note and gives you a prompt to paste. The new session points the running workers and sub-tracers at itself and settles the old thread. You invoke it yourself. |
| [**close-the-day**](skills/close-the-day/SKILL.md) | Wraps up the day on a project: tidies the tracker (statuses checked against the code, descriptions, sub-issues, milestones), brings CLAUDE.md, AGENTS.md, docs and agent memories up to date, cleans up threads and dev servers, and writes the note and paste-in prompt the next session starts from. You invoke it yourself. |
| [**pulizia-codebase**](skills/pulizia-codebase/SKILL.md) | Periodic cleanup of a whole project for the agents that maintain it: runs the three parts below one at a time, each as its own small reviewed change, starting where the last run ended. Remembers Mattia's decisions in a Traccia document so it never asks twice. With `audit`, it writes a report-only review of the project's setup (types, lint, tests, CI, past failures) and what to enforce so agents make fewer mistakes. You invoke it yourself. |
| [**pulizia-documenti**](skills/pulizia-documenti/SKILL.md) | Cleans a project's agent-facing text: lists every doc, skill and memory with its size and how often agents read it, classifies each claim, turns enforceable rules into checks, sweeps for leaks, prunes the rest and reports a before/after scorecard. The docs part of `pulizia-codebase`, or alone. You invoke it yourself. |
| [**pulizia-codice**](skills/pulizia-codice/SKILL.md) | Weeds code: finds mistakes that happened twice and turns each into a check that fails on the old mistake, removes dead code (found with the stack's own dead-code tool, code only tests use included) only with proof nothing uses it, inlines layers that only forward, and proposes bigger refactors instead of making them. |
| [**pulizia-test**](skills/pulizia-test/SKILL.md) | Keeps only tests that guard something important (money, data, security, contracts, bugs that happened twice) and deletes the rest by category, slowest and flakiest first, with a sample check per category and a fault-injection proof for anything near important code. Reports test count, suite time and flake rate before and after. |
| [**bug-hunting**](skills/bug-hunting/SKILL.md) | Runs a bug hunt: hunter agents try to break the app like real users in a disposable copy with fake data, one kind of attack each. You merge, score and rank what they find (with a scoreboard), fix it in waves, and the next, smaller pass attacks the fixes. You invoke it yourself. |

More are on the way.

## Get the stack

```powershell
git clone https://github.com/matdac12/mstack
cd mstack
.\setup.ps1            # clone every tool next to this README
.\setup.ps1 -Skills    # also link the skills into ~\.claude\skills and ~\.agents\skills
```

`setup.ps1` only clones what is missing and never overwrites anything. Build and install steps live in each tool's README. To take a single skill, copy its folder from [`skills/`](skills) into `~\.claude\skills`.

Google Antigravity (`agy`) skips linked skill folders, so it does not see them. `node scripts/antigravity-skills.mjs` writes an Antigravity `skills.json` that lists every skill linked into `~/.agents/skills` and `~/.claude/skills` by its real folder, for the `agy` CLI and for T3 Code's Antigravity profiles. It replaces that generated file (keeping the old one as `skills.json.bak`), so it stays out of `setup.ps1`. Rerun it after linking a new skill. Skills marked `disable-model-invocation` stay hidden from the model but still start when you type `/name`.

```text
mstack/
├── skills/        agent skills, tracked here
├── hooks/         Claude Code hooks shared by every machine (the destructive-command guard)
├── tools.json     the tool manifest setup.ps1 reads
├── setup.ps1
└── parla/ traccia/ annota/ tasca/ hyperkey/ musica/ scrivi/ calcola/  ← cloned by setup.ps1, each its own repo
```

## License

This repo and its skills are [MIT](LICENSE). Each tool is licensed in its own repo.

<sub>Built by [Mattia Da Campo](https://github.com/matdac12).</sub>
