#!/usr/bin/env bash
# Read-only branch report. Usage: bash branch-report.sh [repo-dir ...]   (default: current dir)
# Changes nothing except `git fetch origin` (no prune) and dangling objects from the squash check.
set -u

status_of() { # $1=ref $2=default-ref -> MERGED | SQUASH | MERGE-ONLY(clean|resolved) | UNMERGED(+n) | UNRELATED
  local b=$1 M=$2 base t n c
  git merge-base --is-ancestor "$b" "$M" && { echo MERGED; return; }
  base=$(git merge-base "$M" "$b" 2>/dev/null) || { echo UNRELATED; return; }
  # squash merge: a single commit with the branch's tree on the merge base is already in default
  t=$(git commit-tree "$b^{tree}" -p "$base" -m _)
  [ "$(git cherry "$M" "$t" | cut -c1)" = "-" ] && { echo SQUASH; return; }
  n=$(git cherry "$M" "$b" | grep -c '^+')
  [ "$n" != 0 ] && { echo "UNMERGED(+$n)"; return; }
  # only merge commits ahead: clean if none of them carries its own conflict resolution
  # an error (e.g. git < 2.36 has no --remerge-diff) must not read as "no edits": it feeds a no-question delete
  local out
  for c in $(git rev-list --merges "$M..$b"); do
    out=$(git show --remerge-diff --format= "$c" 2>/dev/null) && [ -z "$out" ] || { echo "MERGE-ONLY(resolved)"; return; }
  done
  echo "MERGE-ONLY(clean)"
}

report() {
  cd "$1" || return
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "  not a git repo"; return; }
  git remote get-url origin >/dev/null 2>&1 || { echo "  no origin remote"; return; }
  git fetch -q origin 2>&1 | sed 's/^/  fetch: /'
  local M D CUR me_email me_name live wt
  M=$(git symbolic-ref -q --short refs/remotes/origin/HEAD) ||
    M="origin/$(git ls-remote --symref origin HEAD | awk '/^ref:/{sub("refs/heads/","",$2); print $2}')"
  D=${M#origin/}
  CUR=$(git rev-parse --abbrev-ref HEAD)
  me_email=$(git config user.email); me_name=$(git config user.name)
  live=$(git ls-remote --heads origin | awk '{sub("refs/heads/","",$2); print $2}')
  wt=$(git worktree list --porcelain | awk -v top="$(git rev-parse --show-toplevel)" '/^worktree /{p=substr($0,10)} /^branch /{if (p!=top) {sub("refs/heads/","",$2); print $2}}')
  who() { # $1=ref -> "author date [you]"
    local e n; e=$(git log -1 --format=%ae "$1"); n=$(git log -1 --format=%an "$1")
    printf '%s %s%s' "$n" "$(git log -1 --format=%cs "$1")" \
      "$({ [ "$e" = "$me_email" ] || [ "${n,,}" = "${me_name,,}" ]; } && echo ' [you]')"
  }
  echo "  default=$M  checked-out=$CUR  dirty-files=$(git status --porcelain | wc -l)  stashes=$(git stash list | wc -l)"
  git rev-parse -q --verify "refs/heads/$D" >/dev/null &&
    echo "  local $D vs $M: $(git rev-list --left-right --count "$D...$M" | awk '{print "ahead "$1", behind "$2}')"
  echo "  -- local branches"
  local b up rs flags
  for b in $(git for-each-ref --format='%(refname:short)' refs/heads); do
    [ "$b" = "$D" ] && continue
    up=$(git for-each-ref --format='%(upstream:short)' "refs/heads/$b")
    if echo "$live" | grep -qxF "$b"; then
      rs="on-remote"; [ "$(git rev-parse "$b")" = "$(git rev-parse -q --verify "origin/$b")" ] && rs="on-remote(same)"
    elif [ -n "$up" ]; then rs="remote-gone"; else rs="local-only"; fi
    flags=""; [ "$b" = "$CUR" ] && flags=" CHECKED-OUT"; echo "$wt" | grep -qxF "$b" && flags="$flags IN-OTHER-WORKTREE"
    printf '    %-48s %-22s %-16s %-10s %s%s\n' "$b" "$(status_of "$b" "$M")" "$rs" \
      "$(git rev-list --left-right --count "$M...$b" | awk '{print "-"$1"/+"$2}')" "$(who "$b")" "$flags"
  done
  echo "  -- remote branches (live on origin)"
  for b in $live; do
    [ "$b" = "$D" ] && continue
    git rev-parse -q --verify "origin/$b" >/dev/null || { echo "    $b (not fetched)"; continue; }
    printf '    %-48s %-22s %-10s %s | %s\n' "$b" "$(status_of "origin/$b" "$M")" \
      "$(git rev-list --left-right --count "$M...origin/$b" | awk '{print "-"$1"/+"$2}')" "$(who "origin/$b")" \
      "$(git log -1 --format=%s "origin/$b" | cut -c1-60)"
  done
  echo "  -- stale tracking refs (branch already deleted on origin; 'git fetch --prune' only clears local refs)"
  git remote prune origin --dry-run | sed -n 's/.*would prune\] /    /p'
}

[ $# -eq 0 ] && set -- .
for r in "$@"; do echo "===== $r"; (report "$r"); done
