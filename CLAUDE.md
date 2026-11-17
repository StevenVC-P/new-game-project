# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A household-rooted civilization sandbox: founding families on a frontier grow into lineages, Houses, and settlements, with culture and economics building on each other. Identity and status live in `project.md`.

**Read `AGENTS.md` first.** It holds the binding working rules: branch from `develop`, never work on or merge to `main` without review, high-risk files, and validation. Current status, open owner decisions, and gotchas: `docs/HANDOFF.md`.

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
```

Balance checks live in `tests/sim/` (opening, map luck, town building, planning, site variety). Write their output to a file: piping Godot's household log stalls it on Windows.

## Architecture

Details: `docs/ARCHITECTURE.md`.

- `scripts/app.gd` (main scene) runs menus and saves; `scripts/main.gd` is the game: input, UI, day ticking. `main.gd` is high-risk: no new simulation logic there, and a click that switches views must call `get_viewport().set_input_as_handled()`.
- `scripts/domain/` is the simulation (`city.gd`, `household.gd`, `building.gd`, and the town systems on `City`). Every economy number lives in `economy_balance.gd`.
- Saves (`scripts/persistence/`, `docs/SAVED_GAMES.md`): domain fields save automatically; new object-valued fields, caches, and new `main.gd` state need a line in `GameState`.
- The player builds by default (`docs/BUILDER_DIRECTION.md`): families live in it, and `HomeLadder` measures how each home lives (settlers, established, prosperous) from the needs it had. Towns where families lead (Town rules, `-- --families-lead`) use `FamilyInitiative` (taking up and improving work), `OccupationReview` (reconsidering it), `HouseholdEconomy` (secondary work, larders, proficiency), `TownSocial` with `TownRegard` (help, sharing, disputes, recognition, the Speaker), `GuidingWisdom` and `CommunityPriority` (the player's indirect levers). Decisions are scored terms with reasons and seeded noise (`FamilyInitiative.get_noise`), so a loaded game decides as the original would have.
- Building goes through one pipeline for player and families; nothing is placed finished in play (`City.add_building` is what a finished project calls). `docs/TOWN_BUILDING_MODEL.md`.
- Determinism: generated worlds per seed, town maps per site (no game RNG), and regional tiles a pure function of global position. The original `region_map_generator.gd` must stay byte-identical (fingerprint test). Call `RegionalTerrain.wait_for_tasks()` before quitting a script that streamed chunks.
- Never draw the town in `main.gd`'s `_draw`; the town map has its own view (`docs/TOWN_MAP.md`).
