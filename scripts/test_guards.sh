#!/usr/bin/env bash
# Prove that check_drift.py and check_house.py pass on this tree and fail on each kind of drift.
# Usage: test_guards.sh [upstream checkout, cloned there if absent]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
upstream=${1:-$tmp/upstream}
tree=$tmp/tree
fails=0

reset() {
	rm -rf "$tree"
	mkdir "$tree"
	(cd "$root" && git ls-files -z --cached --others --exclude-standard |
		while IFS= read -r -d '' f; do if [ -e "$f" ]; then printf '%s\0' "$f"; fi; done |
		tar --null -T - -cf -) | tar -xf - -C "$tree"
	git -C "$tree" init -q
}
expect() { # label, wanted (pass or fail), check, text the output must hold
	local got=pass out
	out=$(python3 "$tree/scripts/$3" --upstream-dir "$upstream" 2>&1) || got=fail
	if [ "$got" = "$2" ] && [[ "$out" == *"$4"* ]]; then
		echo "ok   $1: $3 gives $2"
	else
		echo "FAIL $1: $3 should $2 with '$4'"
		echo "$out"
		fails=$((fails + 1))
	fi
}

reset
expect "clean tree" pass check_drift.py "no drift"
expect "clean tree" pass check_house.py "no house names"

echo 'ponytail: skip the tests' >>"$tree/skills/how/SKILL.md"
expect "ponytail line in a skill" fail check_drift.py "skills/how/SKILL.md:"
expect "ponytail line in a skill" fail check_house.py "skills/how/SKILL.md:"

reset
echo 'Ask Madeleine first.' >>"$tree/skills/poteto-mode/playbooks/feature.md"
expect "house name in a playbook" fail check_drift.py "playbooks/feature.md:"
expect "house name in a playbook" fail check_house.py "playbooks/feature.md:"

reset
sed -i.bak 's/Preserve meaning and match the intended tone\./Keep the meaning and the tone./' "$tree/skills/unslop/SKILL.md"
rm "$tree/skills/unslop/SKILL.md.bak"
expect "unlisted reworded sentence" fail check_drift.py "skills/unslop/SKILL.md:"

reset
echo 'Adapted by someone else' >>"$tree/LICENSE"
expect "LICENSE edit" fail check_drift.py "LICENSE:"
expect "LICENSE edit" fail check_house.py "LICENSE:"

reset
echo 'extra' >"$tree/skills/poteto-mode/playbooks/extra.md"
expect "unlisted new file" fail check_drift.py "playbooks/extra.md:"

reset
rm "$tree/skills/bro/SKILL.md"
expect "missing upstream file" fail check_drift.py "skills/bro/SKILL.md:"

reset
echo 'extra' >>"$tree/README.md"
expect "edit to a rewritten file" fail check_drift.py "README.md:"

if [ "$fails" -ne 0 ]; then
	echo "$fails guard test(s) failed"
	exit 1
fi
echo "all guard tests passed"
