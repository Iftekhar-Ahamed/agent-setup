#!/bin/bash
# Check that everything is in place. Changes nothing.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "06 Verify"

for tool in claude git curl jq node; do
  has "$tool" || fail "$tool is missing: ./steps/02-tools.sh"
done
has jq && has claude || exit 1
[ $FAILED -eq 0 ] && ok "tools"

before=$FAILED; FAILED=0
while IFS= read -r -d '' src; do
  rel=${src#"$ROOT"/files/}
  cmp -s "$src" "$CLAUDE_DIR/$rel" || fail "$rel is missing or different: ./steps/03-files.sh"
done < <(find "$ROOT/files" -type f -print0)
[ $FAILED -eq 0 ] && ok "skills, hooks and status line"
FAILED=$((FAILED | before))

if [ -s "$SETTINGS" ] && [ "$(merged_settings | jq -S .)" = "$(jq -S . "$SETTINGS")" ]; then
  ok "settings"
else
  fail "settings are incomplete: ./steps/04-settings.sh"
fi

if wanted_plugins | grep -q '^plannotator '; then
  if has_plannotator; then
    ok "plannotator program and commands"
  else
    fail "the plannotator program or its commands are missing: ./steps/05-plugins.sh"
  fi
fi

plugins=$(claude plugin list --json) || die "Could not list plugins"
while read -r name _; do
  case $(jq -r --arg n "$name@" 'map(select(.scope == "user" and (.id | startswith($n))) | .enabled) | if length == 0 then "missing" else any end' <<<"$plugins") in
    true)  ok "plugin $name" ;;
    false) warn "plugin $name is installed but turned off" ;;
    *)     fail "plugin $name is missing: ./steps/05-plugins.sh" ;;
  esac
done < <(wanted_plugins)
exit $FAILED
