---
name: setup-benny
description: Configure Benny and prepare its triage and repro automations. Use when installing Benny or changing its Slack, tracker, repository, routing, control, model, or budget settings.
disable-model-invocation: true
version: 0.1.0
author: poteto (Hermes adaptation)
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [automation, benny]
    related_skills: []
---

# Set up Benny

Benny ships as a dormant automation pack inside pstack. The plugin loader registers only the top-level `skills/` directory; this file and the two operational files are not registered skills.

The human enters setup by pointing Hermes at the pack's `FOR_AGENTS.md`. The bootstrap flow copies the whole pack into the target repository, then reads this file directly at `.hermes/automations/benny/skills/setup-benny/SKILL.md`.

Benny needs external configuration and two live Hermes cron jobs (`hermes cron create` or the `cronjob` tool). A Kanban board works instead when the user wants card-driven runs.

Do not create or update an automation until the user explicitly asks. Never put a secret value in plugin files, prompts, or committed configuration.

## 1. Copy the pack and enable shared pstack skills

Do this before asking for Benny configuration and before creating any cron job.

Ask which repository will run the automations. The source pack is the directory containing `FOR_AGENTS.md`. The destination is `<target-repository>/.hermes/automations/benny/`.

Merge the entire source pack into the destination:

1. Create the destination when it is absent.
2. Copy every source file to the same relative path.
3. Preserve destination-only files. Never delete unrelated files during install or refresh.
4. Keep user-owned configuration, feature maps, and routing maps outside the destination. Never overwrite them.
5. When an existing source-managed file differs, inspect the diff and merge without discarding local edits. If ownership is ambiguous, stop and ask before replacing it.
6. Verify that the destination contains `FOR_AGENTS.md`, this setup file, both operational files, their references, and the templates.

If this file is already being read from the target destination, treat the copy as complete and run the same verification before continuing.

Install pstack for the Hermes profile that will run the cron jobs (`hermes plugins install` for this plugin, then enable it). Cron jobs run with that profile's skills, so no per-repository settings file is needed. Skip any `.cursor/settings.json` step from upstream.

Start a fresh Hermes session on the cron profile. Verify that these shared pstack skills resolve with `skills_list` or `skill_view`:

- `why`
- `tdd`
- `unslop`
- `principle-separate-before-serializing-shared-state`
- `principle-minimize-reader-load`
- `principle-guard-the-context-window`
- `principle-sequence-verifiable-units`
- `principle-fix-root-causes`
- `principle-prove-it-works`

Do not count a skill loaded earlier in the current session. The check must show that a fresh session on the cron profile sees pstack.

If the plugin is not installed or any shared dependency does not resolve, stop and explain the failure.

The Benny files are read directly from `.hermes/automations/benny/`. Do not expect its `SKILL.md` files to appear in `skills_list`. To make them skills anyway, copy each skill directory into the profile's skills directory.

Tell the user that `.hermes/automations/benny/` and any referenced secret-free configuration must be committed before either job is enabled. Do not commit them unless the user asks.

Once this check passes, cron prompts may read the committed operational files by their stable repository-relative paths. They must not embed a plugin cache path or copy the file contents.

## 2. Adapt the configuration

Open these copied examples:

- `../../templates/configuration.example.yaml`
- `../reproduce-and-fix-issues/references/feature-map.example.md`

Create user-owned copies outside `.hermes/automations/benny/`. These are configuration files, not pack files. Example locations:

- Project config, such as `.hermes/benny/configuration.yaml`
- Project feature map, such as `.hermes/benny/feature-map.md`
- Project routing map, such as `.hermes/benny/routing.md`
- User config, such as `~/.config/benny/configuration.yaml`
- User feature map, such as `~/.config/benny/feature-map.md`

Fill one feature-map section for every user-facing feature the automation may reproduce. Keep it at the user point of view. Do not freeze implementation details or current code paths in the map.

Do not edit the copied examples. Pack refreshes may update source-managed files after conflict review, but they must never touch the user-owned copies.

Prefer committed, secret-free files in the target repository when a fresh automation checkout must read them. Otherwise paraphrase the required values into the live prompt. Reference a repository file only after the built-in `/automate` skill confirms that the file is committed in the repository where the automation runs.

Use stable repository-relative paths for committed pack and configuration files. Never reference the plugin source directory or a plugin cache path from a live automation.

## 3. Fill the required choices

Ask for or confirm:

- Source Slack channel ID
- Optional operations or status channel ID
- Repository URL and default branch
- Triage identity or Slack user ID
- Issue tracker type, team, project, labels, and intake status
- Tracker adapter skill or MCP actions
- Optional routing map path
- Required control skill name
- Required user-facing feature-map path
- Status emoji strings
- Pull request URL format
- Polling and effort budgets
- Model slug for triage, repro, code work, and media review

Use only model slugs the user's Hermes provider lists. Do not guess a slug and do not carry over a private default.

The source channel, triage identity, repository, tracker adapter, control skill, and feature map must be explicit. Fail setup if any required value stays ambiguous.

Use `pstack:unslop` on the final automation names, descriptions, and prompt shims before saving them.

## 4. Check integration capabilities

The triage automation needs:

