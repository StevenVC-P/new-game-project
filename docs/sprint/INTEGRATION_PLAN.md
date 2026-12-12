# Integrating the 2026-11-27 sprint

Written 2026-12-12, on `chore/sprint-integration` (worktree `ngg-integrate`, from `sprint/2026-11-27/base` at a8b898d). Archive this page once develop holds the sprint.

**Goal:** one `develop` that holds everything the sprint proved, a current handoff, and a playtest build made from `develop` (`docs/PLAYTEST_PLAN.md`). `main` stays as it is until after the playtest.

## Where things stand

- `develop` hasn't moved since the sprint branched from it (f372a27). Bringing the sprint in is a **fast-forward with no conflicts** (checked with `git merge-tree`).
- The sprint base passed its gate at 38262a8 (96 of 96). Only the board has changed since.
- The sprint lock (`.git/ngg-sprint.lock`, since 2026-11-27) is still in place. While it exists, the git hooks refuse any change to `develop`, `main` or `master`. Only the owner can remove it.
- Three measurements stopped partway with no results: LEAD4 (uncommitted harness edit in `ngg-s-pol1f`), TOOLW3 and WIN1M.
- The sprint left an empty stray file in the owner's playtest folder: `tests/work_for_wood_validation.gd`. The real file is on the base.

## Why take the whole base, not pick items

The proven items (the speedup, map lenses, founding and newcomer cards, winter options, the food sale fix) sit among 251 sprint commits, and later work builds on earlier work. Picking them out one by one would mean conflicts and re-testing for no gain. Every unproven system is behind a switch that is off, and the gate checks that play with the switches off matches the base field for field. So: take the base whole, then remove the experiments that failed in a separate, reviewable step (step 8).

## What the build plays by default

- **Families lead** (owner, 2026-11-21, `docs/FAMILIES_LEAD_PLAY.md`): petitions, seasonal councils, a pause on each new decision. `-- --builder` founds a town the player builds.
- The calling card shows what the town would lose. Newcomers wait for the council. The newcomer card says what a family brings and how its values fit.
- Map lenses (Z on the town map). The founding window says what the land means and compares sites.
- Standing policies: a switch on the Community page.
- Winter stores options: they unlock after the problem they answer shows up.
- Four measured fixes are on (`SprintDefaults`; `docs/ARCHITECTURE.md`, Sprint defaults).
- About 10× faster months in grown towns (PERF1, PERF2).

Still off (switches only): cloth and pottery, water and wells, the tools outlook card and deficit petitions, families reckoning their own wood, cutting wood on shares, need-valued wood, cohesion and friction, the cost of neglecting petitions.

## Steps

| # | Step | Who | Check |
|---|---|---|---|
| 0 | End the sprint: `.\scripts\dev\sprint.ps1 end` (removes the lock; branches and worktrees stay) | **owner** | lock gone |
| 1 | Record the three unfinished measurements as dropped on the board, and finish the Sprint report (prioritized: integrate / needs more experiment / rejected / owner decisions) | Claude | board |
| 2 | Merge `feature/replay-start` (play a founded start again: the playtest needs it). Clean merge in simulation; touches `main.gd` and persistence | Claude | `replay_start_validation`, save audit |
| 3 | Fix **DEF-SAVE1**: a loaded town with a promoted help norm records a wisdom on its first day that the original hadn't yet. Restore the five keys `pol1f_terms_validation` leaves out of its comparison | Claude (opus review: persistence is high-risk) | the restored test, `save_game_validation` |
| 4 | Look into **DEF-UI1**: the fuel card's first read builds the logistics layout and marks stockpile tiles occupied. Fix it if it changes play or saves; otherwise record it | Claude | before/after GameState test |
| 5 | Optional, owner's call: turn the calling card's tools line on (`calling_tools_cost`). It changes only what the card says; LEAD3 found it accurate. It lets the playtest show whether a person reads the tools cost of a calling | **owner decides**, Claude builds | card test |
| 6 | Docs: rewrite `HANDOFF.md` (last updated 2026-11-16) to what is true now; fix `CLAUDE.md`, which still says the player builds by default | Claude | vision-keeper read |
| 7 | Full gate: validate, all tests, saves, determinism, the region-map fingerprint | Claude | gate green; the flaky wheel-zoom test re-run alone if it fails |
| 8 | **Fast-forward `develop`** to the branch. Not pushed (the owner pushes) | **owner's word** | `develop` = branch |
| 9 | Playtest build: the main folder checks out `develop`; delete the empty stray file; back up `saves/` | Claude, once the owner's editor is closed | game launches, founds a town |
| 10 | After the playtest, not before: remove the failed experiments' code, prune the ~45 worktrees, decide on `develop` → `main` | owner decides from the playtest | gate |

Steps 1–7 happen on this branch and need nothing from the owner except step 5's answer. Step 0 has to come before step 8.

## Candidates for removal at step 10

Measured and failed; each result is in `docs/sprint/results/`, and git keeps the code.

| Switch | Result |
|---|---|
| `work_for_wood` (WOOD4) | safe, inert: own work is worth more while wood is cheap |
| `wood_need_value` (WOOD5) | safe, misses its targets |
| `tools_deficit_work` (TOOLW) | the wise player's towns get smaller (p 0.04) |
| `neglect_lapses` (LEAD5–6) | half-engaged players do worse than none, which feels unfair |
| `ind1_cloth` (IND1M3) | the weaving chain costs people (−22% at year 6; not a paired test, p 0.15) |

Keep for now: `wood_reckoning` and its planning horizons (owner direction 2026-12-03), `tools_outlook` (the card warns, but the petition built on it failed), cohesion and friction (parked, not refuted), wells (URBM).

## Risks

- **Old saves.** The sprint added saved fields with defaults for old saves, but the owner's 2026-11-16 saves come from a branch the sprint never tested. Back them up and start fresh.
- **Measured by stand-ins only.** Nothing from the sprint has been played by a person. The playtest is the first real test of families lead with councils.
- **The tools wall** is still the main way towns collapse. A playtest town that grows will probably hit it around year 5–8.
