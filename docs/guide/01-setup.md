# Set up pstack

> Originally by [poteto](https://github.com/poteto) for [Cursor pstack](https://github.com/cursor/plugins/tree/main/pstack). Adapted for Hermes Agent.

In this page you install the plugin, pick which models pstack uses, and run your first task. Setup is one command plus a short conversation.

## Install the plugin

pstack needs Hermes 0.22.5 or newer. Install it with the Hermes CLI:

```text
hermes plugins install pstack --enable
```

Hermes confirms the plugin is installed.

## Pick your models

Load the setup skill:

```text
load pstack:setup-pstack
```

[`pstack:setup-pstack`](../../skills/setup-pstack/SKILL.md) reads your current Hermes config, detects the models you can route to, and asks for a reasoning budget. It also offers to install the official `advanced-delegation` plugin, which lets each subagent run on its own model.

With the plugin, setup maps each pstack role to its own model route. The routes are `pstack-worker`, `pstack-strongest`, and, for a panel, two or more `pstack-panel-*` routes. `pstack:poteto-mode` sends code delegates to `pstack-worker` and the hardest changes and judgment to `pstack-strongest`. When setup turns routes on and you have no default route, a task that names no route runs on `pstack-worker`. Setup merges these routes into `delegation.backends.model_map.options` and keeps the routes you already have. To edit them later, run `hermes delegation config`.

Without the plugin, setup writes one delegate model (`delegation.model`, `delegation.provider`, `delegation.reasoning_effort`). If routes were on and you do not want the plugin enabled, setup switches delegation back to the default backend first. Pick `inherit-parent` to keep delegates on your chat model. A rerun overwrites the same keys. To go back to the default, run `hermes config unset delegation.model`.

With two or more `pstack-panel-*` routes, `pstack:arena` and `pstack:interrogate` run their panel members on those routes, so members run on different models. `pstack:architect` gets the same through `pstack:arena`. On the default backend, Hermes runs every delegate on the one delegation model, and panels get their independence from separate subagents and distinct prompts. For a multi-model panel there, change `delegation.model` between runs.

## Accept the verification offers, or don't

At the end of setup, `pstack:setup-pstack` looks for a way to prove app behavior in your project, either a `verify-*` skill or an existing harness. If it finds neither, it offers once to generate one with [`pstack:create-verification-skill`](../../skills/create-verification-skill/SKILL.md).

Say yes and it writes `verify-<app>/` in the project's skills directory, a project-local skill that teaches agents to drive your app the way a user does. It proves the skill works once before handing it over. Say no and setup moves on. You can run `pstack:create-verification-skill` yourself any time. [Verify and ship](./06-verify-and-ship.md#create-a-project-verification-skill) covers it in depth.

If you're new to pstack, say yes. An agent that can check its own work keeps going until the check passes. An agent that can't hands every result back to you to check by hand. Of everything in this guide, the verification skill pays off the most.

Then setup offers once to generate a formal verification skill with [`pstack:create-formal-verification-skill`](../../skills/create-formal-verification-skill/SKILL.md), unless the project already has one. Tests check the cases someone thought to write. A formal verification skill checks one key property of your code, such as "a job never runs twice at once", in every case within a stated scope. Say yes when your code has concurrency, retries, a state machine, or a parser, where a bug is costly and tests rarely reach the case that breaks. Otherwise say no, and run it later if that changes. [Verify and ship](./06-verify-and-ship.md#prove-a-property-with-a-formal-verification-skill) covers it.

After setup, start a new chat. The model configuration applies to new sessions.

## Keep the cost in check

pstack spends extra tokens on subagents and review panels. That's the price of the rigor. To spend fewer:

- Rerun `pstack:setup-pstack` and pick a smaller reasoning budget or cheaper models. A strong model in the main chat with cheaper, faster models in the code roles is a good split.
- Let a role inherit the parent model so it runs on the chat's own model.
- Ask `pstack:arena` for fewer candidates. With panel routes, `pstack:interrogate` runs one adversary per route, so fewer routes run fewer adversaries. Keep at least two.
- Save `pstack:poteto-mode` for work that needs rigor. A small, obvious edit doesn't.

## Run your first task

Pick something real but small, and describe it the way you'd describe it to a colleague:

```text
load pstack:poteto-mode add a --json flag to this command. text output stays byte-identical. verify both.
```

Watch the todo list. Its first items are the matched playbook's steps copied in, the Feature playbook for this prompt.

From here you can type normal follow-ups. `pstack:poteto-mode` is sticky. It stays on for the conversation until you opt out by saying so.

Next: [Route work through `pstack:poteto-mode`](./02-poteto-mode.md).
