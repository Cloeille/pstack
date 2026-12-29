#!/usr/bin/env python3
"""Fail when the port differs from upstream pstack beyond the Hermes mapping and ADAPTATIONS.yaml.

expected file = upstream file at the sha in UPSTREAM, mapped by hermes_mapping.py, plus the listed exact edits.
Any other byte in the port is drift.

Usage: check_drift.py [--upstream-dir DIR] [--write]
  --upstream-dir  a cursor/plugins checkout at the pinned sha, cloned there if DIR does not exist (default: a temporary clone)
  --write         rewrite the port's files from upstream (for a sync)
"""
import argparse, difflib, hashlib, re, subprocess, sys, tempfile
from pathlib import Path

import yaml

import hermes_mapping

ROOT = Path(__file__).resolve().parents[1]
REPO = "https://github.com/cursor/plugins"
CATEGORIES = {"hermes-tool", "hermes-plumbing", "hermes-frontmatter", "catalog-review"}
KINDS = {"port-only", "rewritten", "removed", "moved"}
DESLOP = "cursor-team-kit/skills/deslop/SKILL.md"
errors = []


def git(*args, cwd=None):
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout


def fetch(sha, into):
    git("clone", "--quiet", "--filter=blob:none", "--no-checkout", REPO, into)
    git("sparse-checkout", "set", "pstack", "cursor-team-kit/skills/deslop", cwd=into)
    # GitHub also serves commits that exist only in forks. Accept only upstream's own main.
    if subprocess.run(["git", "merge-base", "--is-ancestor", sha, "origin/main"], cwd=into, capture_output=True).returncode:
        sys.exit(f"UPSTREAM:1: {sha} is not on main of {REPO}")
    git("checkout", "--quiet", sha, cwd=into)


def open_upstream(directory, tmp):
    """Return a clean checkout of cursor/plugins at the pinned sha."""
    sha = (ROOT / "UPSTREAM").read_text().strip()
    if not re.fullmatch(r"[0-9a-f]{40}", sha):
        sys.exit("UPSTREAM:1: must hold one full upstream sha")
    checkout = Path(directory or f"{tmp}/plugins")
    if not checkout.exists():
        fetch(sha, str(checkout))
    actual = git("rev-parse", "HEAD", cwd=checkout).strip()
    if actual != sha:
        sys.exit(f"UPSTREAM:1: pinned {sha}, but {checkout} is at {actual}")
    if git("status", "--porcelain", "--untracked-files=all", cwd=checkout).strip():
        sys.exit(f"{checkout}: upstream checkout has local changes")
    return checkout


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def line_of(text, needle):
    return text[:text.find(needle)].count("\n") + 1


def load_adaptations():
    path = ROOT / "ADAPTATIONS.yaml"
    raw = path.read_text(encoding="utf-8")
    data = yaml.safe_load(raw)
    for i, entry in enumerate(data["files"] + data["edits"]):
        label = f"ADAPTATIONS.yaml:{line_of(raw, entry.get('file', '?'))}: {entry.get('file')}"
        if entry.get("category") not in CATEGORIES:
            errors.append(f"{label}: category must be one of {sorted(CATEGORIES)}")
        if not entry.get("reason"):
            errors.append(f"{label}: missing reason")
        if entry.get("category") == "catalog-review" and "NousResearch/hermes-agent/pull/" not in entry.get("source", ""):
            errors.append(f"{label}: a catalog-review entry needs the link to the review")
    for entry in data["files"]:
        if entry.get("kind") not in KINDS:
            errors.append(f"ADAPTATIONS.yaml: {entry['file']}: kind must be one of {sorted(KINDS)}")
    return data


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--upstream-dir")
    args.add_argument("--write", action="store_true")
    args = args.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        checkout = open_upstream(args.upstream_dir, tmp)
        check(checkout, args)
    if errors:
        print("\n".join(errors))
        print(f"\n{len(errors)} drift error(s). Restore the upstream text, or, only if Hermes needs the change, "
              "add a mapping rule or an ADAPTATIONS.yaml entry.")
        sys.exit(1)


