#!/bin/bash
# Add the settings in config/settings.json that are missing here. Existing values win.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "04 Settings"

has jq || die "jq is missing. Run ./steps/02-tools.sh first."
new=$(merged_settings) && [ -n "$new" ] \
  || die "Could not merge. Is $SETTINGS valid JSON? Nothing was changed."

if [ -s "$SETTINGS" ]; then
  if [ "$(jq -S . <<<"$new")" = "$(jq -S . "$SETTINGS")" ]; then
    ok "nothing to add"
    exit 0
  fi
  backup "$SETTINGS" || die "Could not back up $SETTINGS. Nothing was changed."
  ok "old settings are in $BACKUP_DIR"
fi

mkdir -p "$CLAUDE_DIR"
# Write to a temporary file first, so a crash can't leave half a settings file.
tmp=$(mktemp "$SETTINGS.XXXXXX") && printf '%s\n' "$new" >"$tmp" && mv "$tmp" "$SETTINGS" \
  || die "Could not write $SETTINGS"
did "$SETTINGS"
