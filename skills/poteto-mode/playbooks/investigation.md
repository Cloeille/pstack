### Investigation

**You own the answer. Plan, route, write.** Investigation requests are read-only. They produce a cited explanation or a recommendation, not a code change. For "How does X work?", "Why was Y built this way?", "Should we do X or Y?".

1. Trace the code the question is about. `search_files` and `read_file` the real flow end to end, and follow calls until the picture is complete. For motivation questions, also route through `pstack:why`. Use `web_search` and `web_extract` for external APIs or specs.
2. Throughput checkpoint stays one line: `throughput checkpoint: n/a, read-only investigation`.
3. Produce the output: Overview (one paragraph), Key Concepts (named types, knobs, protocols), How It Works (the actual flow with file:line references), Where Things Live (table of files and roles), Gotchas (non-obvious behavior, limits, easy mistakes). For a decision between alternatives, give a recommendation with a tradeoffs table instead.
4. Apply `pstack:unslop` to the reply. Every sentence earns its place with a fact or a file reference. No stubs, no TODOs, no "next steps" unless a plan was asked for.

No PR, no babysit, no `architect` unless the investigation precedes a code change. If it does, hand back to the user and re-route to Bug fix or Feature. If you find yourself wanting to fix something, note it in Gotchas and move on.

**Reply:** the investigation output. For "are we sure?" answers, include your real judgment with reasons. Push back if the premise is wrong (see Autonomy).
