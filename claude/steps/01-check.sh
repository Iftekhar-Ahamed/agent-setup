#!/bin/bash
# Check that this machine can be set up. Changes nothing.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "01 Check this machine"

has apt-get || die "This setup supports Ubuntu and Debian only (apt-get not found)."
ok "Ubuntu or Debian"

has claude || die "Claude Code is not installed or not on PATH. Install it, open a new terminal and rerun."
version=$(claude --version | awk '{print $1}')
ok "Claude Code $version"

oldest=2.1.346
if [ "$(printf '%s\n' "$oldest" "$version" | sort -V | head -n1)" != "$oldest" ]; then
  warn "This setup was made for Claude Code $oldest or later. Run: claude update"
fi
exit 0
