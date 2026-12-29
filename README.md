# pstack - Hermes Plugin

Poteto's engineering rigor stack, adapted for [Hermes Agent](https://hermes-agent.nousresearch.com).

Fork of [pstack](https://github.com/cursor/plugins/tree/main/pstack) by poteto (Meta/Netflix, React core team). Originally built as a Cursor plugin, adapted here for Hermes Agent with native skills, delegate_task orchestration, and playbook routing.

## What it does

One orchestrator skill (`poteto-mode`) routes tasks to playbooks. Supporting skills cover exploration, design, review, delegation, cleanup, memory, teaching, verification, and workflow.

| Skill | Purpose |
|-------|---------|
| `pstack:poteto-mode` | Orchestrator and playbook routing. |
| `pstack:poteto-help` | Answers questions about pstack, picks the skill, hands you a prompt to send. Runs only when you ask. |
| `pstack:how` | Codebase exploration. |
| `pstack:architect` | Design types and module boundaries. |
| `pstack:arena` | N parallel attempts at one brief, pick a base, graft the best parts. |
| `pstack:interrogate` | Adversaries break a change; only run-proven findings survive. |
| `pstack:swarm` | Parallel workers and aggregation. |
| `pstack:unslop` | Clean AI writing patterns from prose. |
| `pstack:deslop` | Clean AI code slop from diffs. |
| `pstack:setup-pstack` | Configure the delegate models and reasoning budget, with optional per-role model routes. |
| `pstack:reframe` | Learn the expert words for what you're building, then get your description rewritten with them. |
| `pstack:correct` | Fix the repo so a repeated agent mistake cannot recur: architecture, then types, lint and CI, then tests, docs last. |
| `pstack:no-prose` | Cut agent-facing markdown bloat: replace enforceable claims with code, types, lints, or tests, delete dead prose, and drop surviving text that fails blinded ablation. |
| `pstack:ketchup` | Plain-words catch-up on what changed in this chat, with every call waiting on you. |
| `pstack:ketchup-video` | The `ketchup` catch-up as a short subtitled slide video. |
| `pstack:statechart` | Check a TLA+ model or Lean 4 proof and draw it as a Mermaid statechart for the person who owns the behavior. |
| `pstack:automate-me`, `pstack:recall`, `pstack:reflect`, `pstack:show-me-your-work`, `pstack:why` | Personalization, history, reflection, evidence, and intent. |
| `pstack:benchmark-checklist`, `pstack:blast-radius`, `pstack:bro`, `pstack:create-verification-skill`, `pstack:maintain-verification-skill`, `pstack:create-formal-verification-skill`, `pstack:maintain-formal-verification-skill`, `pstack:figure-it-out`, `pstack:in-your-own-words`, `pstack:sharpen`, `pstack:no-comments`, `pstack:tdd`, `pstack:teach`, `pstack:technical-writing`, `pstack:typescript-best-practices` | Focused engineering workflows. |
| `principle-*` (24 skills) | Engineering principles used by the orchestrator. |

## Playbooks

Loaded via `skill_view(name='pstack:poteto-mode', file_path='playbooks/<name>.md')`. 23 in all:

- `investigation.md` - read-only question, trace behavior
- `bug-fix.md` - reproduce, root-cause, fix with evidence
- `feature.md` - plan, design, delegate, verify
- `perf-issue.md` - measure, profile, fix, measure again
- `hillclimb.md` - sustained improvement of one metric
- `refactoring.md` - behavior-preserving restructuring
- `runtime-forensics.md` - diagnose a live symptom from instrumentation
- `trace-forensics.md` - diagnose a captured profile or trace
- `prototype.md` - throwaway sketches that settle a decision by observation
- `visual-parity.md` - pixel-exact UI equivalence
- `authoring-a-skill.md` - write or edit a SKILL.md
- `eval.md` - blinded test of a skill or prompt change
- `babysit.md` - drive a PR or stack to merge-ready
- `shipping.md` - verify a green stack, land the verified run
- `autonomous-run.md` - long task with falsifiable exit predicate
- `autopilot-full.md` - PR queue to merged, one owner per PR
- `autopilot-stack.md` - autopilot-full without the merge
- `session-pickup.md` - resume a prior agent's in-flight work
- `pause-safely.md` - suspend in-flight work so it can resume
- `multi-phase-plan.md` - written plan for work that spans stacked PRs
- `worktree-cleanup.md` - reclaim disk from merged or abandoned worktrees
- `opening-a-pr.md` - open a ready PR from small commits
- `figure-it-out.md` - large or cross-cutting work, design your own workflow

## Guide

Read the guide in order the first time. After that, each page stands alone.

1. [Set up pstack](docs/guide/01-setup.md) - install, pick models, first task
2. [Route work through poteto-mode](docs/guide/02-poteto-mode.md) - give it a goal, watch it pick a playbook
3. [Understand the code](docs/guide/03-understand.md) - pstack:how before you edit anything
4. [Design the change](docs/guide/04-design.md) - pstack:architect, pstack:arena and pstack:interrogate before code locks in
5. [Build and clean](docs/guide/05-build-and-clean.md) - build playbooks, TDD, unslop
6. [Verify and ship](docs/guide/06-verify-and-ship.md) - prove behavior, open a PR, merge
7. [Run work overnight](docs/guide/07-overnight.md) - autonomous contracts, decision logs
8. [Principles](docs/guide/08-principles.md) - the full set in detail
9. [Make it yours](docs/guide/09-make-it-yours.md) - customize skills and playbooks
10. [Recipes and pitfalls](docs/guide/10-recipes-and-pitfalls.md) - prompts to copy, mistakes to skip

## Slash commands

Add the plugin's skills directory to `skills.external_dirs` so each skill registers as a slash command:

```bash
hermes config set skills.external_dirs '["plugins/pstack/skills"]'
```

Then in any chat session:

| Command | What it does |
|---------|--------------|
| `/poteto-mode` | Load the orchestrator (task routing, principles, delegation). |
| `/poteto-help` | Ask how pstack works or which skill fits. Returns an answer and a prompt, starts no work. |
| `/how` | Codebase exploration. "How does X work?" |
| `/architect` | Design types and boundaries before building. |
| `/arena` | Fan out N attempts at one task, pick a base, graft the best. |
| `/interrogate` | Adversaries break a change; only run-proven findings survive. |
| `/swarm` | Fan out parallel workers. |
| `/unslop` | Strip AI writing patterns from prose. |
| `/setup-pstack` | Pick the delegate models and reasoning budget. |
| `/reframe` | Learn the expert words for what you're building, with checked sources, and rewrite your description with them. |
| `/correct` | Mine history for repeated agent mistakes and fix each in the repo, not in the prompt. |
| `/no-prose` | Audit agent-facing docs, rules, and skills, move enforceable claims into checks, and prune the rest by blinded ablation. |
| `/ketchup` | Catch up on this chat in plain words, with every pending call listed. |
| `/ketchup-video` | The same catch-up as a short subtitled video. |
| `/statechart` | Draw a TLA+ model or Lean 4 proof as a checked Mermaid statechart. |

Append an instruction after the command: `/how how does auth work in this repo`

Skills are also loadable programmatically via `skill_view(name='pstack:<skill>')`.

## What it reads, runs and changes

The plugin is skills only. Loading it runs nothing: no network calls, background processes, tools, or hooks. What follows happens when an agent follows one of its skills, with your user's permissions.

- **Setup** (`setup-pstack`) reads `config.yaml` and the cached provider model lists, and writes `delegation` settings. With your agreement it installs or enables the `advanced-delegation` plugin. It writes no route list that holds a credential.
- **Session history.** `automate-me`, `correct`, `no-prose`, `recall`, `reflect`, `show-me-your-work`, and the `eval`, `session-pickup` and `worktree-cleanup` playbooks read the current profile's session history through `session_search`.
- **Memory and connected sources.** `recall` searches your memory provider, if you run one, and can query connected MCP sources. `reflect` searches the provider and, after you approve, stores facts in it or edits skills in your profile. It lists backlog items for you and files no issue itself.
- **Acting without asking.** `poteto-mode` treats reversible work and external actions such as team chat and ticket updates as allowed, and asks before irreversible writes.
- **Project code** is run only from sources you trust, otherwise in an isolated container or VM without credentials, or not at all.
- **Worktree cleanup.** The audit is read-only apart from a `git fetch` of the base branch, and reads pull request states with `origin` or `gh`. Removal takes the exact paths you picked, refuses anything with local files, and never uses `--force`. The same playbook can delete macOS simulators and simulator runtimes, Xcode `DerivedData` and `iOS DeviceSupport`, and package caches (pnpm, uv, brew, yarn). It shows these targets with their sizes first, then deletes only the ones you picked, one at a time.
- **watch-pr** runs `bun install --frozen-lockfile` in its own folder on first use, then reads pull requests with `gh`.
- **statechart** needs Java 11 or newer already installed. `mise` downloads `tla2tools.jar`, and Lean when none is found, both pinned by sha256. Lean mode runs the project's code and writes `.lake/`. Lean runs, view modules and Java overrides need `--trusted`.
- **show-me-your-work** appends to a local TSV decision log.
- **Git and schedules.** `opening-a-pr`, `babysit`, `autopilot-full`, `autopilot-stack` and `automate-me` push branches or open pull requests. `autopilot-full` force-pushes its own branches with `--force-with-lease`. `autopilot-full` and `shipping` squash-merge pull requests. Some long-run playbooks arm `cronjob` jobs.

## Install

pstack needs Hermes 0.22.5 or newer (`requires_hermes` in `plugin.yaml`).

Symlink or copy into your Hermes profile plugins directory:

```bash
ln -s /path/to/pstack ~/.hermes/profiles/<profile>/plugins/pstack

# Enable slash commands
hermes config set skills.external_dirs '["plugins/pstack/skills"]'
```

Hermes loads it on next session start.

## Automations and harness docs

- [`automations/benny/`](automations/benny/README.md) is a dormant pack of two Hermes cron jobs for Slack issue reports: one triages each report, the other reproduces confirmed bugs and may open a draft fix. The loader does not register its skills. Point an agent at [`FOR_AGENTS.md`](automations/benny/FOR_AGENTS.md) to set it up.
- [`automations/make-bot-ui/`](automations/make-bot-ui/README.md) is a dormant guide for the Cursor Grok Bot product: a page whose buttons wake a bot over a webhook. It is not a Hermes skill and the loader does not register it.
- [`docs/harness/claude-code.md`](docs/harness/claude-code.md) maps this plugin's Hermes tool names (`delegate_task`, `todo_list`, `skill_view`, `clarify`) to Claude Code names, for running the skills there.

## Upstream coverage

Every file in the upstream pstack tree has a local counterpart, adapted for Hermes or ported as is (skill scripts, images, the logo). `python3 scripts/check_upstream.py <upstream pstack dir>` checks it. The Hermes port deliberately skips upstream's per-role model slugs and the `# defaults` rule migration, because Hermes runs one `delegation.model` unless the `advanced-delegation` plugin adds model routes, which `pstack:setup-pstack` can configure.

## Releasing

Bump `version` in `plugin.yaml` in every PR, as CI requires. Nothing else is manual.

`.github/workflows/release.yml` runs hourly. Once the `plugin.yaml` version on `main` has no GitHub release and `main` has been quiet for 3 hours, it tags that commit, publishes a release with generated notes, and opens (or updates) the `plugin-catalog/pstack.yaml` bump PR on `NousResearch/hermes-agent`. Several merges in one burst produce one release for the latest. To release immediately, use Actions, Release, Run workflow, with `force` checked.

The catalog PR needs a `CATALOG_TOKEN` repository secret: a classic personal access token from Cloeille with the `public_repo` scope. Without it the workflow still tags and releases, and logs a warning. To preview a run, use `DRY_RUN=1 bash scripts/release.sh`.

## License

MIT
