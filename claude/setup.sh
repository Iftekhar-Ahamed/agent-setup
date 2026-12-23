#!/bin/bash
# Run every step in order. Safe to rerun.
. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
export BACKUP_DIR

failed=()
for step in "$ROOT"/steps/[0-9]*.sh; do
  name=$(basename "$step")
  bash "$step" && continue
  failed+=("$name")
  case $name in
    01-*|02-*) break ;;   # everything after these depends on them
  esac
done

if [ ${#failed[@]} -gt 0 ]; then
  title "Finished with problems. Fix them, then rerun:"
  printf '  ./steps/%s\n' "${failed[@]}"
  exit 1
fi
title "All done. Restart any open Claude session to pick up the changes."
