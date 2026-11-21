# CLAUDE.md

## Project Overview

A household-rooted civilization sandbox: founding families on a frontier grow into lineages, Houses, and settlements, with culture and economics building on each other. Identity and status live in `project.md`.

The binding working rules, shared with other agents, are imported here: @AGENTS.md

Current status, unmerged branches and open owner decisions: `docs/HANDOFF.md`. Read it at the start of a session.

## Design Sources

Owner-confirmed and authoritative; check before changing gameplay. `docs/GAME_VISION.md` wins on conflict. Current direction: `docs/BUILDER_DIRECTION.md` (owner, 2026-11-16: a settlement builder whose citizens are families). Also `docs/IMPLEMENTATION_ROADMAP.md`, the system models (`docs/*_MODEL.md`), `docs/household_simulation_philosophy.md`, and `docs/PROJECT_OWNER_QUESTIONS.md`.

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
- **Hook:** `.claude/hooks/git_guard.ps1` blocks force-push, pushes to `main`, `reset --hard`, rebase, `clean -f`, amends and commits on `main`. A merge on `main` passes only when its message says "owner approved".

## Architecture

Details: `docs/ARCHITECTURE.md`.

- `scripts/app.gd` (main scene) runs menus and saves; `scripts/main.gd` is the game: input, UI, day ticking. `main.gd` is high-risk: no new simulation logic there, and a click that switches views must call `get_viewport().set_input_as_handled()`.
- `scripts/domain/` is the simulation (`city.gd`, `household.gd`, `building.gd`, and the town systems on `City`). Every economy number lives in `economy_balance.gd`.
- Saves (`scripts/persistence/`, `docs/SAVED_GAMES.md`): domain fields save automatically; new object-valued fields, caches, and new `main.gd` state need a line in `GameState`.
- The player builds by default (`docs/BUILDER_DIRECTION.md`): families live in it, and `HomeLadder` measures how each home lives (settlers, established, prosperous) from the needs it had. Towns where families lead (Town rules, `-- --families-lead`) use `FamilyInitiative` (taking up and improving work), `OccupationReview` (reconsidering it), `HouseholdEconomy` (secondary work, larders, proficiency), `TownSocial` with `TownRegard` (help, sharing, disputes, recognition, the Speaker), `GuidingWisdom` and `CommunityPriority` (the player's indirect levers). Decisions are scored terms with reasons and seeded noise (`FamilyInitiative.get_noise`), so a loaded game decides as the original would have.
- Building goes through one pipeline for player and families; nothing is placed finished in play (`City.add_building` is what a finished project calls). `docs/TOWN_BUILDING_MODEL.md`.
- Determinism: generated worlds per seed, town maps per site (no game RNG), and regional tiles a pure function of global position. The original `region_map_generator.gd` must stay byte-identical (fingerprint test). Call `RegionalTerrain.wait_for_tasks()` before quitting a script that streamed chunks.
- Never draw the town in `main.gd`'s `_draw`; the town map has its own view (`docs/TOWN_MAP.md`).
