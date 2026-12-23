---
name: git-branch-cleanup
description: Use when asked to clean up, prune, tidy, sync or delete git branches, local or remote, in one repo or several; when asked which branches are merged, squash-merged, stale or safe to remove; or when local branches pile up after pull requests were merged on GitHub.
---

# Git Branch Cleanup

## Overview

Report first, then act in two tiers. Deleting **local** branches whose work is already in the default branch is reversible and loses nothing, so do it without asking. Anything that **changes the remote**, or deletes work that exists **nowhere else**, waits for the user's yes, asked with enough context to decide from the question alone.

## Step 1: Report (read-only)

```bash
bash ~/.claude/skills/git-branch-cleanup/scripts/branch-report.sh <repo-dir> [<repo-dir> ...]
```

It runs `git fetch origin` (no prune) and prints, per repo: default branch, checked-out branch, dirty files, stashes, local default vs origin, every local branch, every live remote branch, and stale tracking refs. Status column:

| Status | Meaning |
|---|---|
| `MERGED` | Tip is in the default branch |
| `SQUASH` | Its combined change is already one commit in the default branch |
| `MERGE-ONLY(clean)` | Only extra commits are merges of default with no edits of their own: content is in default |
| `MERGE-ONLY(resolved)` | A merge carries its own conflict edits: treat as unmerged |
| `UNMERGED(+n)` | n commits whose change is not in default |

Local remote column: `on-remote(same)`, `on-remote` (differs from origin), `remote-gone` (upstream deleted), `local-only` (never pushed). `[you]` marks a tip authored by the repo's `user.name`/`user.email`.

**Stale tracking refs are already deleted on the remote.** `git fetch --prune` only clears the local `origin/*` copies. Never present them as remote branches to delete.

## Step 2: Decide each branch

| Case | Action |
|---|---|
| Stale tracking refs | **Do:** `git fetch --prune origin` |
| Local default behind origin, tree clean | **Do:** fast-forward it (`git merge --ff-only origin/<default>` while on it) |
| Local branch `MERGED`, not checked out | **Do:** `git branch -d <b>` |
| Local branch `SQUASH` / `MERGE-ONLY(clean)`, not checked out | **Do:** `git branch -D <b>` |
| Any of those checked out, tree clean | **Do:** switch to default, fast-forward, delete. Say so in the report |
| Checked out with uncommitted changes, `IN-OTHER-WORKTREE`, or repo has stashes | Leave it; report |
| Remote branch `MERGED`/`SQUASH`, `[you]` | **Ask**, all of them as one option, recommended |
| Remote branch `MERGED`/`SQUASH`, other author | **Ask**, separate option, not recommended |
| `UNMERGED`, yours (remote or local) | Gather evidence (Step 3), then **ask** per branch |
| `UNMERGED` and `local-only` | **Ask**, recommend keep; the option says it is the only copy and deletion is permanent |
| `UNMERGED`, other author, tip within ~14 days | Keep; report only, don't offer |
| `UNMERGED`, other author, tip older than ~14 days | **Ask**, not recommended; the option names the author and says it is their branch |

**Do** rows need no question. Every other row waits for the user, also when the request says "clean up everything" or "just get it done": a remote delete closes any open pull request on that branch and pulls it from under every other clone. The only exception is a user message that itself names the branches or the class ("delete the merged remote branches"); that approves exactly that class.

If the user cannot be asked (you are a subagent, or the session is non-interactive), finish the **Do** rows and return the pending questions with the exact commands for each.

## Step 3: Evidence before calling an unmerged branch obsolete

"Old" is not evidence. Check the default branch for the branch's substance:
- Key functions or test names the branch adds: `git diff origin/<D>...<b> | grep '^+'`, then `git grep -n <name> origin/<D>`.
- Files the branch deletes still on default? `git diff --name-only --diff-filter=D origin/<D>...<b>`.
- Dependency versions (`go.mod`, `package.json`) on the branch vs default.

Label each branch **superseded: <evidence>**, **not on default: <evidence>**, or **not verified**.

## Step 4: Ask

First print what the **Do** rows already changed (switches, fast-forwards, deleted local branches with SHAs). The question dialog can hide earlier text.

Then one `AskUserQuestion` call, up to 4 questions grouped by risk: merged-yours, merged-others, unmerged-stale, unmerged-real-work. Each option stands alone: repo, branch, author, date, one clause of evidence. Recommended option first, labelled `(Recommended)`. The real-work question gets a "Keep all" option.

## Step 5: Delete what was approved

Pin every remote delete to the SHA the user saw, so a branch someone pushed to meanwhile fails instead of vanishing:

```bash
git fetch -q origin
sha=$(git rev-parse "origin/$b")
git merge-base --is-ancestor "$sha" "origin/$D" || echo "$b is no longer merged: skip"   # merged groups only
git push origin "--force-with-lease=refs/heads/$b:$sha" ":refs/heads/$b"                 # several pairs per push
```

Local unmerged branches: `git branch -D <b>`. Then `git fetch --prune origin` and verify with `git ls-remote --heads origin`. If push output says "This repository moved", report it and offer `git remote set-url origin <new-url>`.

## Step 6: Final report

- Table: repo | branch | where (local/remote) | commit | why it was safe, or that the user approved it.
- Restore lines: `git branch <b> <sha>`, `git push origin <sha>:refs/heads/<b>`. Commits that were only local survive until `git gc` prunes them (2 weeks by default).
- What is left in each repo, and why.
- If `gh` is missing: PR status was not checked, and deleting a remote branch closes any open PR on it.

## Common mistakes

| Mistake | Fix |
|---|---|
| Deleting merged remote branches because the work is "safe" | Content is safe; the delete is still outward-facing. Ask |
| Ancestor check only, so squash-merged branches look unmerged | Use the script's `SQUASH` status |
| `git branch -d` refuses a merged branch | With no upstream it compares against `HEAD`; fast-forward the default first, or use `-D` on the script's verdict |
| Passing several names in one `$VAR` under zsh | zsh doesn't word-split; use bash or arrays |
| Switching branches with uncommitted changes | Never; leave that branch and report it |
| Labelling a branch obsolete because it is old | Step 3 evidence, or say "not verified" |
