---
name: matched-runs
description: Measure a simulation or balance change with matched comparison runs (same seeds and sites, change on against off, from fixed-commit worktrees, within the four-process limit), then report the tables honestly. Use whenever a change to families, economy, land or the player's levers needs evidence, or the owner asks for runs.
argument-hint: "<what is being compared>"
---

# Matched runs

The owner judges changes by matched simulations and an honest account of costs. Compare: $ARGUMENTS

## 0. Is a matched measure due?

Only when a change is about to be proposed as the default, or the owner asks (owner, 2026-12-13: more development per token; `.claude/rules/tokens.md`). A milestone that ships off by default gets the gate and the smoke run in step 2, nothing more. Batch the milestones waiting for the default into one measure. When a second fix fails the same smoke check, stop and test the assumption both fixes share before running anything else.

## 1. Fix the comparison before running anything

- Name the harness from `docs/TESTING.md` (usually `tests/sim/divergence_check.gd` through `scripts/run_divergence.ps1`, or the system's own `*_check.gd`).
- Decide base against new: a switch on the same commit (`--meta=…`, `--no-…`, a policy) is best. Otherwise use two commits.
- Fix the decision weights and the run size now (environments, conditions, policies, starts, years). Don't change them after seeing results. If the owner said not to run simulations yet, stop here and report the plan.

## 2. Smoke first (minutes, not hours)

Before a batch, play two towns for a year with the change on. A crash, an invariant violation or a town that differs when the feature should be inert shows up here, before the batch costs an hour:
```powershell
.\scripts\dev\godot_run.ps1 tests/sim/divergence_check.gd -ScriptArgs "--environments=forested,marginal --starts=1 --years=1 --repeat <extra>" -Filter '^\[DIV\] (SUM|INV|REPEAT)'
```
`--repeat` plays each town twice and compares monthly fingerprints (determinism). Fix what the smoke run shows, then run the batch.

## 3. Run from fixed-commit worktrees

The owner playtests from the main folder, so never run batches there.

```powershell
git -c safe.directory=* worktree add --detach ..\ngg-runs-<label> <commit>
.\scripts\run_divergence.ps1 -Label <Base> -ProjectRoot ..\ngg-runs-<label> [-Extra "--meta=..."] [-Policies a,b] [-Starts N]
.\scripts\run_divergence.ps1 -Label <New>  -ProjectRoot ..\ngg-runs-<label> -Extra "..."
```
The runners find Godot themselves (GODOT_BIN, the worktree's `.godot-exe`, or the main folder's).

- **At most four Godot processes in total**, across every worktree and session, the owner's editor included. The runners count every Godot process on the machine and wait for a slot. `run_divergence.ps1` uses three by default; two batches at once share them (`-Parallel 2` each), and a gate running meanwhile slows both.
- A 12-town, 6-year batch takes 20–60 minutes per process. Start batches with `run_in_background` and wait for the completion notice; the guard blocks sleep-and-check waits.
- Logs go to `test-logs/div/<Label>/`, with the commit in `run.txt`. To stop a batch, stop only the runner pid in `run.txt` and its children. Never stop other Godot processes (the owner's editor or game).

## 4. Compare and report

```powershell
python scripts/dev/sim_digest.py --base test-logs/div/<Base> --new test-logs/div/<New>    # the decision: paired change, better/worse, sign test
python scripts/dev/sim_digest.py test-logs/div/<New> --by env                            # per environment, invariants, repeats
.\scripts\compare_divergence.ps1 -Base <Base> -New <New> -OutFile docs\<area>\<label>_results.md   # the tables for the doc
```
A difference the sign test calls within noise is reported as noise, whatever its median.

Report:
- the numbers (people, towns ok, failures) as base, then new;
- invariant violations;
- **costs said plainly**, even when they make the feature look bad.

If a result is bad, isolate the cause with switches and list options for the owner. Don't tune to make it look good, and don't create shortages artificially. Record the result in the design doc for the system.

## 5. Scale and complexity (each phase, and for any change to per-day work)

```powershell
.\scripts\dev\godot_run.ps1 tests/benchmarks/scale_check.gd -Filter '\[SCALE\]'                      # a day's cost as a town grows, 10 to 800 households
.\scripts\dev\godot_run.ps1 tests/benchmarks/population_scale_benchmark.gd -Filter '\[POP\]' -TimeoutSeconds 3600
python scripts/dev/project_index.py loops --by-file                                                 # direct household loops (the roadmap's review count)
```
Compare against the numbers in `docs/phase1/P1-5_scale.md` and the base's loop count. A rise needs a reason in the report.

## 6. Clean up

Remove the run worktrees you created (`git worktree remove ..\ngg-runs-<label>`) once their results are written down. Leave the worktrees of other sessions alone.
