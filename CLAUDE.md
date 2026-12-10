# CLAUDE.md

See README.md (usage, risks) and SPEC.md (decisions).

- Never run `desktop.sh` / `laptop.sh` on the live machine. Test with `tests/sandbox.sh`.
- Installing a package: give `spin <package>` (fish function, exact names only, no flags), not `sudo pacman`, so it is logged in `installs.log`. Never copy log entries into `pkgs-*.txt` unless asked.
- `.gitignore` is a whitelist: a new tracked config file needs a `!` line.
- Public repo: no secrets, emails, or personal notes.
- Any change to packages, config, scripts or tests → update README.md and SPEC.md in the same commit. One home per fact: link to a file instead of copying its contents into the docs.

## Future fixes
- Pre-commit secret guard: `.githooks/pre-commit` blocks staged diffs containing `/home/`, `token`, `password`, `secret`, `api_key`; enable with `git config core.hooksPath .githooks`. (Or make the repo private instead.)
