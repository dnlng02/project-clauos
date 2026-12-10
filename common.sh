#!/usr/bin/env bash
# Shared setup. Sourced by desktop.sh / laptop.sh, which call: setup <host>
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# Package names from a list file, skipping comments and blank lines.
pkgs() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$1" | grep -v '^$' || true; }

install_packages() {
    log "pacman packages"
    mapfile -t repo_pkgs < <(pkgs "$REPO/packages.txt")
    sudo pacman -S --needed --noconfirm "${repo_pkgs[@]}"

    mapfile -t aur_pkgs < <(pkgs "$REPO/aur.txt")
    if ((${#aur_pkgs[@]})); then
        log "AUR packages"
        paru -S --needed --noconfirm "${aur_pkgs[@]}"
    fi
}

# Symlink each repo config dir into ~/.config; existing dirs moved to <name>.bak.<time>.
link_configs() {
    log "linking configs"
    mkdir -p "$CONFIG"
    local src name dst
    for src in "$REPO"/config/*/; do
        src="${src%/}" name="$(basename "$src")" dst="$CONFIG/$name"
        if [[ -L "$dst" && "$(readlink -f "$dst")" == "$src" ]]; then
            continue
        fi
        if [[ -e "$dst" || -L "$dst" ]]; then
            mv "$dst" "$dst.bak.$(date +%Y%m%d-%H%M%S)"
            log "backed up $dst"
        fi
        ln -s "$src" "$dst"
        log "linked $dst"
    done
    # mango sources this noctalia-generated file; must exist before noctalia first writes it.
    touch "$REPO/config/mango/noctalia.conf"
}

link_host() {
    local host="$1"
    log "host files: $host"
    ln -sfn "../../../hosts/$host/monitors.conf" "$REPO/config/mango/cfg/monitors.conf"
}

setup() {
    local host="$1"
    if ((EUID == 0)); then
        echo "Run as your user, not root (sudo is used where needed)." >&2
        exit 1
    fi
    [[ -d "$REPO/hosts/$host" ]] || { echo "Unknown host: $host" >&2; exit 1; }

    install_packages
    link_configs
    link_host "$host"
    log "mise runtimes"
    mise install
    log "done ($host). Log out and back in."
}
