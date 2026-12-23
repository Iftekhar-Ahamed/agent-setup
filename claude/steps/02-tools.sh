#!/bin/bash
# Install the command-line tools this setup needs, only if missing.
#   git, curl: skill and plugin downloads    jq: status line, hook, settings    node: ponytail
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
title "02 Tools"

missing=()
for tool in git curl jq node; do
  if has "$tool"; then ok "$tool"; else missing+=("$tool"); fi
done
[ ${#missing[@]} -eq 0 ] && exit 0

sudo=()
if [ "$(id -u)" -ne 0 ]; then
  has sudo || die "Need sudo to install: ${missing[*]}"
  sudo=(sudo)
fi

packages=("${missing[@]/#node/nodejs}")   # the apt package for node is called nodejs

# A new machine often runs its own apt at first boot, so wait up to 2 minutes for it.
for try in {1..24}; do
  out=$("${sudo[@]}" env LC_ALL=C apt-get update -qq 2>&1) && break
  if ! grep -q "Could not get lock" <<<"$out"; then
    warn "apt-get update had errors; trying the install anyway: $out"; break
  fi
  [ "$try" -eq 1 ] && ok "waiting for another apt to finish"
  sleep 5
done
"${sudo[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq -o DPkg::Lock::Timeout=120 "${packages[@]}" >/dev/null \
  || die "apt-get could not install: ${packages[*]}"

for tool in "${missing[@]}"; do
  if has "$tool"; then did "installed $tool"; else fail "$tool is still missing"; fi
done
exit $FAILED
