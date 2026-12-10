# CLAUDE.md

See README.md (usage, risks) and SPEC.md (decisions).

- Never run `desktop.sh` / `laptop.sh` on the live machine. Test with `tests/sandbox.sh`.
- `.gitignore` is a whitelist: a new tracked config file needs a `!` line.
- Public repo: no secrets, emails, or personal notes.

## Future fixes
- Pre-commit secret guard: `.githooks/pre-commit` blocks staged diffs containing `/home/`, `token`, `password`, `secret`, `api_key`; enable with `git config core.hooksPath .githooks`. (Or make the repo private instead.)
