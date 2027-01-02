---
name: implement-feature
description: Implement and validate one scoped feature or fix in this Godot 4.6 project, from an assignment or a brief to a committed, gate-passing change with its own test and an off switch. Use for any change to scripts/domain, scripts/world, scripts/ui, main.gd or tests.
argument-hint: "<assignment id, docs/BACKLOG.md row or brief path>"
---

# Implement a feature

Assignment: $ARGUMENTS

## 1. Locate (read little, read precisely)
- The brief or assignment, then the system's entry in `docs/ARCHITECTURE.md`.
- `python scripts/dev/project_index.py code <system>` to find files. Use Grep for the functions you'll touch, then read those functions and their callers, not whole files. `city.gd` and `main.gd` are thousands of lines.
- The rules for the area load when you read its files (`.claude/rules/`): saves, maps and determinism, the main scene, simulation, tests. Follow them.

## 2. Plan in three lines
Files to change (within your claim), the switch that turns the change off, and the test that will prove it. Unclear? Re-read the brief once, choose the reading closest to AGENTS.md's North Star, and note it under "Decisions made".

## 3. Build: this codebase's patterns
- **Simulation goes in `scripts/domain/`.** `main.gd` forwards input and carries out sidebar actions (`apply_city_action`); it gets no simulation logic.
- **Every number goes in `scripts/domain/economy_balance.gd`**, named, with a comment on what it means and where it came from.
- **Static helper classes** (`class_name X extends RefCounted`, static functions taking `city`), called from the daily `City.tick` or monthly `HouseholdMigration.advance_month` hooks, as `HomeLadder` does (and `TownPetitions`, where FL1 is merged). State lives on `City`, `Household` or `Building` fields.
- **Saves:** fields of plain types on domain objects save automatically. Object-valued fields, caches and new `main.gd` state need a line in `scripts/persistence/game_state.gd`. Decisions use seeded noise (`FamilyInitiative.get_noise`), never `randf()` or a shared RNG.
- **Decisions** are scored terms with reasons kept for traces and the UI.
- **Switch:** a city meta, `if city.has_meta("no_<feature>")`, set by tests and by `divergence_check.gd --meta=no_<feature>` (`HomeLadder.is_on` reads `no_home_ladder`), or a rules flag, so matched runs compare on against off. "Inert when unused" means a town that never meets the feature plays exactly as before. Test that.
- **Goods** move through `TownLedger`. Buildings come only from finished projects (`City.add_building`).
- **UI:** cards in `scripts/ui/town_sidebar/`. A click that switches views calls `get_viewport().set_input_as_handled()`. Check the card appears under the default rules.

## 4. Check while you work
- `.\scripts\dev\check_gd.ps1 -Changed` after each edit burst (a second per file).
- A new `class_name` needs the import pass before tests see it: `.\scripts\validate_project.ps1` (`gate.ps1` runs it).
- Quick runs of the tests you're writing: `.\scripts\dev\godot_run.ps1 tests/<your_test>.gd`.

## 5. Test
- A new system gets `tests/<system>_validation.gd`: `extends SceneTree` on its first line (the runner picks up only those), a `_check(condition, message)` helper that `push_error`s, `quit(1)` on any failure, and a print on success. Copy the shape of `tests/home_ladder_validation.gd` (or `tests/town_petitions_validation.gd` where FL1 is merged).
- Cover: the rule itself, edge cases (empty town, zero stock, first day, after a load), inert when unused, and a save round trip (save, load, play on, compare) for any new state.
- Add the test's command to `docs/TESTING.md` under its system.

## 6. Gate, commit, report
- `.\scripts\dev\gate.ps1`: validate ok and every test passing. A failure you believe pre-exists must be reproduced on the base commit in a detached worktree (`git worktree add --detach ..\<leaf>-base <base-commit>`), or it counts as yours.
- Commit on your assigned branch, with a message that says why, and the docs in the same commit.
- Return your agent file's RESULT block.
