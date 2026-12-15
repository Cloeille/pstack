#!/usr/bin/env python3
"""Fail when an upstream pstack file has no local counterpart. Usage: check_upstream.py <upstream-dir>"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
RENAMES = {
    "plugin.json": "plugin.yaml",
    ".cursor-plugin/plugin.json": "plugin.yaml",
    "agents/poteto-agent.md": "skills/poteto-mode/worker.md",
    "agents/comment-sicko.md": "skills/no-comments/references/comment-sicko.md",
    "skills/make-bot-ui/SKILL.md": "automations/make-bot-ui/README.md",
}

upstream = Path(sys.argv[1])
files = sorted(p.relative_to(upstream).as_posix() for p in upstream.rglob("*")
               if p.is_file() and ".git" not in p.relative_to(upstream).parts and p.name != ".gitignore")
missing = [f for f in files if not (ROOT / RENAMES.get(f, f)).is_file()]
if missing:
    print("missing locally:\n" + "\n".join(missing))
    sys.exit(1)
print(f"covered {len(files)}/{len(files)} upstream files")
