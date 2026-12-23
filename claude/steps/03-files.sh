#!/bin/bash
# Copy everything under files/ to the same place under ~/.claude.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "03 Skills, hooks and status line"

while IFS= read -r -d '' src; do
  rel=${src#"$ROOT"/files/}
  dest="$CLAUDE_DIR/$rel"
  if cmp -s "$src" "$dest"; then ok "$rel"; continue; fi
  if [ -e "$dest" ]; then
    backup "$dest" || { fail "could not back up $rel, left it alone"; continue; }
    warn "$rel was different; old copy is in $BACKUP_DIR"
  fi
  if mkdir -p "$(dirname "$dest")" && cp -p "$src" "$dest"; then did "$rel"; else fail "$rel"; fi
done < <(find "$ROOT/files" -type f -print0 | sort -z)
exit $FAILED
