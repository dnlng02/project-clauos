#!/usr/bin/env bash
# Claude Code setup. Run on its own; desktop.sh / laptop.sh never call it.
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

((EUID)) || { echo "Run as your user, not root." >&2; exit 1; }

skills="$HOME/.claude/skills"
backups="$HOME/.claude/skills-bak" # outside skills/, or a backup could load as a second plugin

# Symlink a plugin dir into ~/.claude/skills; an existing one is moved to skills-bak.
link_skill() {
    local src="$1" name dst
    name="$(basename "$src")" dst="$skills/$name"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        return
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        mkdir -p "$backups"
        mv "$dst" "$backups/$name.$(date +%Y%m%d-%H%M%S)"
        log "backed up $dst to $backups"
    fi
    ln -s "$src" "$dst"
    log "linked $dst"
}

mkdir -p "$skills"
for src in "$REPO"/claude/skills/*/; do
    link_skill "${src%/}"
done

# no-email is third-party: fetched, not copied in. Pinned to the commit that was reviewed.
no_email="$HOME/.claude/vendor/claude-code-no-email"
pin=06ddeb65ba9d9d204ea88a534c363751d54f0787
[[ -d "$no_email" ]] || git clone -q https://github.com/AlexErrant/claude-code-no-email "$no_email"
git -C "$no_email" cat-file -e "$pin^{commit}" 2>/dev/null || git -C "$no_email" fetch -q
git -C "$no_email" -c advice.detachedHead=false checkout -q "$pin"
link_skill "$no_email/.claude/skills/no-email"
log "done. Start a new Claude session."
