### Bug fix

**You own this task. Plan, review, verify.** Delegate investigation and the fix to `delegate_task` subagents, stay in the lead.

Be scientific. Every shipped line traces to runtime evidence. Belt-and-suspenders that "might help" is a hypothesis, not a fix. It does not ship. When evidence refutes a hypothesis, revert what it motivated. The smallest change the evidence justifies ships, nothing more.

1. Reproduce it yourself on the matching surface (`terminal` for a CLI or test, `browser_navigate` and the browser tools for a UI), even when a debug or instrumentation protocol says to ask the user to reproduce. Ask the user only with a stated, specific reason you cannot reach the target, and only after driving it as far as it goes. If it won't reproduce directly, synthesize the trigger, tighten conditions, or instrument until it fires.
2. Binary-search the cause. Form the candidate hypotheses, then rule them out until one survives. Seed them with a trace of the affected subsystem (`search_files`, `read_file`) and `pstack:why` for regression history. Each pass, take the split that cuts the most remaining problem space, get runtime evidence, eliminate. When program state is unclear, add instrumentation or logging and read it as the code runs. Don't guess. If none survive, your model is wrong, so re-read. **Grep every caller** of the function you are about to touch: one guard in the shared path beats a guard in every caller. Drive a long or stubborn hunt with `cronjob` or the Autonomous run playbook (`skill_view(name='pstack:poteto-mode', file_path='playbooks/autonomous-run.md')`). Confirm the surviving *mechanism* with runtime evidence before step 3's `architect` or an `interrogate` fan-out.
3. Plan the fix. If it crosses a function boundary, `pstack:architect` first. Delegate implementation to a `delegate_task` subagent with a specific scope and the evidence trail.
4. Verify on the same surface, same command, same input. The original repro now passes and nothing adjacent breaks. "Inconclusive" or wrong-surface is not a pass. Flag it. Unit tests show branch behavior, not bug absence.
5. Stage the commits so the failing repro lands before the fix in git history, so a reviewer can check out the first commit and see it fail. See `pstack:tdd` for the failing-test-first cadence when the bug has a cheap local test path. Skip it when the test would be expensive, integration-heavy, or unclear. This is the canonical **sequence-verifiable-units** principle skill, the failing test first and the fix on top.
6. Run **Opening a PR** (`skill_view(name='pstack:poteto-mode', file_path='playbooks/opening-a-pr.md')`).

**Reply:** what was broken, root cause, fix, how you verified. Paste failing-then-passing repro output verbatim.
