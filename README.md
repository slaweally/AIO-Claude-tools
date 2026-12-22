<div align="center">

# AIO-Claude-tools

**One command to give Claude Code a full toolbox: less code, fewer tokens, a code graph, a real browser and human-sounding text.**

Installs and wires up [Ponytail](https://github.com/DietrichGebert/ponytail), [Graphify](https://github.com/Graphify-Labs/graphify), [Playwright CLI](https://github.com/microsoft/playwright), [TokenEconomizer](https://github.com/microsoft/TokenEconomizer), [Humanizer](https://github.com/blader/humanizer) and [Headroom](https://github.com/headroomlabs-ai/headroom) in one go, and writes the rules that make Claude use them from the first message.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Windows, Linux, macOS](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)
![Claude Code](https://img.shields.io/badge/for-Claude%20Code-D97757)

**English** · [Türkçe](README.tr.md)

</div>

---

## Install

Run it inside the project you want to use with Claude Code.

**Windows (PowerShell)**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.ps1))) -Yes
```

**Linux and macOS**

```bash
curl -fsSL https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.sh | bash -s -- --yes
```

Then restart Claude Code in that folder and trust it. Claude Code offers to install the six plugins. If it does not, add them by hand (list below). Run `/graphify .` once to build the code graph, and start working. From then on Claude opens every session with these tools in mind.

Prefer to read before you run? Clone the repo and run `./install.sh` or `.\install.ps1`. The scripts are short, and `--dry-run` shows every step without changing anything.

## Why use these tools together

AI coding assistants waste effort in predictable ways. They write more code than the task needs. They re-read the same files every session. They stuff huge logs into the context. They cannot see the page they just built. And their English reads like an AI wrote it. Each tool below fixes one of those. Together they cover the whole loop: understand the code, write less of it, check it in a real browser, keep the context small, and write clean prose.

| Tool | What it does | Why it is in the box |
|---|---|---|
| [**Ponytail**](https://github.com/DietrichGebert/ponytail) | A skill that makes the agent think like the laziest senior developer: reuse what exists, use the standard library, write the minimum that works, never cut validation or security. Adds `/ponytail-review`, `/ponytail-audit` and `/ponytail-debt`. | Less code to write, review and maintain. The project reports -53% code and -45% tokens in its own benchmark. |
| [**Graphify**](https://github.com/Graphify-Labs/graphify) | Turns a codebase, its docs, SQL schemas and configs into a queryable knowledge graph (`graph.html`, `GRAPH_REPORT.md`, `graph.json`). Local AST parsing, no vector store. | Claude asks the graph where things are and how they connect, instead of reading file after file. |
| [**Playwright CLI**](https://github.com/microsoft/playwright) | Browser automation built for coding agents, with a skill that lets Claude open your running app, click through it and see the result. | Claude checks UI work for real instead of guessing. The CLI is lighter on tokens than an MCP server, according to the Playwright docs. |
| [**TokenEconomizer**](https://github.com/microsoft/TokenEconomizer) | A plugin that learns how your repository works (micro-skills), prunes tools you never use and breaks failure loops. | The project reports 18.4 to 30.9 percent lower mean cost on SWE-Bench tasks across five agent and model combinations. |
| [**Humanizer**](https://github.com/blader/humanizer) | A skill that rewrites AI-sounding English prose so it reads like a person wrote it. Leaves code and links alone. | README files, docs and release notes that do not read like a chatbot. |
| [**Headroom**](https://github.com/headroomlabs-ai/headroom) | Compresses tool output, logs, files and JSON before they reach the model. Library, proxy and MCP server. | Long logs stop eating your context window. The project reports about 20 percent fewer tokens for coding agents and 60 to 95 percent for JSON. |

The numbers come from each project's own README and benchmarks. They are not measured by this repo. Your results will differ.

## What the installer does

1. **Checks and installs the basics, asking first:** Node.js and `uv`. On Windows it uses `winget`; on Linux and macOS it uses your package manager or the official `uv` script.
2. **Installs the tools on your machine:** `uv tool install graphifyy`, `uv tool install --python 3.13 "headroom-ai[all]"` and `npm install -g @playwright/cli@latest`. It skips anything already installed.
3. **Adds the Playwright skill** to the project (`.claude/skills/playwright-cli`).
4. **Registers the plugins** in the project's `.claude/settings.json`: the marketplaces and the six plugins. Your existing settings are merged, never overwritten. Anything you set to `false` stays `false`.
5. **Adds a rules block to `CLAUDE.md`.** It tells Claude to read the graph first, climb the Ponytail ladder before writing code, review before calling work done, verify UI in a browser and run Humanizer on English prose. The block sits between `AIO-CLAUDE-TOOLS` markers. Running the installer again updates it in place. The rest of your file is untouched.
6. **Keeps it all out of git** by default, through `.git/info/exclude`. Only files this run created are hidden. Files you already had stay as they were. Use `--share` if you want the team to commit them.

It never turns on the Headroom proxy and never routes Claude through it. That changes how every session on your machine talks to the API, so it stays your call. See [Headroom's docs](https://github.com/headroomlabs-ai/headroom) when you want it.

## Options

| Windows | Linux / macOS | Meaning |
|---|---|---|
| `-Yes` | `--yes` | Do not ask before installing things |
| `-DryRun` | `--dry-run` | Show every step, change nothing |
| `-Uninstall` | `--uninstall` | Remove the project entries and the `CLAUDE.md` block |
| `-Share` | `--share` | Leave the new project files visible to git |
| `-Without a,b` | `--without a,b` | Skip tools: `ponytail`, `graphify`, `tokeneconomizer`, `humanizer`, `headroom`, `playwright` |
| `-Dir PATH` | `--dir PATH` | Project folder (default: current folder) |

Example, everything except the large Headroom download:

```bash
curl -fsSL https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.sh | bash -s -- --yes --without headroom
```

## Adding the plugins by hand

If Claude Code does not show the install prompt, send these in Claude Code, one line at a time:

```text
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail
/plugin marketplace add Graphify-Labs/graphify
/plugin install graphify@graphify
/plugin marketplace add microsoft/TokenEconomizer
/plugin install tokeneconomizer@tokeneconomizer
/plugin marketplace add blader/humanizer
/plugin install humanizer@humanizer
/plugin marketplace add headroomlabs-ai/headroom
/plugin install headroom@headroom-marketplace
/plugin install headroom-skill@headroom-marketplace
```

After installing TokenEconomizer, run `/tokeneconomizer:status` once. Run `/tokeneconomizer:toolprune refresh-catalog` once per machine and again after Claude Code updates.

## Uninstall

```bash
./install.sh --uninstall        # or: .\install.ps1 -Uninstall
```

This removes the plugin entries, the `CLAUDE.md` block and the git exclusions. It leaves the global tools and the Playwright skill folder in place. To remove those too:

```bash
uv tool uninstall graphifyy
uv tool uninstall headroom-ai
npm uninstall -g @playwright/cli
```

## Safety and privacy

- The installer runs only commands you can read in `install.sh`, `install.ps1` and `lib/apply.mjs`. Nothing is sent anywhere by this repo.
- It downloads the tools from their official sources (PyPI, npm, GitHub marketplaces) and, on Linux and macOS, the official `uv` install script when `uv` is missing. It asks first unless you pass `--yes`.
- It will not touch a `settings.json` it cannot parse. It stops and tells you.
- TokenEconomizer makes its own model calls through your agent, so they count against your usage. Read its README before enabling it on a metered plan.

## FAQ

**What is this for?**
Setting up the tools that make Claude Code write less code, spend fewer tokens and check its own work, without installing and configuring six projects by hand.

**Does it work with Cursor, Codex or other agents?**
The project files and rules target Claude Code. Several of the tools also support other agents; see their own READMEs.

**Will it change my repository?**
It adds `.claude/settings.json` and a block in `CLAUDE.md`, and hides what it created from git unless you pass `--share`. It leaves your `.gitignore` as it was.

**Can I run it again?**
Yes. It is safe to run any number of times and only changes what is missing.

**Is this affiliated with Anthropic or the tool authors?**
No. It is an independent installer. Each tool belongs to its authors and keeps its own license.

## Credits and licenses

This repo only installs and configures other people's work. Please star and support them.

| Tool | Author | License |
|---|---|---|
| Ponytail | Dietrich Gebert | MIT |
| Graphify | Graphify Labs | Apache-2.0 |
| Playwright | Microsoft | Apache-2.0 |
| TokenEconomizer | Microsoft | MIT |
| Humanizer | blader | MIT |
| Headroom | Headroom Labs | Apache-2.0 |

The installer itself is released under the [MIT License](LICENSE). Maintained by [Slaweally](https://github.com/Slaweally).

<sub>Keywords: Claude Code setup, Claude Code plugins, Claude Code CLAUDE.md template, reduce Claude Code token usage, AI coding agent toolbox, Playwright for AI agents, code knowledge graph, one-command installer.</sub>
