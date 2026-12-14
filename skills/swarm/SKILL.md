---
name: swarm
description: "Fan out parallel workers via delegate_task, drain, report."
version: 0.1.0
author: poteto (Hermes adaptation)
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [engineering, workflow]
    related_skills: []
---

# Swarm

Fan out N parallel `delegate_task` workers, drain them, and return one report.

## When to Use

When a task decomposes into independent slices that can run concurrently: reviewing multiple files, checking multiple services, exploring multiple subsystems, running the same analysis with different parameters, racing alternatives, or running a gauntlet.

## Start

Open a `todo` list with one entry per phase before launching anything.

1. Frame
2. Fan out
3. Aggregate
4. Report

## Phase A: Frame

1. State the done predicate and the artifact or report the swarm must return.
2. Choose the shape:
   - **Partition**: each worker covers a distinct slice (files, modules, endpoints). No overlap.
   - **Race**: all workers cover the same brief independently.
   - **Mix**: some workers partition, some race. Use when part of the work benefits from redundancy.
   For a race or mixed shape, declare the selection rule before spawning: `first pass`, `rank all`, or `best-of`.
3. Set N. Match it to the number of slices (partition) or the redundancy you want (race). When the `option` list of `delegate_task` includes `pstack-worker` (set up by `pstack:setup-pstack`), set each worker's `option` to it. For a model race with two or more `pstack-panel-*` routes in the list, give each arm its own panel route, named up front. Otherwise omit `option`. On the default backend, a model race then means changing `delegation.model` between runs. Under `model_map` with fewer than two panel routes, tell the user that a model race is not possible with these routes.
4. Give each worker its own writable output when it writes, such as its own file or git worktree (`pstack:principle-separate-before-serializing-shared-state`). When workers verify or measure commits, each brief names the exact SHAs. A measurement brief also names the method (sample count, what one sample is, order). The worker records both in its result.

## Phase B: Fan out

Spawn all workers in one `delegate_task` call with multiple tasks. Every brief stands alone and includes:

- **Goal**: what this worker produces
- **Scope**: exactly what subset it covers (file list, module, endpoint, race arm)
- **How to verify**: how the worker checks its own work
- **Report format**: `PASS`, `ISSUES`, or `BLOCKED` with evidence (file paths, output, error messages). A worker that can prove a defect reports `ISSUES` and lists every issue it can prove, not only the first.

Workers must not depend on each other's output. If a worker drops out, proceed with N-1 and note it.

## Phase C: Aggregate

Read the terminal results. Drop a result that does not record the SHAs and method its brief names, and rerun that worker once. After a second miss, record a gap. A gap does not count as a pass.

- **Partition**: every required slice needs a result. A missing slice is a gap.
- **Race**: apply the selection rule declared up front.
- Flag every `BLOCKED` worker with what blocked it and whether it matters.

Do not paste raw worker dumps.

## Phase D: Report

Return one consolidated in-chat report:

- **Summary**: pass or fail, coverage (N/N slices or N workers agreed), and the race rule when used
- **Table**: worker | slice | status | key finding
- **Issues**: merged, deduplicated, ordered by severity, one line each
- **Gaps**: slices with no result, dropouts, and blocked workers
