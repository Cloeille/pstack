"""Mechanical upstream-to-Hermes substitutions. Every rule applies to every upstream markdown file.

A rule belongs here only when it renames something Cursor has to what Hermes has. Anything that needs
judgment is an exact edit in ADAPTATIONS.yaml.
"""
import re

FRONTMATTER = """---
name: {name}
description: "{description}"
version: 0.1.0
author: {author}
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [engineering, workflow]
    related_skills: []
---
"""
# Hermes ignores `disable-model-invocation`, so the same rule is stated in the body.
ON_REQUEST = "\nLoad this skill only when the user asks for it or another pstack skill names it.\n"

# (pattern, replacement), applied in order after skill names are qualified.
RULES = [
    (r"\.cursor/(automations|benny)/", r".hermes/\1/"),
    (r"Cursor's `/loop` command(?: \(a built-in, not a pstack skill\))?", "the `cronjob_manage` tool"),
    (r"`/pstack:deslop`(?: skill)? from (?:the )?`cursor-team-kit`(?: plugin)?", "`/pstack:deslop`"),
    (r"the \*\*pstack:deslop\*\* skill from (?:the )?`cursor-team-kit`(?: plugin)?", "the **pstack:deslop** skill"),
    (r"the `deslop` skill from the `cursor-team-kit` plugin \(`/pstack:deslop`\)", "`/pstack:deslop`"),
    (r"Pick each subagent's reasoning level for the job, per the Subagents section",
     "Pick each subagent's `option` for the job, per the Subagents section"),
    (r"Pick each subagent's reasoning level per the Subagents section",
     "Pick each subagent's `option` per the Subagents section"),
    (r"\ba subagent using your configured [\w, -]+? model \(default `claude-[\w-]+`\)",
     "a `delegate_task` subagent on the `pstack-worker` option"),
    (r"\btodolist tool\b", "`todo_list` tool"),
    (r"\btodolist\b", "`todo_list`"),
    (r"`AskQuestion`", "`clarify`"),
    (r"\bAskQuestion\b", "`clarify`"),
    (r"(?<![\w~])\.cursor/skills/", ".hermes/skills/"),
    (r"~/\.cursor/skills/", "~/.hermes/skills/"),
    (r"\*\*create-skill\*\* skill \(Cursor's built-in", "`skill_manage` tool (Hermes's built-in"),
    (r"\bCursor's built-in `create-skill`(?: skill)?", "Hermes's built-in `skill_manage` tool"),
    (r"`create-skill`", "`skill_manage`"),
    (r"(?<=\(such as )`control-ui` or `control-cli` from `cursor-team-kit`", "the browser tools or `terminal`"),
    (r"\ba Cursor cloud agent\b", "a `delegate_task` subagent"),
    (r"\bpstack's `([a-z-]+)`", r"the `pstack:\1`"),
    (r"https://github\.com/cursor/plugins/blob/main/pstack/", "https://github.com/Cloeille/pstack/blob/main/"),
    (r"\bCursor's\b", "Hermes's"),
]
RULES = [(re.compile(p), r) for p, r in RULES]


def qualify(text, skills):
    """`/how` and `**how**` name a skill. Hermes registers plugin skills as `pstack:how`."""
    names = "|".join(sorted(map(re.escape, skills), key=len, reverse=True))
    titles = "|".join(sorted((re.escape(s[len("principle-"):]) for s in skills if s.startswith("principle-")),
                             key=len, reverse=True))
    text = re.sub(rf"(?<![\w./:>)~*-])/({names})(?![\w/-])", r"/pstack:\1", text)
    text = re.sub(rf"\*\*({names})\*\*", r"**pstack:\1**", text)
    text = re.sub(rf"\*\*({titles})\*\*(?= (?:principle )?skill)", r"**pstack:principle-\1**", text)
    return re.sub(rf"`(principle-(?:{titles}))`", r"`pstack:\1`", text)


def map_text(text, skills):
    text = qualify(text, skills)
    for pattern, replacement in RULES:
        text = pattern.sub(replacement, text)
    return text


def map_markdown(source, text, skills, descriptions):
    """Return the Hermes text of one upstream markdown file, before the edits in ADAPTATIONS.yaml."""
    skill = re.fullmatch(r"(?:.*/)?skills/([^/]+)/SKILL\.md", source)
    head = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if head and (source.startswith("agents/") or (skill and not source.startswith("automations/"))):
        text = text[head.end():]
    text = map_text(text, skills)
    if skill and skill[1] in skills and not source.startswith("automations/"):
        name = skill[1]
        front = FRONTMATTER.format(name=name, description=descriptions[name],
                                   author="Cursor (Hermes adaptation)" if name == "deslop" else "poteto (Hermes adaptation)")
        guard = ON_REQUEST if "disable-model-invocation: true" in head[1] else ""
        text = front + guard + ("" if text.startswith("\n") else "\n") + text
    return text
