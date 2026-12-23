# shellcheck shell=bash disable=SC2034
# Helpers shared by setup.sh and the steps. Sourced, not run.
set -uo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CLAUDE_DIR="$HOME/.claude"
SETTINGS="$CLAUDE_DIR/settings.json"
# setup.sh exports this, so one full run keeps all its backups in one folder.
BACKUP_DIR="${BACKUP_DIR:-$CLAUDE_DIR/setup-backups/$(date +%Y%m%d-%H%M%S)}"
FAILED=0
# plannotator installs here. A new machine may not have it on PATH yet.
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac

title() { printf '\n== %s\n' "$*"; }
ok()    { printf '  ok       %s\n' "$*"; }
did()   { printf '  changed  %s\n' "$*"; }
warn()  { printf '  warning  %s\n' "$*"; }
fail()  { printf '  FAILED   %s\n' "$*" >&2; FAILED=1; }
die()   { fail "$*"; exit 1; }
has()   { command -v "$1" >/dev/null 2>&1; }

# True if the plannotator program and its /plannotator-* commands are installed.
# They are skills, or files in commands/ where the skills folder is read-only (see step 05).
PLANNOTATOR_COMMANDS="review annotate last inbox"
has_plannotator() {
  local c
  has plannotator || return 1
  for c in $PLANNOTATOR_COMMANDS; do
    [ -s "$CLAUDE_DIR/skills/plannotator-$c/SKILL.md" ] || [ -s "$CLAUDE_DIR/commands/plannotator-$c.md" ] || return 1
  done
}

# Copy a file from ~/.claude into this run's backup folder.
backup() {
  local dest="$BACKUP_DIR/${1#"$CLAUDE_DIR"/}"
  mkdir -p "$(dirname "$dest")" && cp -p "$1" "$dest"
}

# Print the current settings plus whatever config/settings.json adds.
# Existing values win. Lists of permission rules and hooks are combined.
merged_settings() {
  local current='{}'
  [ -s "$SETTINGS" ] && current=$(cat "$SETTINGS")
  jq -n --argjson have "$current" --slurpfile repo "$ROOT/config/settings.json" '
    def commands: [.. | .command? // empty];
    $repo[0] as $add
    | $have * ($add * $have)
    | reduce ($add.permissions // {} | to_entries[] | select(.value | type == "array")) as $p (.;
        ($have.permissions[$p.key] // []) as $old
        | .permissions[$p.key] = $old + ($p.value - $old))
    | reduce ($add.hooks // {} | to_entries[]) as $h (.;
        ($have.hooks[$h.key] // []) as $old
        | ($old | commands | map(split("/")[-1])) as $known
        | .hooks[$h.key] = $old + [$h.value[]
            | select(commands | map(split("/")[-1]) | any(. as $c | $known | index($c)) | not)])
    # The Docker status line prints nothing, so swap in one that runs both.
    | if .statusLine.command == "/usr/local/bin/sbx-claude-hook claude-status"
      then .statusLine.command = "bash ~/.claude/statusline-sbx.sh" else . end
    # In a microVM, plannotator must use the port that microvm.sh opens to the PC.
    | if .statusLine.command == "bash ~/.claude/statusline-sbx.sh"
      then .env = {PLANNOTATOR_REMOTE: "1", PLANNOTATOR_PORT: "19432"} + (.env // {})
        # Rerun it every 5 seconds, so its Annotate link shows up while Claude waits on a page.
        | .statusLine = {refreshInterval: 5} + .statusLine else . end'
}

# Print "name marketplace source" for each line of config/plugins.txt.
wanted_plugins() {
  sed -e 's/#.*//' "$ROOT/config/plugins.txt" | awk 'NF { split($1, id, "@"); print id[1], id[2], $2 }'
}
