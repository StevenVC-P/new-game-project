---
name: test-gate
description: Run this project's pre-commit and pre-merge gate (headless import validation, then every rules test) and report pass counts honestly. Use before committing finished work, before any merge into develop, and when asked whether the tests pass.
argument-hint: "[test filter, e.g. town_ledger*]"
---

# Test gate

Run from the worktree being committed, not the owner's main folder unless that is where the work is.

1. **Validate** (catches load, import and parse errors, not gameplay bugs):
   ```powershell
   $env:GODOT_BIN = (Get-Content .godot-exe).Trim(); .\scripts\validate_project.ps1
   ```
   A failure stops the gate. Fix it before running tests, because a parse error fails every test after it.

2. **Run the rules tests** (four at a time, which is the owner's whole process limit, so start no other Godot run meanwhile):
   ```powershell
   .\scripts\run_tests.ps1            # everything
   .\scripts\run_tests.ps1 -Filter "$ARGUMENTS"   # only when a filter was given
   ```
   It writes `test-logs/<time>/summary.txt`, one line per test, and reruns the known flaky `world_map_flow_validation` once if it fails. Read the summary file; don't pipe Godot output.

3. **For each failure**, read its log in the same folder. Before calling a failure pre-existing, reproduce it on the base commit (a detached worktree of `develop`), as the workspace's test gate requires. Otherwise it counts as caused by this change.

4. **Behavior changes** also need the balance check that covers them (`docs/TESTING.md`, and the `matched-runs` skill). The rules tests don't measure balance.

5. **Report** in this form: validation result; `N of M tests pass`; each failure with its cause and whether it is pre-existing (with the proof); any balance check run or still owed.

Passing the gate allows a commit on the feature branch. It does not by itself allow a merge: see `AGENTS.md`, Branches and Commits.
