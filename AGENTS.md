# AGENTS.md

Hermes Agent plugin. The plugin loader has no build, no deps, and no tests: it is markdown skills plus a tiny Python loader. A few skills carry their own `scripts/` (TypeScript tooling copied from upstream) with their own `package.json`.

## Structure

```
plugin.yaml          # name, version, description
__init__.py          # register(ctx), auto-registers every skill directory
skills/
  poteto-mode/       # orchestrator - routes tasks to playbooks
    SKILL.md
    worker.md        # brief every delegate_task worker reads first
    playbooks/*.md   # 23 step-by-step procedures
  <name>/SKILL.md    # one directory per skill: how, architect, arena, interrogate,
                     # swarm, unslop, deslop, setup-pstack, correct, ketchup,
                     # ketchup-video, statechart, poteto-help, 20+
                     # principle-* skills, and the rest
  <name>/scripts/    # optional TypeScript tooling (statechart, show-me-your-work, poteto-mode)
automations/
  benny/             # dormant Hermes cron job pack for Slack issue reports (not registered)
  make-bot-ui/      # dormant Grok Bot page builder, hardened bind and token (not registered)
docs/
  guide/             # 10-page guide plus images/
  harness/           # claude-code.md: Hermes names mapped to Claude Code names
assets/logo.png
scripts/
  check_refs.py      # links, skill refs, frontmatter, em dashes, Cursor leftovers
  check_version.py   # plugin.yaml version bump
  check_upstream.py  # every upstream file has a local counterpart
```

## Editing rules

- **SKILL.md frontmatter** must have: `name`, `description` (≤60 chars, one sentence, period at end), `version`, `author`, `license`, `platforms`, `metadata.hermes.tags`, `metadata.hermes.related_skills`.
- **Cross-references** between skills use `pstack:<name>` (e.g. `pstack:how`, `pstack:architect`).
- **Playbook references** use `skill_view(name='pstack:poteto-mode', file_path='playbooks/<name>.md')`.
- **Hermes tools** to reference: `terminal`, `search_files`, `read_file`, `write_file`, `patch`, `delegate_task`, `web_search`, `web_extract`, `browser_navigate`. Use `delegate_task` for subagents, `session_search` for session history, and `cronjob` for scheduled runs.
- **Skills may carry `scripts/`.** Those are TypeScript tooling copied from upstream, not prose. `check_refs.py` skips markdown under a skill's `scripts/`. Keep their `package.json` and tests with them.
- **No em dashes** in any prose. Use periods or commas. This is an unslop rule that applies to the project itself.
- **Every PR bumps `version` in `plugin.yaml`** (semver: patch for fixes and wording, minor for new skills or playbooks, major for breaking renames). Hermes only updates installed plugins when the version increases. CI runs `scripts/check_version.py` and fails the PR otherwise.

## Upstream sync

Every upstream pstack file must keep a local counterpart. Run `python3 scripts/check_upstream.py <upstream pstack dir>` on every sync and keep it green. Renames (for example `agents/poteto-agent.md` to `skills/poteto-mode/worker.md`) live in that script. Per-role model slugs and the `# defaults` rule migration are not ported. Hermes runs one `delegation.model` unless the `advanced-delegation` plugin adds model routes, which `pstack:setup-pstack` names by role.

Some files deliberately differ from upstream, and a sync must keep them unless upstream ships the same fix. The `watch-pr` and `no-comments` fixes come from [backnotprop/pstack](https://github.com/backnotprop/pstack).

- `skills/poteto-mode/scripts/watch-pr/` (`github.ts`, `render.ts`, `github.test.ts`, `cli.test.ts`): a pull request opened from a fork is not attached to the watched stack, and control characters are stripped from printed review paths, authors and comment text ([cursor/plugins#1194](https://github.com/cursor/plugins/pull/1194), closed upstream).
- `skills/no-comments/SKILL.md` and `skills/no-comments/references/comment-sicko.md`: a comment about an outside rule that cannot be checked is kept under `REVIEW` instead of deleted, and a twice-rejected report no longer fails the whole run.
- Worktree cleanup (`skills/poteto-mode/scripts/worktree-audit.sh`, `worktree-remove.sh`, `worktree.test.sh`, `playbooks/worktree-cleanup.md`): any local file holds a worktree, deletion takes only user-picked paths without `--force`, and no other tool's transcripts are read. `skills/poteto-mode/SKILL.md` and `worker.md` require a trusted source or isolation before running project code.
- `skills/statechart/` (`SKILL.md`, `scripts/run.ts`, `scripts/statechart.ts`, tests): Java is preinstalled, never downloaded, and inputs that run code need `--trusted`.

## Adding a skill

1. Create `skills/<name>/SKILL.md` with proper frontmatter.
2. The loader discovers every directory containing `SKILL.md` automatically.
3. Run `python3 scripts/check_refs.py` before every commit.
4. Bump `version` in `plugin.yaml` (minor for a new skill).
5. CI runs the reference checker on every push and pull request, and the version checker on every pull request.

## Adding a playbook

1. Create `skills/poteto-mode/playbooks/<name>.md`.
2. Add a row to the routing table in `skills/poteto-mode/SKILL.md` and to the playbook list in `README.md`.

## What NOT to do

- Don't add Python logic to the plugin beyond the loader. Skills are markdown. Skill `scripts/` are the one exception and stay inside their skill.
- Don't add hooks or tools in `__init__.py`. This plugin registers skills only.
- Don't reference Cursor-specific features (worktrees, /loop, cloud environment, sticky mode).
- Don't write promotional or padded prose. Run unslop on yourself.

## Origin

Adapted from [poteto's pstack](https://github.com/cursor/plugins/tree/main/pstack) for Hermes Agent. The original is a Cursor plugin. This version replaces Cursor's task orchestration with `delegate_task`, removes cloud/worktree assumptions, and reformats everything as Hermes SKILL.md files.
