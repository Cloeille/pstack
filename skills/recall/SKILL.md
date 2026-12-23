---
name: recall
description: "Use before resuming work to rebuild recent context."
version: 0.1.0
author: poteto (Hermes adaptation)
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [engineering, workflow]
    related_skills: []
---

# Recall

**Before you start or resume work, you rebuild the user's recent working context and hand back a tight capsule of where things stand now and what to do next.**

Keep it tight and on-topic. Read only what the in-scope threads need, then stop.

Your context lives in two records. Your own chat history holds what you did and decided. The shared record holds everything that happened around the same code under other names: the symptoms users keep reporting, the fixes that shipped and got reverted, the errors still firing in prod. That second record lives in source control, the issue tracker, chat and issue channels, long-form docs, and error tracking. A feature with a long bug tail keeps most of its story there, so don't reconstruct it from your transcripts alone.

Hermes may also run a memory provider, a third record that keeps deduplicated facts across sessions (decisions, preferences, project facts). Run `hermes config get memory.provider` with `terminal`. An empty value, `Config key not set`, or an error means no provider and no memory steps. Any other value is the provider name (for example `hindsight` or `mem0`). Find that provider's tools in your tool list: one searches stored facts. The built-in `memory` tool and `session_search` ship with every install and are never the provider, so never use them for these steps. If the provider ships its own skill, follow it for that provider's pitfalls.

Search your own chat history with the `session_search` tool: a query, or a `session_id` plus `around_message_id` to read context around a known message. It only reaches the current Hermes profile's session history, never another profile's.

1. Classify, then route. One specific prior chat to resume is the `session-pickup` playbook, not this. Turning habits into a durable skill is `automate-me`. A human-readable summary of your work is a different task. Recall loads working context across recent chats before you act. If the user already gave you a full state capsule (paths, branch, the change), use it and skip the mining.
2. Lock the scope before searching. Pin the window ("recent" is a real range, default the last 7 days), the topic if named, and the Hermes profile (default the active one. Never read another profile's sessions without being asked). State the scope back. Never quietly turn "all" into "recent N".
3. Query the memory provider first, if there is one. Run its search tool with the topic and the repo name, two or three narrow queries, and read any memory block Hermes already injected. The decisions and open threads it names tell the next step which sessions to read. A search returns the top few paraphrased facts, with no signal that the topic is complete and no PR or branch state, so it seeds the mining and never replaces it.
4. Fan out across your chat history. Spawn parallel `delegate_task` subagents, each taking a slice of the window. When the `option` list of `delegate_task` includes `pstack-worker` (set up by `pstack:setup-pstack`), set each subagent's `option` to it. Otherwise omit `option`. Tell every subagent to query `session_search` with the topic, order candidates by recency, and read only the matching sessions and their relevant regions (`around_message_id`), skipping the current chat plus obvious noise (subagent, eval, and test chats). Each returns the same schema, one block per chat: topic, the user's goal, decisions, open threads, struggles and corrections, and artifacts (PRs, tickets, branches), each citing the session id. For one or two chats, skip the fan-out and search directly. The raw transcripts stay in the subagents. The main thread gets only their findings.
5. Sweep the shared record whenever the topic names a feature, file, subsystem, area, or bug. This is the default, not a judgment call, and "my work on X" does not exempt it. Spawn one `delegate_task` investigator per source, in agent mode because read-only strips MCP access, and ask each "what's the current state, what's been tried and didn't hold, and what are users still reporting". When the `option` list of `delegate_task` includes `pstack-worker`, set each investigator's `option` to it. Otherwise omit `option`. Run them in parallel with the chat-history mining. Null results are findings. Skip an unavailable MCP and say so. Fold what comes back into the brief. Skip this step only for pure activity recall with no named target ("what did I do this week"), where your own history and live state are the entire answer.
6. Verify against live state. Take the PRs, branches, and tickets that the memory provider, the mining, and the sweep surfaced and check them with `git` and `gh`. When the answer hinges on what an agent actually did (the tools it ran, files it read, errors it hit), read the full transcript, not just a trimmed local copy.
7. Write the brief to the contract below. Group by thread. Stay on the named topic.

## Output contract

Lead with the capsule, then the thread status, then the problems, then the next move. Deeper detail goes below or gets cut.

- **Capsule.** At most 5 bullets. What this work is and where it stands overall.
- **Threads.** One line each, prefixed with exactly one status tag: `[merged #N]`, `[open PR #N]`, `[in flight <branch>]`, `[verified, uncommitted]`, `[reverted #N]`, or `[planned, not started]`. A thread with no tag is not done yet, so tag it.
- **Problems.** At most 5, the recurring ones. Include the symptoms users keep reporting and any fix that shipped and was reverted, so the next attempt starts where the last one failed.
- **Next move.** The single most useful next action, concrete.

An adjacent feature or ticket stays out unless it blocks this one. When the capsule and thread lines outgrow a screen, cut detail before you cut threads. Write the brief through the **unslop** skill, cite chat findings by session id, memory facts by provider (plus the date when the result has one), and shared-record findings by their source (PR #, ticket ID, chat permalink, error-tracker issue), and sanitize private context before any public output.

**Reply:** the brief, to the contract above.
