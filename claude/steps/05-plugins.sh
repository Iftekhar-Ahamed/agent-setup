#!/bin/bash
# Install the plugins in config/plugins.txt that are missing, and the program plannotator needs.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "05 Plugins"

has jq || die "jq is missing. Run ./steps/02-tools.sh first."
installed=$(claude plugin list --json | jq -r '.[] | select(.scope == "user") | .id') \
  || die "Could not list plugins"
markets=$(claude plugin marketplace list --json | jq -r '.[].name') \
  || die "Could not list marketplaces"

# The installer also adds the /plannotator-* commands. It sets up no other coding agent, but if it
# finds one that reads ~/.agents/skills (such as OpenCode), it copies the commands there too.
# In some microVMs ~/.claude/skills is a read-only share from the PC. The installer can't write there but
# still reports success, so put the same files in ~/.claude/commands, which Claude Code also reads.
add_plannotator_commands() {
  local c version url
  version=$(plannotator --version | awk '{print $2}') && [ -n "$version" ] || return 1
  mkdir -p "$CLAUDE_DIR/commands" || return 1
  for c in $PLANNOTATOR_COMMANDS; do
    [ -s "$CLAUDE_DIR/skills/plannotator-$c/SKILL.md" ] && continue
    url="https://raw.githubusercontent.com/backnotprop/plannotator/v$version/apps/skills/claude/plannotator-$c/SKILL.md"
    curl -fsSL "$url" -o "$CLAUDE_DIR/commands/plannotator-$c.md" || return 1
  done
}
install_plannotator() {
  local script out
  script=$(mktemp) || return 1
  if out=$(curl -fsSL https://plannotator.ai/install.sh -o "$script" 2>&1 \
      && bash "$script" --non-interactive --no-extras --skip-codex --skip-gemini --skip-kiro \
        --skip-vibe --skip-opencode --skip-qwen --skip-zcode </dev/null 2>&1) \
      && { has_plannotator || { has plannotator && add_plannotator_commands && has_plannotator; }; }; then
    did "installed the plannotator program"
  else
    fail "could not install the plannotator program: $(tail -n 5 <<<"$out")"
  fi
  rm -f "$script"
}
if has_plannotator; then
  ok "plannotator program and commands"
elif wanted_plugins | grep -q '^plannotator '; then
  install_plannotator
fi

# </dev/null on every claude call, or it would swallow the rest of the list.
while read -r name market source; do
  # Match by name: the same plugin can come from two marketplaces.
  if grep -q "^$name@" <<<"$installed"; then ok "$name"; continue; fi

  # Without its program, the plugin's hooks would only give errors.
  if [ "$market" = plannotator ] && ! has plannotator; then
    fail "$name: skipped, the plannotator program is missing"; continue
  fi

  if ! grep -qx "$market" <<<"$markets"; then
    if out=$(claude plugin marketplace add "$source" </dev/null 2>&1); then
      markets+=$'\n'"$market"
    else
      fail "$name: could not add marketplace $source: $out"; continue
    fi
  fi

  if out=$(claude plugin install "$name@$market" --scope user </dev/null 2>&1); then
    did "installed $name"
  else
    fail "$name: $out"
  fi
done < <(wanted_plugins)
exit $FAILED
