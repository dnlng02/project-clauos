#!/usr/bin/env bash
# Runs desktop.sh and claude.sh against a fake HOME with stubbed sudo/pacman/paru/mise; checks pacman-failure abort, links, backups, idempotency.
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

# claude.sh is separate: desktop.sh leaves ~/.claude alone; claude.sh links plugins and backs up outside skills/.
[[ ! -e "$T/home/.claude" ]] || fail "desktop.sh touched ~/.claude"
K="$T/home/.claude"; mkdir -p "$K/skills/usage"; echo old > "$K/skills/usage/mine"
# git is stubbed so the test stays offline.
mkdir "$T/gitbin"
printf '#!/bin/sh\necho "git $*" >> "%s/calls"\nif [ "$1" = clone ]; then for d; do :; done; mkdir -p "$d/.claude/skills/no-email"; fi\n' "$T" > "$T/gitbin/git"; chmod +x "$T/gitbin/git"
claude_run() { HOME="$T/home" PATH="$T/gitbin:$PATH" "$T/repo/claude.sh" >/dev/null; }
claude_run
for d in "$T"/repo/claude/skills/*/; do n=$(basename "$d"); [[ "$(readlink -f "$K/skills/$n")" == "${d%/}" ]] || fail "claude: $n not linked"; done
[[ "$(cat "$K"/skills-bak/usage.*/mine)" == old ]] || fail "claude: backup missing"
claude_run
[[ "$(ls "$K/skills")" == $'no-email\nusage' ]] || fail "claude: unexpected entries in skills/"
[[ "$(readlink -f "$K/skills/no-email")" == "$K/vendor/claude-code-no-email/.claude/skills/no-email" ]] || fail "claude: no-email not linked"
grep -q 'checkout -q 06ddeb6' "$T/calls" || fail "claude: no-email not pinned"
(( $(grep -c '^git clone' "$T/calls") == 1 )) || fail "claude: re-run cloned again"
(( $(ls "$K/skills-bak" | wc -l) == 1 )) || fail "claude: re-run made extra backups"
echo PASS
