#!/bin/bash
# Run on the PC: copy this folder into a Docker microVM and run the setup there.
# Usage: ./microvm.sh <microvm-name>
. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

vm=${1:-}
[ -n "$vm" ] || die "Usage: ./microvm.sh <microvm-name>   (sbx ls shows the names)"
has sbx || die "sbx is not installed. Run this on the PC, not inside the microVM."

# Remove the last copy first, or sbx would put the new one inside it.
home=$(sbx exec "$vm" bash -lc 'rm -rf ~/claude-setup && echo "$HOME"') && [ -n "$home" ] \
  || die "Could not reach '$vm'. Check the name with: sbx ls"
sbx cp "$ROOT" "$vm:$home/claude-setup" || die "Could not copy the setup into $vm"

# Lets this PC's browser open plannotator pages from the microVM. Only this PC can reach the port.
sbx port ls "$vm" | grep -q 19432 || sbx port publish "$vm" 127.0.0.1:19432:19432 >/dev/null \
  || warn "Port 19432 is not open, so plannotator pages from $vm won't load. Is another microVM using it?"

sbx exec "$vm" bash -lc '~/claude-setup/setup.sh'
