---
name: matched-runs
description: Measure a simulation or balance change with matched comparison runs (same seeds and sites, change on against off, from fixed-commit worktrees, within the four-process limit), then report the tables honestly. Use whenever a change to families, economy, land or the player's levers needs evidence, or the owner asks for runs.
argument-hint: "<what is being compared>"
---

# Matched runs

The owner judges changes by matched simulations and an honest account of costs. Compare: $ARGUMENTS

## 1. Fix the comparison before running anything

- Name the harness from `docs/TESTING.md` (usually `tests/sim/divergence_check.gd` through `scripts/run_divergence.ps1`, or the system's own `*_check.gd`).
- Decide base against new: a switch on the same commit (`--meta=…`, `--no-…`, a policy) is best. Otherwise use two commits.
- Fix the decision weights and the run size now (environments, conditions, policies, starts, years). Don't change them after seeing results. If the owner said not to run simulations yet, stop here and report the plan.

## 2. Run from fixed-commit worktrees

The owner playtests from the main folder, so never run batches there.

```powershell
git -c safe.directory=* worktree add --detach ..\ngg-runs-<label> <commit>
$env:GODOT_BIN = (Get-Content .godot-exe).Trim()
.\scripts\run_divergence.ps1 -Label <Base> -ProjectRoot ..\ngg-runs-<label> [-Extra "--meta=..."] [-Policies a,b] [-Starts N]
.\scripts\run_divergence.ps1 -Label <New>  -ProjectRoot ..\ngg-runs-<label> -Extra "..."
```

- **At most four Godot processes in total**, across every worktree. `run_divergence.ps1` uses three by default; two batches at once must share them (`-Parallel 2` each).
- A 12-town, 6-year batch takes 20–60 minutes per process. Start batches in the background and wait for them to finish rather than polling.
- Logs go to `test-logs/div/<Label>/`, with the commit in `run.txt`. To stop a batch, stop only the runner pid in `run.txt` and its children. Never stop other Godot processes (the owner's editor or game).

## 3. Compare and report

```powershell
.\scripts\compare_divergence.ps1 -Base <Base> -New <New> -OutFile docs\<area>\<label>_results.md
```

Report:
- the numbers (people, towns ok, failures) as base, then new;
- invariant violations;
- **costs said plainly**, even when they make the feature look bad.

If a result is bad, isolate the cause with switches and list options for the owner. Don't tune to make it look good, and don't create shortages artificially. Record the result in the design doc for the system.

## 4. Clean up

Remove the run worktrees you created (`git worktree remove ..\ngg-runs-<label>`) once their results are written down. Leave the worktrees of other sessions alone.
