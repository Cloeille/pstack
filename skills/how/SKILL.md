---
name: how
description: "Use to explain how code works, with walkthroughs."
version: 0.2.0
author: poteto (Hermes adaptation)
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [engineering, workflow]
    related_skills: []
---

# How

Explore the codebase to answer "how does X work?" questions.

If the scope is ambiguous, state your interpretation and explore. The user can redirect.

## 1. Explain

Spawn one `delegate_task` subagent that explores and explains in one pass. When the `option` list of `delegate_task` includes `pstack-strongest` (set up by `pstack:setup-pstack`), set its `option` to that route, because the explanation is judgment work. Otherwise omit `option`. `delegate_task` takes no tool list, so the brief below tells the subagent not to edit files. Give it the user's question and this brief:

> You are writing an architectural explanation for a senior engineer. Explore the codebase and write an explanation that a senior engineer unfamiliar with this area could read and walk away with a solid mental model. They should understand the architecture well enough to start working in it confidently. Do not edit files. Only read and search.

## 2. Present

Present the subagent's output. Light edits for clarity or context from the conversation are fine. Do not substantially rewrite it.
