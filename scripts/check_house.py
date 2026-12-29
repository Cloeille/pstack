#!/usr/bin/env python3
"""Fail when a tracked file names the porter's own agents, projects or machines, or LICENSE is not upstream's.

Usage: check_house.py [--upstream-dir DIR]   (see check_drift.py)
"""
import argparse, re, sys, tempfile

from check_drift import ROOT, git, open_upstream

# Matched anywhere, even inside a longer word.
NAMES = ["madeleine", "margot", "louisa", "colette", "findme", "cloeille", "patato", "ponytail", "ecurie", r"192\.168\."]
# Matched only as whole words, because other words hold them ("remember", "navigate"). Digits, "_" and "-" end a word.
WORDS = ["navi", "bloom", "ember", "perle", "meer", "chlo[eé]"]
DENY = re.compile(rf"{'|'.join(NAMES)}|(?<![^\W\d_])(?:{'|'.join(WORDS)})(?![^\W\d_])", re.I)
# (file pattern, text pattern, reason). Text that matches is ignored in files that match.
ALLOW = [
    (r".*", r"(?:github\.com/|\b)Cloeille/pstack\b", "the repository's own address"),
    (r"scripts/release\.sh|\.github/workflows/.*", r"Cloeille", "the release job acts as the repository owner"),
    (r"scripts/(check_house\.py|test_guards\.sh)", r".*", "these files hold the denylist and its test cases"),
]


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--upstream-dir")
    args = args.parse_args()
    errors = []
    files = [f for f in git("ls-files", "-z", "--cached", "--others", "--exclude-standard", cwd=ROOT).split("\0")
             if f and (ROOT / f).is_file()]
    for name in files:
        allowed = [re.compile(text) for path, text, _ in ALLOW if re.fullmatch(path, name)]
        data = (ROOT / name).read_bytes()
        lines = [] if b"\0" in data else data.decode("utf-8", "replace").splitlines()  # check_drift.py covers binaries
        for lineno, line in [(0, name), *enumerate(lines, 1)]:
            for pattern in allowed:
                line = pattern.sub("", line)
            if m := DENY.search(line):
                errors.append(f"{name}:{lineno}: house name {m.group(0)!r}")
    with tempfile.TemporaryDirectory() as tmp:
        if (ROOT / "LICENSE").read_bytes() != (open_upstream(args.upstream_dir, tmp) / "pstack/LICENSE").read_bytes():
            errors.append("LICENSE:1: must equal upstream's LICENSE byte for byte")
    if errors:
        sys.exit("\n".join(errors))
    print(f"no house names in {len(files)} files, LICENSE equals upstream")


if __name__ == "__main__":
    main()
