---
name: test-gate
description: Run this project's pre-commit and pre-merge gate (headless import validation, then every rules test) and report pass counts honestly. Use before committing finished work, before any merge into develop or a sprint base, and when asked whether the tests pass.
argument-hint: "[test filter, e.g. town_ledger*]"
---

# Test gate

Run from the worktree being committed, not the owner's main folder unless that is where the work is.

1. **Run the gate** (one call: the import pass, then every rules test within the four-process limit, then a digest of each failure):
   ```powershell
   .\scripts\dev\gate.ps1                       # the gate
   .\scripts\dev\gate.ps1 -Filter "$ARGUMENTS"  # only when a filter was given; a partial run never counts as the gate
   ```
   It prints a line like `GATE <branch> @ <commit> | validate ok (13s) | tests 71 of 71 pass (296s)`, plus one line for each failure with its first error and log path. It records the result in `test-logs/last_gate.json`. Exit codes: 0 pass, 1 test failures, 2 validation failed (tests not run, since a parse error fails every test after it).
   Fallback, by hand: `scripts/validate_project.ps1`, then `scripts/run_tests.ps1`; read `test-logs/<time>/summary.txt`. Don't pipe Godot output.

2. **For each failure**, open its log at the error the digest names (`python scripts/dev/log_digest.py <log>` for more). Before calling a failure pre-existing, reproduce it on the base commit in a detached worktree (`git worktree add --detach ..\<leaf>-base <base>`), as the workspace's test gate requires. Otherwise it counts as caused by this change. The known flaky `world_map_flow_validation` is rerun once automatically.

3. **Behaviour changes** also need the balance check that covers them (`docs/TESTING.md`, the `matched-runs` skill). The rules tests don't measure balance.

4. **Report** in this form: validation result; `N of M tests pass`; each failure with its cause and whether it is pre-existing (with the proof); any balance check run or still owed.

Passing the gate allows a commit on the feature or sprint branch. A full green gate also allows the merge into `develop`; `main` waits for the owner (`AGENTS.md`, Branches and Commits).

**After a merge into `develop`, run an import pass in the main folder** (`& (Get-Content .godot-exe).Trim() --headless --path . --import`). The owner plays from there, and until it is run the game doesn't know any class the merge added and won't start outside the editor.
