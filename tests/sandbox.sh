#!/usr/bin/env bash
# Runs desktop.sh against a fake HOME with stubbed sudo/pacman/paru/mise; checks pacman-failure abort, links, backups, idempotency.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp -r "$SRC" "$T/repo"; rm -f "$T/repo/config/mango/noctalia.conf" "$T/repo/config/mango/cfg/monitors.conf"
mkdir -p "$T/bin" "$T/home/.config/mango"
echo old > "$T/home/.config/mango/config.conf"
for c in pacman paru mise; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$T" > "$T/bin/$c"; done
printf '#!/bin/sh\nexec "$@"\n' > "$T/bin/sudo"; chmod +x "$T"/bin/*
run() { HOME="$T/home" XDG_CONFIG_HOME= PATH="$T/bin:$PATH" "$T/repo/desktop.sh" >/dev/null; }
fail() { echo "FAIL: $*"; exit 1; }
C="$T/home/.config"

# pacman fails (conflict, network) → script must stop before touching configs.
mv "$T/bin/pacman" "$T/pacman.ok"; printf '#!/bin/sh\nexit 1\n' > "$T/bin/pacman"; chmod +x "$T/bin/pacman"
run && fail "script continued after pacman failure"
[[ "$(ls -A "$C")" == mango && ! -L "$C/mango" && "$(cat "$C/mango/config.conf")" == old ]] || fail "configs touched after pacman failure"
mv "$T/pacman.ok" "$T/bin/pacman"

run
for d in "$T"/repo/config/*/; do n=$(basename "$d"); [[ "$(readlink -f "$C/$n")" == "${d%/}" ]] || fail "$n not linked"; done
[[ "$(cat "$C"/mango.bak.*/config.conf)" == old ]] || fail "mango backup missing"
grep -q DP-1 "$C/mango/cfg/monitors.conf" || fail "desktop monitors not linked"
[[ -f "$C/mango/noctalia.conf" ]] || fail "noctalia.conf not created"
grep -q 'pacman -Syu --needed --noconfirm paru mise brave-bin' "$T/calls" || fail "pacman call: $(cat "$T/calls")"
grep -q '^paru' "$T/calls" && fail "paru called with empty pkgs-aur.txt"
grep -q '^mise install' "$T/calls" || fail "mise not run"

run
(( $(ls -d "$C"/*.bak.* | wc -l) == 1 )) || fail "re-run made extra backups"

git add -A -n . | grep -qE 'mango/noctalia.conf|cfg/monitors.conf' && fail "generated/host files not ignored"
echo PASS
