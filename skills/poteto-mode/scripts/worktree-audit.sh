#!/usr/bin/env bash
# Read-only worktree audit. Classifies every linked git worktree by size, merge
# state, local files (tracked edits, untracked, ignored), lock and PR state.
# Emits a table sorted by size with a suggested bucket. Never deletes anything.
# worktree-remove.sh deletes the paths the user picked.
#
# Usage: worktree-audit.sh [-b|--base <ref>] [repo-path]
#   repo-path defaults to the current repo.
#   -b sets the ref the MERGED column checks against (e.g. origin/integration).
#   Without it the base is origin/HEAD, then origin/main, then origin/master.
#   origin/HEAD is the remote's default branch, not necessarily the branch PRs
#   merge into; pass -b when they differ.
#
# Buckets:
#   hold-status-failed  HEAD or status could not be read. Exit code is 1.
#   hold-locked         git worktree lock is set.
#   hold-local-files    tracked edits, untracked or ignored files exist.
#   hold-open-pr        the branch has an open PR.
#   candidate           clean, and merged into base or by a PR at this HEAD.
#   review              anything else.
set -u

base=""
while [ $# -gt 0 ]; do
	case "$1" in
	-b|--base) [ $# -ge 2 ] || { echo "error: $1 needs a ref" >&2; exit 2; }; base="$2"; shift 2 ;;
	-h|--help) sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
	-*) echo "error: unknown option: $1" >&2; exit 2 ;;
	*) break ;;
	esac
done

repo="${1:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[ -z "$repo" ] && { echo "not in a git repo; pass a repo path" >&2; exit 1; }
cd "$repo" || exit 1
git rev-parse --git-dir >/dev/null 2>&1 || { echo "error: not a git repo: $repo" >&2; exit 1; }

if [ -z "$base" ]; then
	for cand in "$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)" origin/main origin/master; do
		[ -n "$cand" ] && git rev-parse --verify --quiet "$cand^{commit}" >/dev/null && { base="$cand"; break; }
	done
	[ -z "$base" ] && { echo "error: no base ref (origin/HEAD, origin/main, origin/master all missing); pass -b <ref>" >&2; exit 1; }
	echo "warn: no -b given; MERGED checks against $base" >&2
fi

