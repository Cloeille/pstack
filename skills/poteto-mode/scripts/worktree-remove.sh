#!/usr/bin/env bash
# Remove the git worktrees the user picked. This is the only deletion route of
# the worktree cleanup playbook.
#
# Usage: worktree-remove.sh <repo> <worktree-path>...
#   Each path must be written exactly as `git worktree list` prints it.
#   Every path is checked before anything is removed. A path is refused when it
#   is not a registered worktree of the repo, is the main one, is locked, has a
#   status that cannot be read, holds tracked edits, untracked or ignored files,
#   or has a HEAD that no branch, remote or tag reaches.
#   One refused path means nothing is removed. Each path is checked again right
#   before its removal. Never uses --force.
set -u

usage() { sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'; }

case "${1:-}" in -h|--help) usage; exit 0 ;; esac
[ $# -ge 2 ] || { echo "error: give the repo and at least one worktree path" >&2; usage >&2; exit 2; }
repo="$1"; shift
git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || { echo "error: not a git repo: $repo" >&2; exit 1; }

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

# Sets $reason and returns 1 when the worktree must not be removed.
check() {
	local target="$1" field wt="" index=0 found=no main=no locked=no head out entry gitdir
	reason=""
	git -C "$repo" worktree list --porcelain -z >"$tmp/list" 2>/dev/null \
		|| { reason="cannot list the worktrees of $repo"; return 1; }
	while IFS= read -r -d '' field; do
		case "$field" in
		"worktree "*)
			wt="${field#worktree }"
			if [ "$wt" = "$target" ]; then found=yes; [ "$index" -eq 0 ] && main=yes; fi
			index=$((index + 1)) ;;
		locked|"locked "*) [ "$wt" = "$target" ] && locked=yes ;;
		esac
	done <"$tmp/list"
	[ "$found" = yes ] || { reason="not a registered worktree of this repo"; return 1; }
	[ "$main" = no ] || { reason="it is the main worktree"; return 1; }
	[ "$locked" = no ] || { reason="it is locked"; return 1; }
	[ "$(git -C "$target" rev-parse --show-toplevel 2>/dev/null)" = "$target" ] \
		|| { reason="status check failed: not a readable worktree"; return 1; }
	head=$(git -C "$target" rev-parse --verify --quiet 'HEAD^{commit}' 2>/dev/null) \
		|| { reason="status check failed: cannot read HEAD"; return 1; }
	out=$(LC_ALL=C git --no-optional-locks -C "$target" status --porcelain --untracked-files=all \
		--ignored --ignore-submodules=none 2>"$tmp/err") \
		|| { reason="status check failed"; return 1; }
	grep -q 'could not open' "$tmp/err" && { reason="status check failed: unreadable directory"; return 1; }
	[ -z "$out" ] || { reason="it has tracked edits, untracked or ignored files"; return 1; }
	git -C "$target" ls-files -v -z >"$tmp/flags" 2>/dev/null \
		|| { reason="status check failed: cannot read the index"; return 1; }
	while IFS= read -r -d '' entry; do
		case "$entry" in
		[a-zS]\ *)
			[ -e "$target/${entry#??}" ] \
				&& { reason="it has assume-unchanged or skip-worktree files, whose edits status hides"; return 1; } ;;
		esac
	done <"$tmp/flags"
	gitdir=$(git -C "$target" rev-parse --absolute-git-dir 2>/dev/null) || { reason="status check failed"; return 1; }
	[ ! -d "$gitdir/modules" ] || { reason="it has submodules, which git removes only with --force"; return 1; }
	[ -n "$(git -C "$repo" for-each-ref --count=1 --contains "$head" refs/heads refs/remotes refs/tags 2>/dev/null)" ] \
		|| { reason="no branch, remote or tag reaches its HEAD $head"; return 1; }
}

bad=0
seen=$'\n'
for path in "$@"; do
	case "$seen" in *$'\n'"$path"$'\n'*) echo "refused: $path: given twice" >&2; bad=1; continue ;; esac
	seen="$seen$path"$'\n'
	check "$path" || { echo "refused: $path: $reason" >&2; bad=1; }
done
[ "$bad" -eq 0 ] || { echo "nothing was removed" >&2; exit 1; }

done_count=0
for path in "$@"; do
	check "$path" || { echo "refused: $path: $reason" >&2; echo "stopped after removing $done_count of $#" >&2; exit 1; }
	git -C "$repo" worktree remove "$path" \
		|| { echo "stopped after removing $done_count of $#" >&2; exit 1; }
	echo "removed: $path"
	done_count=$((done_count + 1))
done
