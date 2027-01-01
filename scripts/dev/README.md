# Dev tools

Deterministic helpers, so agents run a script instead of reasoning through logs. Run from the worktree's root, in PowerShell. Every tool finds Godot itself (GODOT_BIN, `.godot-exe` here or in the main folder), waits for a slot under the owner's four-Godot-process limit, keeps full logs in `test-logs/`, and prints a short digest.

| Tool | What it does | Output |
|---|---|---|
| `gate.ps1 [-Filter x*]` | the gate: import pass, then every rules test, then a digest of each failure | `GATE ... tests N of M pass`; `test-logs/last_gate.json`; exit 0, 1 or 2 |
| `export_build.ps1 [-Days 360]` | exports the Windows release build and has it play itself: found, play, save, load, pictures of each screen | `EXPORT ok`, `CHECK ok`; `build/check/report.json` and PNGs; exit 0 or 1 |
| `godot_run.ps1 <script> [-ScriptArgs ".."] [-Filter re]` | one test, sim or benchmark script, headless (`-Windowed` for captures: off screen and silent, `-Shown` to see it) | `RUN ... ok/FAILED/SCRIPT ERRORS` plus a digest; `test-logs/run/<time>-<name>/` |
| `profile.ps1 <script> [-ScriptArgs ".."] [-By total] [-Match text]` | which functions a script that ends by itself spends its time in, by Godot's own profiler | a table; the whole output in `test-logs/profile.txt` |
| `play.py <session folder> <command>` | one mouse or key command to a game started with `tests/visual/remote_play.gd`, so that someone who has seen only the screen can play it (`docs/SCREEN_QUESTIONS.md`) | the path of the next picture, and a question when one is waiting |
| `screen_report.py <session folder>... [--json]` | what that player could and couldn't tell from the screen, against the save | `SCREEN ...`, then a line a question, worst first |
| `blind_player_guard.py [--test]` | the `blind-player` agent's hook: only `play.py` and its pictures | a refusal, or `21 of 21 cases pass` |
| `check_gd.ps1 [-Changed] [files]` | `--check-only` parse and compile check, about a second per file | `ok`/`FAIL` per file with its errors |
| `log_digest.py <logs> [--filter re] [--json]` | errors and warnings deduplicated with their script lines, matched lines, tail | a screenful, or JSON |
| `sim_digest.py <batches> [--by env]` / `--base B --new N` | divergence batches: towns ok, people, deaths, invariants, repeats; paired change with a sign test | a few lines, or JSON |
| `ten_views.py [--worlds=388-397] [--trial]` | the ten-view measure (lines 4 and 13): plays 85 pairs of games and prints the verdicts; `--trial`, the same games without each rule on trial | a line a game, then the marks |
| `project_index.py docs\|code\|loops [filter]` | one line per design doc or GDScript file; the household-loop count | compact text, or `--json` |
| `check_docs.py` | broken doc paths, docs missing from `docs/README.md`, and rows of `docs/BACKLOG.md` out of form | `docs ok`, or a list and exit 1 |
| `status.ps1` | branch, mode, uncommitted files, Godot in use, last gate, the backlog's counts and first open rows, board lines (the SessionStart hook) | six or seven `[ngg]` lines |
| `sprint.ps1 start\|launch\|status\|end` | the owner's sprint controls (`docs/sprint/README.md`) | |
| `test_guard.ps1` | the guard, permission and git-hook layers tested in a throwaway repo | `guard: N of N cases pass` |
| `fast_logs.ps1 [-Worktree p] [-Check]` | moves a worktree's `test-logs` (gitignored) to the SSD as a junction: Godot syncs every print to disk, and D: is a spinning disk (about 85 ms a synced write against 4 ms on C:); run it on each new worktree while nothing writes there | `test-logs -> C:\...
gg-test-logs\<worktree>` |
| `install_git_hooks.ps1 [-Check\|-Uninstall]` | installs `githooks/` into the repo's shared `.git/hooks` | |
| `godot_common.ps1` | shared helpers (dot-sourced by the others and by `scripts/run_*.ps1`) | |

Recipes:
```powershell
.\scripts\dev\godot_run.ps1 tests/sim/divergence_check.gd -ScriptArgs "--environments=forested,marginal --starts=1 --years=1 --repeat" -Filter '^\[DIV\] (SUM|INV|REPEAT)'   # smoke
python scripts/dev/sim_digest.py --base test-logs/div/B0 --new test-logs/div/S1                                                                              # decide
.\scripts\dev\godot_run.ps1 tests/benchmarks/scale_check.gd -Filter '\[SCALE\]'                                                                              # cost of a day
python scripts/dev/project_index.py docs petition                                                                                                           # find a doc
```
Python tools use only the standard library (Python 3.13+), except `make_engravings.py` (Pillow and numpy; turns the picture model's ink drawings into `assets/ui/`) and the three that make sounds: `make_sounds.py` needs numpy, `play_tunes.py` numpy and PyAV (ComfyUI's Python has both; it plays the season tunes from their notes and refuses one that whistles or hisses), and `record_sounds.py` the workspace's asset tool (`D:/AI/shared/asset-tools/README.md`).

- `python scripts/dev/token_budget.py [--since <ISO time>]`: the token split by kind of work (writing, planning, testing) against the owner's budget, from the session logs. Edits made through the shell count as writing since 2026-12-27; earlier reports filed them under planning, so their writing share reads far too low.
