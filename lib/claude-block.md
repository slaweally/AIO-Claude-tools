## Working rules for the installed Claude tools

These rules were added by AIO-Claude-tools. Follow them in every session in this project.
If a project rule (CONTRIBUTING, linter config, other sections of this file) conflicts with a tool's output, the project rule wins.

### At the start of every session, before writing code

<!-- tool:graphify -->
1. **Graphify.** If `graphify-out/GRAPH_REPORT.md` exists, read it first. If it does not exist, or the code changed a lot since it was built, run `/graphify .` to build or refresh the graph. Before changing a component, ask the graph instead of reading files one by one: `graphify explain "<name>"`, `graphify path "<A>" "<B>"`. Do not trust a stale graph; refresh it.
<!-- /tool -->
<!-- tool:ponytail -->
2. **Ponytail.** Treat it as active. Before writing new code, climb the ladder and stop at the first rung that holds: does it need to exist, is it already in this codebase, does the standard library do it, does the platform do it, is an installed dependency enough, can it be one line, and only then write the minimum that works. Never cut validation at trust boundaries, error handling, security or accessibility. Code with a branch, a loop, a parser, money or security gets one small test. End every reply with what you skipped or did not check, and any risk.
<!-- /tool -->
<!-- tool:tokeneconomizer -->
3. **TokenEconomizer.** It runs in the background. If a session looks expensive or a tool misbehaves, run `/tokeneconomizer:status`. After Claude Code updates, run `/tokeneconomizer:toolprune refresh-catalog` once.
<!-- /tool -->

### By kind of work

| Work | Use |
|---|---|
<!-- tool:graphify -->
| New feature or bug fix | Find the affected code with Graphify, then write it with the Ponytail ladder |
<!-- /tool -->
<!-- tool:ponytail -->
| Before you call it done | `/ponytail-review` (it reads the code your change touches, not only the diff). For big changes, `/ponytail-audit`. Collect deferred `shortcut:` comments with `/ponytail-debt` |
<!-- /tool -->
<!-- tool:playwright -->
| UI, pages, forms, flows | Verify in a real browser with the `playwright-cli` skill: open the running app, click through it, look at the result |
<!-- /tool -->
<!-- tool:humanizer -->
| English prose (README, docs, release notes, PR text) | Run `/humanizer` after writing. Do not use it on code, data, link targets or non-English text |
<!-- /tool -->
<!-- tool:headroom -->
| Very long logs, JSON or tool output | Headroom (see notes below) |
<!-- /tool -->

### Tool notes

<!-- tool:graphify -->
- **Graphify** writes to `graphify-out/`. Keep that folder out of git.
<!-- /tool -->
<!-- tool:playwright -->
- **Playwright CLI** writes sessions to `.playwright-cli/`, which can hold credentials. Never commit it.
<!-- /tool -->
<!-- tool:headroom -->
- **Headroom** is installed, but its proxy is off and Claude is not routed through it. Do not run `headroom wrap`, `headroom deploy` or `headroom install apply` unless the user asks. `headroom doctor` shows the state.
<!-- /tool -->
- If a plugin is not working, check `/plugin`. If it is not installed, tell the user. Do not skip it silently.
- If you skip a tool, say why in one sentence (for example: "the graph is fresh, I did not rebuild it").
