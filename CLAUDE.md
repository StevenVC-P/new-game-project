# CLAUDE.md

## Project Overview

A household-rooted civilization sandbox: founding families on a frontier grow into lineages, Houses, and settlements, with culture and economics building on each other. Identity and status live in `project.md`.

The binding working rules, shared with other agents, are imported here: @AGENTS.md

Current status, unmerged branches and open owner decisions: `docs/HANDOFF.md`. Read it at the start of a session.

## Design Sources

Owner-confirmed and authoritative; check before changing gameplay. `docs/GAME_VISION.md` wins on conflict. Current direction: `docs/BUILDER_DIRECTION.md` (owner, 2026-11-16: a settlement builder whose citizens are families). The order of all work: `docs/MASTER_ROADMAP.md`. Also the system models (`docs/*_MODEL.md`), `docs/household_simulation_philosophy.md`, and `docs/PROJECT_OWNER_QUESTIONS.md`.

## Tech Stack

Godot 4.6 (Forward Plus, Jolt Physics), GDScript only. No external dependencies.

## Commands

The Godot executable path is in the local, untracked `.godot-exe` file. Every test, balance check, and screenshot script: `docs/TESTING.md`.

```powershell
# Validate (headless import pass; the pre-commit gate)
$env:GODOT_BIN = (Get-Content .godot-exe).Trim(); .\scripts\validate_project.ps1

# Run one test (tests extend SceneTree and quit with a non-zero code on failure)
& (Get-Content .godot-exe).Trim() --headless --path . --script res://tests/founding_city_validation.gd

# Every rules test, four at a time; summary in test-logs/<time>/summary.txt ("-Filter quarry*" for some)
.\scripts\run_tests.ps1
```

Balance checks live in `tests/sim/` (opening, map luck, town building, planning, site variety). Write their output to a file: piping Godot's household log stalls it on Windows.

Git refuses this repo without an override (`.git` has another owner): run it as `git -c safe.directory=* …`.

## Claude Code Setup

- **Skills:** `test-gate` (validate and every test before a commit or merge), `matched-runs` (balance comparisons from fixed-commit worktrees), `close-milestone` (bringing `HANDOFF.md` and the design docs up to date).
- **Rules by area:** `.claude/rules/` loads when you touch saves, maps, the main scene, simulation or tests.
- **Agents** (`.claude/agents/`, read-only reviewers): `save-determinism-auditor` before merging simulation, map or save changes; `balance-reviewer` on run results before they reach the owner; `vision-keeper` on proposals and for docs cleanup; `playtest-analyst` after the owner plays.
- **Hook:** `.claude/hooks/git_guard.ps1` blocks force-push, pushes to `main`, `reset --hard`, rebase, `clean -f`, amends and commits on `main`. A merge on `main` passes only when its message says "owner approved".

## Architecture

Where everything lives: `docs/ARCHITECTURE.md`. The rules that keep it working load by area from `.claude/rules/`.

- `scripts/app.gd` runs menus and saves; `scripts/main.gd` is the game (input, UI, day ticking) and gets no new simulation logic.
- `scripts/domain/` is the simulation: `city.gd`, `household.gd`, `building.gd`, and the town systems on `City`. Every economy number is in `economy_balance.gd`.
- The default rules (the player builds; families leading is a choice) are in `AGENTS.md`'s North Star. The systems behind each are in `docs/ARCHITECTURE.md`.
