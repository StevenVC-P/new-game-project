---
paths:
  - "scripts/dev/**"
  - ".claude/hooks/**"
---

# Dev tools and the guard

Tool list: `scripts/dev/README.md`.

- **The tools exist to save agents' context.** Full output goes to a file under `test-logs/`, and the screen gets a digest: a verdict line first, then at most about 40 lines. Offer `--json` / `-Json` for machine use.
- PowerShell 5.1 compatible (no `??`, ternary or `&&`), and **ASCII only**: 5.1 reads a BOM-less script as ANSI, so a `·` prints as `Â·`. Check with `[System.Management.Automation.Language.Parser]::ParseFile`.
- Python: the standard library only; read logs with `encoding="utf-8-sig", errors="replace"`; write with `newline=''` on Windows.
- Every Godot start goes through `Wait-GodotSlot` (`godot_common.ps1`). Stop a run only by its process id (`Stop-ProcessTree`), never by name.
- **The guard** (`.claude/hooks/git_guard.ps1`) and the git hooks (`scripts/dev/githooks/`) enforce AGENTS.md's git rules. After changing either, run `.\scripts\dev\test_guard.ps1` (86+ cases, about 30 s) and add a case for the change. Sprint sessions can't change them; in owner sessions the change asks first.
- After changing a git hook's source, the owner reinstalls it: `.\scripts\dev\install_git_hooks.ps1`.