def check(checkout, args):
    data = load_adaptations()
    upstream = {p[len("pstack/"):]: checkout / p for p in git("ls-files", "pstack", cwd=checkout).splitlines()
                if (checkout / p).is_file()}
    upstream["skills/deslop/SKILL.md"] = checkout / DESLOP  # poteto-mode calls it, from another Cursor plugin
    skills = {m[1] for s in upstream if (m := re.fullmatch(r"skills/([^/]+)/SKILL\.md", s))}
    files = {e["file"]: e for e in data["files"]}
    moved = {e["upstream"]: e["file"] for e in data["files"] if e.get("upstream")}
    skills -= {s.split("/")[1] for s, t in moved.items() if s.startswith("skills/") and not t.startswith("skills/")}
    tracked = set(git("ls-files", "--cached", "--others", "--exclude-standard", cwd=ROOT).splitlines())
    tracked = {p for p in tracked if (ROOT / p).is_file()}
    edits, used, expected_paths, matched = {}, set(), set(), 0
    for edit in data["edits"]:
        edits.setdefault(edit["file"], []).append(edit)

    for source, src in sorted(upstream.items()):
        target = moved.get(source, source)
        entry = files.get(target, {})
        if entry.get("kind") == "removed":
            if target in tracked:
                errors.append(f"{target}: listed as removed but present")
            continue
        expected_paths.add(target)
        if entry.get("kind") == "rewritten":
            if entry.get("upstream_sha256") != sha256(src):
                errors.append(f"{target}: upstream changed this file ({sha256(src)}). Port the change, then update upstream_sha256")
            check_pin(target, entry)
            continue
        want = src.read_bytes()
        prose = source.endswith(".md") and not re.search(r"skills/[^/]+/scripts/", source)  # skill scripts hold fixtures
        if prose or target in edits:
            text = want.decode()
            if prose:
                text = hermes_mapping.map_markdown(source, text, skills, data["descriptions"])
            for edit in edits.get(target, []):
                if text.count(edit["from"]) != 1:
                    errors.append(f"{target}: edit matches {text.count(edit['from'])} times, not once: {edit['from'][:90]!r}")
                    continue
                text = text.replace(edit["from"], edit["to"])
            used.add(target)
            want = text.encode()
        path = ROOT / target
        if args.write:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(want)
            path.chmod(src.stat().st_mode & 0o777)
        elif target not in tracked:
            errors.append(f"{target}: missing, upstream has {source}")
        elif path.read_bytes() != want:
            report(target, want, path.read_bytes())
        elif (path.stat().st_mode ^ src.stat().st_mode) & 0o100:
            errors.append(f"{target}: executable bit differs from upstream")
        matched += 1

    for name in sorted(set(edits) - used):
        errors.append(f"ADAPTATIONS.yaml: edits for {name}, which is not a mapped upstream file")
    for name, entry in files.items():
        if entry.get("kind") == "port-only":
            expected_paths.add(name)
            if name not in tracked:
                errors.append(f"{name}: listed as port-only but missing")
            elif "sha256" in entry or name.startswith(("skills/", "docs/", "automations/")):
                check_pin(name, entry)
    for name in sorted(tracked - expected_paths):
        errors.append(f"{name}:1: not in upstream and not listed in ADAPTATIONS.yaml")
    if not errors:
        kinds = [e["kind"] for e in data["files"]]
        print(f"no drift: {matched} files match mapped upstream, {len(data['edits'])} listed edits, "
              + ", ".join(f"{kinds.count(k)} {k}" for k in sorted(KINDS)))


def check_pin(name, entry):
    path = ROOT / name
    if not path.is_file():
        errors.append(f"{name}: missing")
    elif entry.get("sha256") != sha256(path):
        errors.append(f"{name}:1: content differs from the reviewed sha256 in ADAPTATIONS.yaml (now {sha256(path)})")


def report(name, want, got):
    try:
        want, got = want.decode().splitlines(), got.decode().splitlines()
    except UnicodeDecodeError:
        errors.append(f"{name}: binary differs from upstream")
        return
    found = False
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, want, got, autojunk=False).get_opcodes():
        if tag == "equal":
            continue
        found = True
        for k in range(j1, j2):
            errors.append(f"{name}:{k + 1}: not from upstream: {got[k][:160]!r}")
        if tag == "delete":
            errors.append(f"{name}:{j1 + 1}: missing upstream text: {want[i1][:160]!r}")
    if not found:
        errors.append(f"{name}: line endings or final newline differ from upstream")


if __name__ == "__main__":
    main()