- Read access to the configured source Slack channel and its threads
- Thread-reply access in that channel
- Attachment metadata and file download access when reports include media
- Search, read, create, and update access through the configured issue-tracker adapter

The repro automation needs:

- Read access to the source thread
- Thread-reply access in the source channel
- Optional post and edit access in the configured operations channel
- Repository read and history access
- A pull request action that can open a draft pull request
- The configured control-adapter skill

Prefer the configured Slack tools or gateway for reads and posts. The optional `BENNY_SLACK_BOT_TOKEN` may fill a narrow gap such as editing one operations status message or downloading an attachment. Store the value in a secret manager or environment, not in YAML.

Do not use undocumented integration endpoints.

## 5. Prepare the routing map

If the user wants reroutes or owner pings:

1. Copy `../triage-issue-reports/references/routing.example.md` outside `.hermes/automations/benny/`.
2. Replace every placeholder with public or organization-local values.
3. Keep owner pings off by default.
4. Allow a ping only for a configured feature owner or a confirmed likely regression author.

If no routing map is configured, triage may classify a report but must not guess a destination or owner.

## 6. Verify the control adapter

Read `../reproduce-and-fix-issues/references/control-adapter.md` and the user's completed feature map.

Confirm that the named skill can:

- Bring up the target app
- Navigate every mapped feature through the real UI
- Exercise mapped states through declared adapter actions
- Inspect state without forcing the result
- Capture screenshots
- Start and stop a recording
- Clean up its processes and temporary data

If any capability is missing, leave the repro automation disabled. It must fail closed rather than claim a reproduction it did not perform.

## 7. Prepare the cron jobs

Ask whether this is first-time creation or configuration of existing cron jobs. List existing jobs first (`hermes cron list`) and never create a duplicate.

Read `../../FOR_AGENTS.md` from the copied pack as the primary user-intent source. Use it to understand the two triggers, tools, instructions, outcomes, and shared rules.

Hermes cron jobs are time-driven, not event-driven. Choose one trigger path with the user:

- Poll: a cron job every few minutes reads the configured source channel for new top-level reports that have no Benny verdict yet, and starts one run per report.
- Gateway event: the Slack gateway receives the report and starts the run, when the user's gateway supports it.
- Kanban: one card per report, claimed by a worker that reads the operational file.

Create one job at a time. For each job:

1. Read the matching copied prompt template as secondary source material.
2. Turn `FOR_AGENTS.md`, the finished Benny configuration, and the template intent into a complete prompt.
3. Tell the prompt to read and follow its exact committed operational file under `.hermes/automations/benny/` by repository-relative path. Do not copy the file contents into the prompt.
4. Confirm that the copied pack and referenced configuration are committed in the repository the job runs in, or set the job's `workdir` to that checkout.
5. Show the user the job name, schedule, prompt, and delivery target. Create it only after the user approves.

Triage job intent:

- Name `benny-triage`.
- Read and follow `.hermes/automations/benny/skills/triage-issue-reports/SKILL.md` for every run.
- Handle each new top-level report in the configured source Slack channel.
- Read the triggering thread and reply only inside it.
- Use the configured issue-tracker integration.
- Classify, inspect evidence, trace cause, dedupe, and create only clear new bugs.
- End one thread-only verdict with the configured `[benny:bug]`, `[benny:performance]`, or `[benny:other]` marker and optional tracker URL.
- Never post a source-channel root message.

After the triage job is created and approved, repro and fix job intent:

- Name `benny-reproduce`.
- Read and follow `.hermes/automations/benny/skills/reproduce-and-fix-issues/SKILL.md` for every run.
- Handle the same new top-level reports in the configured source Slack channel.
- Use the configured repository and default branch.
- Read the source thread and reply only inside it.
- Include pull request creation and the configured tracker, control-adapter, and feature-map requirements.
- Wait for a trusted triage marker before acting.
- Reproduce the exact symptom twice through the mapped real UI and capture evidence.
- Verify an existing fix without authoring over it.
- Attempt an optional bounded fix only after confirmed repro, then open a draft pull request when proof and checks pass.
- Never post a source-channel root message.

### Existing jobs

Validate configuration, routing, control-adapter, and feature-map first. Then update each existing job with `hermes cron edit` or the `cronjob` tool (update action), changing only the prompt path, schedule, workdir, and delivery target. Do not create replacements or duplicates.

### Creation boundary

Create or edit a job only after the user explicitly asks. Pause both jobs (`hermes cron pause`) until the thread-safety test passes after the last save.

## 8. Test thread safety

Use a test channel or a harmless test report.

Before testing, confirm that `.hermes/automations/benny/` and every referenced secret-free configuration file are committed on the branch used by the automation checkout. Confirm that both cron prompts point at their exact committed operational files. If any check fails, stop. Tell the user that the automation cannot be enabled yet.

Verify:

1. Triage stores the root `thread_ts` and posts exactly one verdict as a reply.
2. The verdict contains one configured marker.
3. Repro accepts the marker only from the configured triage identity.
4. Repro keeps the same immutable source coordinates.
5. No source-channel root message appears.
6. A `delegate_task` worker cannot use any Slack write action.
7. Missing coordinates, a deleted parent, or a failed preflight produces no post and no tracker issue.

Resume both jobs only after all seven checks pass.
