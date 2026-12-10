# clauos — CachyOS fresh-install setup

Run **after** the CachyOS installer (it provides base system, GPU drivers, mango, noctalia, fish).

```bash
git clone https://github.com/dnlng02/project-clauos.git ~/Projects/project-clauos
cd ~/Projects/project-clauos
./desktop.sh   # or ./laptop.sh
```

Safe to re-run. Existing `~/.config/<app>` dirs are moved to `<app>.bak.<time>` before linking.

## What it does
1. `pacman -Syu --needed` everything in `pkgs-pacman.txt`; `paru` for `pkgs-aur.txt`.
2. Symlinks each `config/<app>` dir to `~/.config/<app>`.
3. Links `hosts/<host>/monitors.conf` into mango's config.
4. `mise install` (global runtimes from `config/mise/config.toml`).

## Claude Code setup (separate)
```bash
./claude.sh
```
Run whenever you like; `desktop.sh` / `laptop.sh` never touch `~/.claude`. Links each `claude/skills/<name>`, plus `no-email`, into `~/.claude/skills/` (an existing one is moved to `~/.claude/skills-bak/`). Start a new session afterwards.

- `usage`: plan usage % and reset countdown in the status line.
- `no-email`: hides your email from Claude. Cloned from https://github.com/AlexErrant/claude-code-no-email to `~/.claude/vendor/`, pinned to the commit set in `claude.sh`.

## Installing more packages
```fish
spin <package> ...   # pacman -Syu, then logs new installs to installs.log
```
Commit `installs.log` yourself when you like. To make a package part of fresh installs, add it to a `pkgs-*.txt` list.

## Layout
- `installs.log` — history written by `spin`; setup never reads it.
- `common.sh` — shared steps. `desktop.sh` / `laptop.sh` — per-machine entry points.
- `pkgs-pacman.txt`, `pkgs-aur.txt` — one package per line, `#` comments.
- `config/` — dotfiles. `.gitignore` is a **whitelist**: apps write state, backups and generated files into these dirs, only listed files are tracked. New config file to track → add a `!` line.
- `hosts/<host>/` — per-machine files (only `monitors.conf` today).

## Notes / known risks
- **Noctalia may replace links with plain files.** Noctalia rewrites its own `config.toml` and generates `mango/noctalia.conf`. Whole dirs are linked (not single files) so rewrites land in the repo, but after first run (and after noctalia updates) check:
  ```bash
  ls -ld ~/.config/noctalia ~/.config/mango   # both must be -> repo
  ```
  If one became a plain dir, move its changes into `config/` and re-run the script.
- **Theme colour files are not stored.** Noctalia generates them (alacritty/btop/gtk/qt/micro/mango themes) from the theme set in `config/noctalia/config.toml`. On a brand-new machine, if apps look unthemed after first login, re-pick the theme once in noctalia settings.
- **Not stored**: git config (public repo), secrets/SSH keys (set up by hand), `fish_variables` (all defaults), micro backups/buffers, gh config (all defaults; run `gh auth login` by hand), Telegram data (holds login session; log in by hand).
- **`Super+X`** (cycle window width) only works in the scroller layout, which is not the default; `Super+N` switches layouts (defaults in `config/mango/cfg/layout.conf`).
- **App workspaces**: some apps (Steam, CS2, chat) always open on a fixed workspace; see `config/mango/cfg/rules.conf`.
- **Wallpaper** is `config/noctalia/wallpaper.png`; to change the default, replace that file (the old one stays in git history).
- **Laptop** profile is a placeholder: add `monitor_rule` lines to `hosts/laptop/monitors.conf` and laptop-only steps to `laptop.sh` once hardware is known.
