---
name: arena
description: "Fan out N attempts at one task, pick a base, graft the best."
version: 0.1.0
author: poteto (Hermes adaptation)
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [engineering, workflow]
    related_skills: [pstack:swarm, pstack:principle-separate-before-serializing-shared-state, pstack:principle-redesign-from-first-principles, pstack:principle-prove-it-works]
---

# Arena

Spawn N parallel candidates at the same task, pick a base, and graft the strongest parts of the losers into it. Use it for `/arena`, "arena this", "throw it in the arena", or when one attempt at a non-trivial artifact would lock in the wrong shape. Run only when the operator invokes `/arena` or asks for `pstack:arena`.

Open a todo list with the `todo_list` tool, one entry per phase (Frame, Fan out, Cross-judge, Pick, Graft, Verify), before launching anything.

## Phase A: Frame

Every candidate gets the same prompt, so the prompt is the contract.

1. State the artifact each candidate is producing.
2. Derive the rubric, 3-6 concrete gradeable criteria for what success looks like on *this* task. It is the picker's tool in Phase D. Candidates only see the task.
3. Pick N, at least two. When the `option` list of `delegate_task` includes two or more `pstack-panel-*` routes (set up by `pstack:setup-pstack`), assign the candidates to those routes in turn. Set each candidate's `option` to its route, so the candidates differ by model. With more candidates than panel routes, the routes repeat. Otherwise omit `option`, and the candidates differ by prompt angle and by sampling, not by seat. Give each candidate a different starting angle in its brief (for example the simplest design, the most extensible one, the one that reuses the most existing code), and repeat one angle when the work is generation-bound, not judgment-sensitive. Spawn more for multiple design directions. Pick each subagent's reasoning level per the DELEGATION section of `pstack:poteto-mode`.
4. Give each candidate its own output location (a `git worktree add` under the scratch directory where the task is code, otherwise `/tmp/arena-<slug>/candidate-<n>/`), per `pstack:principle-separate-before-serializing-shared-state`.

## Phase B: Fan out

Spawn all N workers in one `delegate_task` call with multiple tasks. The first line of each brief is `Read <abs path of the skills/poteto-mode folder>/worker.md before anything else.` Each brief carries the task, the path to the shared grounding, its own output path, its angle, and instructions to produce the artifact and a short rationale naming the alternatives it considered and what it rejected.

If a candidate produces no output, proceed with N-1 and note the dropout.

## Phase C: Cross-judge

After all Phase B candidates complete, spawn one read-only judge with `delegate_task`. The judge has not seen the candidates' rationales, only their output paths labelled by path. Run the judge on a model from another vendor than the parent when one is available. Fable counts as Claude. With routes, pick an `option` whose description names another vendor's model. On the default backend, use `delegation.model` when it is another vendor's model. When no such model is available, or the parent model is unknown, say that the vendor check did not run. While you read in Phase D, the judge scores each candidate, by path label, on each rubric criterion and recommends a base. If the judge fails, skip it and say so.

## Phase D: Pick a base

Read every candidate end to end before picking. Score each against the rubric criterion by criterion, not on holistic feel, and compare with the cross-judge when Phase C ran one. Agreement on the base confirms the pick. Disagreement means one of you is biased or the rubric was ambiguous. Read both rationales before deciding.

Pick the base a future maintainer can extend most easily without breaking invariants. When two feel tied, prefer the cleaner boundary or smaller API, per the Laziness Protocol in `pstack:poteto-mode`.

## Phase E: Graft

Walk each losing candidate once more for what is worth porting into the base, usually one or two things per candidate, not most of it. Fold each graft in by hand, per `pstack:principle-redesign-from-first-principles`, so the result stays coherent under one mental model. Don't paste mechanically.

If the candidates converge on one shape, that is strong agreement. Note it and ship the consensus shape. No graft is needed. If they wildly diverge, Phase A was under-specified. Reframe and re-run rather than averaging the divergence.

## Phase F: Verify

Verify the synthesized artifact like any other output, per `pstack:principle-prove-it-works`. If verification finds a problem the arena missed, either Phase A was wrong (re-frame and re-run) or a candidate caught it and you missed the graft (go back to Phase E). Don't paper over it.

## Outputs

One synthesized artifact, with a short synthesis note alongside naming the base and why, the cross-judge's verdict or that Phase C skipped the judge, each graft with its source candidate, what was rejected and why, any convergence or dropouts, and the verification result.
