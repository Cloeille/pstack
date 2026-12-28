#!/usr/bin/env bash
# Tests worktree-audit.sh and worktree-remove.sh against real temporary repos,
# and the setup-pstack step 6 script against a fake hermes that logs its argv.
#
# Usage: bash worktree.test.sh
# shellcheck disable=SC2016  # single quotes hold literal ${VAR} and python code
set -u

here=$(cd "$(dirname "$0")" && pwd)
audit="$here/worktree-audit.sh"
remove="$here/worktree-remove.sh"
setup="$here/../../setup-pstack/SKILL.md"

tmp=$(mktemp -d) || exit 1
tmp=$(cd "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home" GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
mkdir -p "$HOME" "$tmp/bin"

fails=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
expect() { # name, command...
	local name="$1"; shift
	if "$@"; then pass "$name"; else fail "$name"; fi
}

# gh answers from a file, so PR state is controlled and no network is used.
printf '#!/bin/sh\ncat "%s/prs.json"\n' "$tmp" >"$tmp/bin/gh"
printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/origin"
chmod +x "$tmp/bin/gh" "$tmp/bin/origin"
echo '[]' >"$tmp/prs.json"
export PATH="$tmp/bin:$PATH"

repo="$tmp/repo"
git init -q -b main "$repo"
printf 'ignored.log\n' >"$repo/.gitignore"
echo one >"$repo/file"
git -C "$repo" add .gitignore file
git -C "$repo" commit -qm one

add() { git -C "$repo" worktree add -q -b "$1" "$tmp/${2:-$1}" main; }
for name in untracked ignored tracked broken locked unique clean clean2 closed stale squashed hidden; do add "$name"; done
add spaced "with space"

echo new >"$tmp/untracked/new file"
echo secret >"$tmp/ignored/ignored.log"
echo two >>"$tmp/tracked/file"
echo garbage >"$tmp/broken/.git"
git -C "$repo" worktree lock "$tmp/locked"
git -C "$tmp/unique" checkout -q --detach
git -C "$tmp/unique" commit -q --allow-empty -m only-here
for name in closed stale squashed; do git -C "$tmp/$name" commit -q --allow-empty -m "$name"; done
git -C "$tmp/hidden" update-index --assume-unchanged file
echo local >>"$tmp/hidden/file"

cat >"$tmp/prs.json" <<EOF
[{"number":1,"state":"CLOSED","headRefName":"closed","headRefOid":"$(git -C "$tmp/closed" rev-parse HEAD)"},
 {"number":2,"state":"MERGED","headRefName":"stale","headRefOid":"0000000000000000000000000000000000000000"},
 {"number":3,"state":"MERGED","headRefName":"squashed","headRefOid":"$(git -C "$tmp/squashed" rev-parse HEAD)"}]
EOF

table=$(bash "$audit" -b main "$repo" 2>"$tmp/audit.err"); code=$?
printf '%s\n\n' "$table"
# columns: 4 tracked, 5 untracked, 6 ignored, 9 bucket, 10 path
row() { printf '%s\n' "$table" | awk -F'\t' -v p="$tmp/$1" -v c="$2" '$10 == p {print $c}'; }
bucket() { [ "$(row "$1" 9)" = "$2" ] || { echo "     $1 is '$(row "$1" 9)'"; return 1; }; }
counts() { [ "$(row "$1" 4),$(row "$1" 5),$(row "$1" 6)" = "$2" ]; }

expect "audit exits non-zero when a status check fails" [ "$code" -ne 0 ]
expect "broken worktree is hold-status-failed" bucket broken hold-status-failed
expect "untracked-only is held" bucket untracked hold-local-files
expect "untracked-only counts" counts untracked 0,1,0
expect "ignored-only is held" bucket ignored hold-local-files
expect "ignored-only counts" counts ignored 0,0,1
expect "tracked edit is held" bucket tracked hold-local-files
expect "tracked edit counts" counts tracked 1,0,0
expect "assume-unchanged edit is held" bucket hidden hold-local-files
expect "path with a space is listed whole" bucket "with space" candidate
expect "locked is held" bucket locked hold-locked
expect "detached unique commit is review" bucket unique review
expect "clean merged is candidate" bucket clean candidate
expect "closed PR is review" bucket closed review
expect "merged PR at another head is review" bucket stale review
expect "merged PR at this head is candidate" bucket squashed candidate

kept() { [ -e "$tmp/$1/.git" ]; }
refused() { # name, path...
	local label="$1"; shift
	if bash "$remove" "$repo" "$@" >"$tmp/out" 2>&1; then fail "$label"; sed 's/^/     /' "$tmp/out"; else pass "$label"; fi
}

refused "no path given is an error"
refused "untracked-only is refused" "$tmp/untracked"
refused "ignored-only is refused" "$tmp/ignored"
refused "tracked edit is refused" "$tmp/tracked"
refused "assume-unchanged edit is refused" "$tmp/hidden"
refused "broken status is refused" "$tmp/broken"
refused "locked is refused" "$tmp/locked"
refused "detached unique commit is refused" "$tmp/unique"
refused "main worktree is refused" "$repo"
refused "unregistered path is refused" "$tmp/home"
refused "a glob is not expanded" "$tmp/clean*"
refused "a trailing slash is not an exact match" "$tmp/clean/"
refused "the same path twice is refused" "$tmp/clean" "$tmp/clean"
refused "a mixed list is refused" "$tmp/clean" "$tmp/untracked" "$tmp/clean2"
expect "a mixed list removes nothing" kept clean
expect "a mixed list removes nothing, second clean" kept clean2
for name in untracked ignored tracked hidden locked unique; do expect "$name is still there" kept "$name"; done
expect "ignored file survives" [ -f "$tmp/ignored/ignored.log" ]

if bash "$remove" "$repo" "$tmp/clean" "$tmp/with space" >"$tmp/out" 2>&1; then pass "clean merged worktrees are removed"
else fail "clean merged worktrees are removed"; sed 's/^/     /' "$tmp/out"; fi
expect "removed directory is gone" [ ! -e "$tmp/clean" ]
expect "removed path with a space is gone" [ ! -e "$tmp/with space" ]
expect "its branch survives" git -C "$repo" show-ref --verify --quiet refs/heads/clean
expect "an unpicked clean worktree stays" kept clean2

# setup-pstack step 6: a credential never reaches argv.
cat >"$tmp/bin/hermes" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >>"$tmp/argv.log"
[ "\$1 \$2" = "config path" ] && echo "$tmp/config.yaml"
exit 0
EOF
chmod +x "$tmp/bin/hermes"

step6() { # routes json
	python3 - "$setup" "$1" >"$tmp/step6.py" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
blocks = [b for b in re.findall(r"^python3 - <<'PY'\n(.*?)^PY$", text, re.S | re.M) if "PSTACK_ROUTES = " in b]
assert len(blocks) == 1, "step 6 script not found"
assert "[the pstack routes the user chose]" in blocks[0], "placeholder not found"
print(blocks[0].replace("[the pstack routes the user chose]", sys.argv[2]))
PY
	: >"$tmp/argv.log"
	python3 "$tmp/step6.py" >"$tmp/out" 2>&1
}

config_with() { # extra yaml lines for the user's own route
	{
		printf 'delegation:\n  backends:\n    model_map:\n      options:\n'
		printf '      - name: mine\n        model: m\n        provider: p\n'
		printf '        %s\n' "$@"
	} >"$tmp/config.yaml"
}
good='[{"name":"pstack-worker","description":"d","provider":"p","model":"m","reasoning_effort":"high"}]'
no_write() { ! grep -q '^config set' "$tmp/argv.log"; }
silent() { ! grep -q "$1" "$tmp/argv.log" "$tmp/out"; }

blocked() { # label, secret, routes json
	if step6 "$3"; then fail "$1: exits non-zero"; else pass "$1: exits non-zero"; fi
	expect "$1: nothing is written" no_write
	expect "$1: the value is not in argv or output" silent "$2"
}

config_with 'api_key: sk-inline-SECRET1'
blocked "inline api_key" SECRET1 "$good"
expect "inline api_key: the route is named" grep -q 'mine' "$tmp/out"
config_with 'extra_headers: {Authorization: SECRET2}'
blocked "unknown key" SECRET2 "$good"
config_with 'base_url: https://user:SECRET3@example.com/v1'
blocked "base_url userinfo" SECRET3 "$good"
config_with 'base_url: https://example.com/v1?key=SECRET4'
blocked "base_url query" SECRET4 "$good"
config_with 'api_key: ${MY_KEY}SECRET5'
blocked "api_key with more than a reference" SECRET5 "$good"
config_with 'reasoning_effort: low'
blocked "inline key in a new pstack route" SECRET6 '[{"name":"pstack-worker","api_key":"SECRET6"}]'

config_with 'api_key: ${MY_KEY}' 'base_url: https://example.com/v1' 'toolsets: [terminal]'
if step6 "$good"; then pass "a normal route set exits zero"; else fail "a normal route set exits zero"; sed 's/^/     /' "$tmp/out"; fi
expect "a normal route set writes the routes" grep -q '^config set delegation.backends.model_map.options .*pstack-worker' "$tmp/argv.log"
expect "a \${VAR} reference is kept as written" grep -qF '"api_key": "${MY_KEY}"' "$tmp/argv.log"
expect "a normal route set switches the backend" grep -qx 'config set delegation.backend model_map' "$tmp/argv.log"

echo
if [ "$fails" -eq 0 ]; then echo "all tests passed"; else echo "$fails failed"; exit 1; fi
