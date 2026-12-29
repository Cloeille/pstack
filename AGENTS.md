# AGENTS.md

This repository is upstream [pstack](https://github.com/cursor/plugins/tree/main/pstack) adapted to Hermes Agent. Other people install it from the Hermes catalog.

## The one rule

A file differs from upstream only where Hermes itself needs it. Do not reword, extend or trim upstream text. To change a skill's behavior, send the change upstream.

- `UPSTREAM` pins the upstream commit.
- `scripts/hermes_mapping.py` holds renames that apply to every file, such as `AskQuestion` to `clarify`.
- `ADAPTATIONS.yaml` lists every other difference, with a category, a reason and, for a catalog review request, the link to the review. Add an entry only for a Hermes reason.

## Sync with upstream

1. Put the new upstream sha in `UPSTREAM`.
2. Run `python3 scripts/check_drift.py --write`. It rewrites every mapped file.
3. For each edit that no longer matches, port the upstream change, then fix the entry. For a `rewritten` file, port the change by hand, then update both hashes.
4. Run the checks below.

## Checks

CI runs these on every push and pull request. They need PyYAML.

```bash
python3 scripts/check_refs.py
python3 scripts/check_drift.py
python3 scripts/check_house.py
bash scripts/test_guards.sh
python3 scripts/check_version.py origin/main   # pull requests only
```

Every pull request raises `version` in `plugin.yaml`, because Hermes updates an installed plugin only when the version increases.

## Layout

- `__init__.py` registers every `skills/<name>/SKILL.md` as `pstack:<name>`. The plugin has no tools or hooks.
- `automations/` holds dormant packs that the loader does not register.
- `docs/guide/` is the user guide. `docs/harness/claude-code.md` maps Hermes names to Claude Code names.
- `scripts/release.sh` tags a release and opens the catalog pull request.
