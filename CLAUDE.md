# CLAUDE.md

## Project Overview

A household-rooted civilization sandbox: founding families on a frontier grow into lineages, Houses, and settlements, with culture and economics building on each other. Identity and status live in `project.md`.

The binding working rules, shared with other agents, are imported here: @AGENTS.md

Current status, unmerged branches and open owner decisions: `docs/HANDOFF.md`. Read it at the start of a session. What to work on next, and every known fault: `docs/BACKLOG.md`.

## Design Sources

Owner-confirmed and authoritative; check before changing gameplay. `docs/GAME_VISION.md` wins on conflict. Current direction: what a family does reaches the world and comes back (`docs/FAMILY_TO_WORLD.md`, owner 2026-12-29). Families lead and build everything; the player decides on culture, markets and the military, and towns grow into cities (`docs/CITIES_DIRECTION.md`, owner 2026-12-12; who plans the town is chosen at the founding, the player or its families, `docs/BUILD_THE_TOWN.md`, owner 2026-12-30; play rhythm in `docs/FAMILIES_LEAD_PLAY.md`). The builder mode is retired (`docs/archive/BUILDER_DIRECTION.md`). The market: `docs/MARKET_MODEL.md` (owner 2026-12-12: prices from supply and demand, families' demand from their own needs). The order of all work: `docs/MASTER_ROADMAP.md`. Every doc, and which to believe when two disagree: `docs/README.md`.

## Tech Stack

Godot 4.6 (Forward Plus, Jolt Physics), GDScript only. No external dependencies.

## Commands

The Godot executable path is in the local, untracked `.godot-exe` file. Every test, balance check, and screenshot script: `docs/TESTING.md`.

```powershell
# The gate: headless import pass, then every rules test; a few lines of output (test-logs/last_gate.json)
.\scripts\dev\gate.ps1

# Run one test or sim script; full log to a file, a digest on screen (tests quit non-zero on failure)
.\scripts\dev\godot_run.ps1 tests/founding_city_validation.gd

# Parse-check the GDScript files you changed (about a second each)
.\scripts\dev\check_gd.ps1 -Changed
```

The scripts find Godot themselves (GODOT_BIN, `.godot-exe` here or in the main folder). Every dev tool: `scripts/dev/README.md`. Balance checks live in `tests/sim/`. Write their output to a file: piping Godot's household log stalls it on Windows.

In the main folder, git refuses without an override (`.git` has another owner): run it as `git -c safe.directory=* …`. Worktrees work with plain git.

## Claude Code Setup

- **Skills:** `test-gate` (the gate before a commit or merge), `matched-runs` (smoke, then matched comparisons from fixed-commit worktrees; benchmarks), `close-milestone` (HANDOFF and the design docs up to date), `design-brief`, `implement-feature`, `player-agency-check`, and `sprint-loop` (directing an autonomous sprint).
- **Rules by area:** `.claude/rules/` loads when you touch saves, maps, the main scene, simulation, tests or the dev tools.
- **Agents** (`.claude/agents/`). Reviewers, read-only: `save-determinism-auditor` before merging simulation, map or save changes; `code-reviewer` on diffs; `balance-reviewer` on run results before they reach the owner; `vision-keeper` on proposals and for docs cleanup; `playtest-analyst` after the owner plays. Player: `blind-player`, who has only the screen and is asked what it shows (`docs/SCREEN_QUESTIONS.md`). Workers: `godot-engineer` (implements an assignment), `systems-designer` (design briefs), `sim-scientist` (experiments), `historian` (sourced facts).
- **Guard:** `.claude/hooks/git_guard.ps1` enforces `AGENTS.md`'s git rules on every Bash, PowerShell, Edit and Write call; its header lists what it blocks and asks. Tests: `scripts/dev/test_guard.ps1`.
- **Session start:** `scripts/dev/status.ps1` prints the branch, mode, last gate and, in a sprint, the board's resume lines.
- **Autonomous sprints:** `docs/sprint/README.md`.

## Architecture

Where everything lives: `docs/ARCHITECTURE.md`. The rules that keep it working load by area from `.claude/rules/`.

- `scripts/app.gd` runs menus and saves; `scripts/main.gd` is the game (input, UI, day ticking) and gets no new simulation logic.
- `scripts/domain/` is the simulation: `city.gd`, `household.gd`, `building.gd`, and the town systems on `City`. Every economy number is in `economy_balance.gd`.
- The default rules (families lead and build; the player decides on culture, markets and the military) are in `AGENTS.md`'s North Star. The systems behind each are in `docs/ARCHITECTURE.md`.