# The base drives the merge check. The fetch is best-effort (stale is fine for
# a first pass) and runs before the check, since -b may name a branch not
# fetched yet. The explicit refspec creates it even in a single-branch clone.
case "$base" in
origin/*) git fetch origin "+refs/heads/${base#origin/}:refs/remotes/$base" --quiet 2>/dev/null \
	|| echo "warn: could not fetch $base; merged column may be stale" >&2 ;;
esac
git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 || { echo "error: base ref not found: $base" >&2; exit 1; }

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
git worktree list --porcelain -z >"$tmp/list" \
	|| { echo "error: cannot list worktrees (git 2.36 or newer is needed)" >&2; exit 1; }

# PR state, fetched once as [{number, state, head, oid}] with a lowercase state.
# Origin when its CLI can read this repo's PRs, otherwise gh. Origin's JSON has
# no head commit, so its oid is empty and its state never proves a merge.
prs="$tmp/prs"
if command -v origin >/dev/null 2>&1 \
	&& raw=$(origin pr list --author "@me" --state all --limit 1000 \
		--json number,status,headRef 2>/dev/null); then
	printf '%s' "$raw" | jq '[.[] | {number, state: (.status | ascii_downcase), head: .headRef, oid: ""}]' >"$prs" 2>/dev/null
elif raw=$(gh pr list --author "@me" --state all --limit 1000 \
	--json number,state,headRefName,headRefOid 2>/dev/null); then
	printf '%s' "$raw" | jq '[.[] | {number, state: (.state | ascii_downcase), head: .headRefName, oid: .headRefOid}]' >"$prs" 2>/dev/null
fi
[ -s "$prs" ] || { echo "warn: no PR state available; only merge-base proves a merge" >&2; echo "[]" >"$prs"; }

now=$(date +%s)
failed=0
rows="$tmp/rows"
: >"$rows"

audit_one() {
	local wt="$1" locked="$2"
	local size head head_ts age merged branch remote pr matches proof
	local out tracked untracked ignored entry ok bucket shown

	size=$(du -sh "$wt" 2>/dev/null | awk '{print $1}')
	ok=yes
	head=$(git -C "$wt" rev-parse --verify --quiet 'HEAD^{commit}' 2>/dev/null) || ok=no
	# A worktree with a broken .git would otherwise answer for a parent repo.
	[ "$(git -C "$wt" rev-parse --show-toplevel 2>/dev/null)" = "$wt" ] || ok=no

	tracked="?"; untracked="?"; ignored="?"
	if [ "$ok" = yes ] \
		&& out=$(LC_ALL=C git --no-optional-locks -C "$wt" status --porcelain --untracked-files=all \
			--ignored --ignore-submodules=none 2>"$tmp/err") \
		&& ! grep -q 'could not open' "$tmp/err" \
		&& git -C "$wt" ls-files -v -z >"$tmp/flags" 2>/dev/null; then
		tracked=$(printf '%s\n' "$out" | grep -c '^[^?!]')
		untracked=$(printf '%s\n' "$out" | grep -c '^??')
		ignored=$(printf '%s\n' "$out" | grep -c '^!!')
		# status never reports edits to assume-unchanged or skip-worktree files.
		while IFS= read -r -d '' entry; do
			case "$entry" in [a-zS]\ *) [ -e "$wt/${entry#??}" ] && tracked=$((tracked + 1)) ;; esac
		done <"$tmp/flags"
	else ok=no; fi

	head_ts=$(git -C "$wt" log -1 --format='%ct' HEAD 2>/dev/null || echo 0)
	age=$([ "$head_ts" -gt 0 ] 2>/dev/null && echo "$(( (now - head_ts) / 86400 ))d" || echo "?")
	merged=no
	[ -n "$head" ] && git merge-base --is-ancestor "$head" "$base" 2>/dev/null && merged=YES

	branch=$(git -C "$wt" symbolic-ref --quiet --short HEAD 2>/dev/null || echo "")
	if [ -z "$branch" ]; then remote=detached
	elif git -C "$wt" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
		[ "$(git -C "$wt" rev-parse "origin/$branch" 2>/dev/null)" = "$head" ] \
			&& remote=pushed \
			|| remote="ahead$(git -C "$wt" rev-list --count "origin/$branch..HEAD" 2>/dev/null)"
	else remote=no-remote; fi

	# A PR proves a merge only when it is merged and its head commit is this HEAD.
	matches=$(jq -c --arg b "$branch" --arg h "$head" \
		'[.[] | select(($b != "" and .head == $b) or ($h != "" and .oid == $h))]' "$prs" 2>/dev/null)
	proof=$(printf '%s' "$matches" | jq -r --arg h "$head" \
		'if any(.[]; .state == "merged" and $h != "" and .oid == $h) then "yes" else "no" end' 2>/dev/null)
	pr=$(printf '%s' "$matches" | jq -r --arg h "$head" \
		'(map(select(.state == "open" or .state == "draft"))[0]
		  // map(select(.state == "merged" and .oid == $h))[0]
		  // .[0])
		 | if . == null then "-"
		   else "#\(.number)/\(.state)" + (if .oid != "" and .oid != $h then "@other-head" else "" end)
		   end' 2>/dev/null)
	[ -z "$pr" ] && pr="-"

	if [ "$ok" = no ]; then bucket=hold-status-failed; failed=1
	elif [ "$locked" = yes ]; then bucket=hold-locked
	elif [ "$tracked" != 0 ] || [ "$untracked" != 0 ] || [ "$ignored" != 0 ]; then bucket=hold-local-files
	else
		case "$pr" in
		*/open*|*/draft*) bucket=hold-open-pr ;;
		*)
			bucket=review
			# HEAD must also survive the removal, as worktree-remove.sh requires.
			if { [ "$merged" = YES ] || [ "$proof" = yes ]; } \
				&& [ -n "$(git for-each-ref --count=1 --contains "$head" refs/heads refs/remotes refs/tags 2>/dev/null)" ]; then
				bucket=candidate
			fi ;;
		esac
	fi

	shown="$wt"
	case "$wt" in *[[:cntrl:]]*) shown=$(printf '%q' "$wt") ;; esac
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
		"${size:-?}" "$age" "$merged" "$tracked" "$untracked" "$ignored" "$remote" "$pr" "$bucket" "$shown" >>"$rows"
}

# The first record is the main worktree and is skipped. An empty field ends a
# record. The loop reads from a file, so it runs in this shell and keeps $failed.
index=0; wt=""; locked=no
while IFS= read -r -d '' field; do
	case "$field" in
	"worktree "*) wt="${field#worktree }"; locked=no ;;
	locked|"locked "*) locked=yes ;;
	"")
		[ "$index" -gt 0 ] && audit_one "$wt" "$locked"
		index=$((index + 1)) ;;
	esac
done <"$tmp/list"

echo "# base: $base"
printf 'SIZE\tAGE\tMERGED\tTRACKED\tUNTRACKED\tIGNORED\tREMOTE\tPR\tBUCKET\tWORKTREE\n'
sort -t$'\t' -k1,1 -rh "$rows"

if [ "$failed" -ne 0 ]; then
	echo "error: at least one worktree could not be checked (hold-status-failed)" >&2
	exit 1
fi
