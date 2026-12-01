# pstack in Claude Code

The skills in this plugin use Hermes Agent names. In Claude Code, read this file once per session, then map each Hermes name in a skill with the tables below. `<pstack>` means the folder that holds `skills/` and `docs/`. If a Hermes field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

## Tools

| Hermes | Claude Code |
| --- | --- |
| `delegate_task` | `Agent`. One `delegate_task` call with several tasks becomes several `Agent` calls in one message. |
| `clarify` | `AskUserQuestion`. In `-p` mode it is absent, so ask in plain text. |
| `todo` | `TodoWrite` if the session offers it. Otherwise keep the list in your reply and update it at each phase. |
| `skill_view(name='pstack:<name>')`, `skill_view(name='pstack:<name>', file_path='<file>')`, or "load `pstack:<name>`" | `Read` `<pstack>/skills/<name>/SKILL.md` (or `<pstack>/skills/<name>/<file>`) and follow it. The `Skill` tool refuses most pstack skills. When you tell the user to type it, write `/pstack:<name>`. |
| `terminal` | `Bash` |
| `read_file`, `write_file`, `patch` | `Read`, `Write`, `Edit` |
| `search_files` | `Grep` and `Glob`. Use `Bash` with `rg` when the session has neither. |
| `web_search`, `web_extract` | `WebSearch`, `WebFetch` |
| `session_search` | Read the transcripts named under Paths. Search them with `Grep`. |
| `cronjob`, `hermes cron` | No equivalent. See Hermes-only features. |

## Subagent fields

| Hermes | Claude Code |
| --- | --- |
| A `delegate_task` brief | The `Agent` `prompt`. Keep the brief self-contained. |
| `subagent_type` omitted | `subagent_type: "general-purpose"` |
| Read-only delegate (tools limited to `search_files` and `read_file`) | `subagent_type: "Explore"`. It keeps `Bash`, so the brief also says "do not edit files", and you check `git status` afterward. |
| Writing delegate | `general-purpose`. It keeps the session's MCP servers. |
| A delegate that works in its own git worktree | `isolation: "worktree"`. Name the branch or commit the worker checks out. |
| A delegate that works in the current checkout | Omit `isolation`. |
| A brief that names a base branch | Tell the worker to check out that branch first. |
| Background delegates | Omit `run_in_background`. Subagents run in the background by default and notify you when they finish. |
| A follow-up to an earlier delegate | Spawn a new agent and paste the earlier result into its brief. |
| Paths to attach | List the paths in the brief. |

## Models

Hermes runs every delegate on one `delegation` setting unless the `advanced-delegation` plugin adds model routes. This plugin has no per-role model table. Claude Code's `Agent` tool has no `option` parameter, so skills omit it there.

| Hermes | Claude Code |
| --- | --- |
| `delegation.model` set to a Claude model, such as `claude-opus-5-5` | `model: "opus"`. `model` takes only `opus`, `sonnet`, `haiku`, `fable`. |
| `delegation.model` set to a non-Claude model | Omit `model` so the agent runs on the session model, and say so. |
| `delegation.model` empty, or `inherit-parent` | Omit `model`. |
| `delegation.reasoning_effort` (`xhigh`, `high`, `medium`) | `effort` with the same value, on every `Agent` call that spawns a delegate. |

## setup-pstack

Claude Code has no `hermes config`. Claude Code loads every `.md` file in `~/.claude/rules/` into each new session, so `pstack:setup-pstack` writes its choices there instead. Follow its steps with these changes:

- Load current state. Read `~/.claude/rules/pstack-models.md` if it exists, and take its `# budget` and `delegates` lines as the current choices.
- Detect. The detected models are the `model` values that the `Agent` tool schema lists, each with an effort from its `effort` values.
- Write. Write `~/.claude/rules/pstack-models.md` with no frontmatter, a `# budget` line with the chosen label, and one `delegates: <model> <effort>` line, such as `delegates: opus xhigh`, or `delegates: inherit-parent`. Overwrite the whole file. Never put these lines in `CLAUDE.md` or `AGENTS.md`.
- Verify. Read the file back instead of running `hermes config get`.

## Paths

| Hermes | Claude Code |
| --- | --- |
| `~/.hermes/skills/`, `~/.hermes/profiles/<profile>/skills/`, a project's skills directory | `~/.claude/skills/`, `.claude/skills/` |
| `~/.hermes/plugins/`, `plugin.yaml` | `~/.claude/plugins/`, `.claude-plugin/plugin.json` |
| `AGENTS.md` and other always-applied rules | `CLAUDE.md`, or `AGENTS.md` when no `CLAUDE.md` exists. The model rule above is the exception. |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. The plugin ships the skills, `docs/guide/`, and `README.md`. Read the local copy and never fetch it. Give the user the URL when they need a link. |
| Session history from `session_search` | `~/.claude/projects/<slug>/<session>.jsonl`. The slug is the workspace path with each `/` and `.` changed to `-`, so `/Users/you/proj` is `-Users-you-proj`. The newest `.jsonl` directly in that folder is the current session. Its `<session>/subagents/` folder holds subagent transcripts. Read only this workspace's folder. |

## Hermes-only features

Claude Code has no Hermes cron jobs, Hermes Kanban, Hermes gateways, or Hermes profiles. When a step needs one, put one line in your reply, `Skipped in Claude Code: <step>. <reason>.`, then go on to the next step. Do not stop, ask, or retry. When a later step needs what the skipped step made, such as a URL or a key, leave a placeholder and name it in the line.

| Hermes | Claude Code |
| --- | --- |
| Hermes cron jobs (`hermes cron`, `cronjob`), including the Benny pack in `automations/benny/` | Skip with the line. |
| Hermes Kanban cards | Skip with the line, or keep the card list in your reply. |
| Hermes gateway messages and Slack delivery targets | Skip with the line. |
| Hermes profiles (`~/.hermes/profiles/<profile>/`) | Use the workspace and `~/.claude/` paths above. Never read another profile's data. |
| A forge PR step (`gh pr create` and similar) | Run the command the step gives. That is not a skip, so write no line. |
