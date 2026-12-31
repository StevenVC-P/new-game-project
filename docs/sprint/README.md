# Autonomous Sprints

How Claude Code develops this game on its own for a stretch, and how the owner starts, watches and ends that. Set up 2026-11-27 (`chore/autonomous-studio`). The director's step-by-step procedure is the `sprint-loop` skill; this page is the overview.

## What a sprint is

A **mission prompt** from the owner (scope, authority, budget) runs in one Claude Code session, the **director**, in its own worktree on `sprint/<name>/base`. The director picks opportunities, has the project's agents design, build, measure and review them, commits each milestone on the sprint branch, and keeps `docs/sprint/BOARD.md` true. When it stops, the board's **Sprint report** says what changed, with evidence and costs, the decisions it made, and the decisions waiting for the owner. Nothing reaches `develop` or `main` until the owner merges it.

## What it may decide
- **Settled decisions** (`GAME_VISION.md`, HANDOFF → Decisions that stand, the roadmap's settled decisions) are never changed.
- **Open owner decisions** stay open. The sprint may build an option behind a switch, with the default unchanged, measure it, and recommend.
- **Everything else** within the mission and `AGENTS.md` (Design North Star, Game Identity) is the director's call, recorded with its reason in BOARD → Decisions.

## The team

| Agent | Does | Model |
|---|---|---|
| director (the session) | chooses, assigns, integrates, keeps the board | the session's |
| `systems-designer` | design briefs: decisions, systems, scale, grounding, measures | opus (medium effort) |
| `historian` | sourced historical facts and plausible ranges | sonnet |
| `godot-engineer` | implements one assignment, with a test and a switch | sonnet (opus only for high-risk or cross-system work, or after a failed fix round) |
| `sim-scientist` | smoke and matched runs, benchmarks, digests | sonnet |
| `code-reviewer` | correctness, regressions, architecture | sonnet |
| `save-determinism-auditor` | saves and determinism | sonnet |
| `balance-reviewer` | second reading of results | sonnet |
| `vision-keeper` | design consistency, docs cleanup | sonnet |

Scripts do the repetitive work (`scripts/dev/README.md`): the gate in one call, log and sim digests, indexes of the docs and code, the guard's self-test.

## How the rules are enforced (not only written)

| Rule | Guard hook | Permission rules | Git hooks |
|---|---|---|---|
| No push | refused | `git push*` denied | `pre-push` refuses a sprint's processes |
| No commit, merge or ref change on develop/main | refused in a sprint; the owner is asked otherwise | | `reference-transaction` refuses while the sprint lock exists |
| No pull requests | refused | `gh pr create/merge` denied | |
| No history rewrite or discarded work | refused | rebase, `reset --hard`, `clean -f` denied | |
| Writes only in the sprint's worktrees | Edit and Write confined; git confined to sprint branches | | |
| The guard can't be switched off by the sprint | its files, settings, git hooks and the lock are refused | edits to them ask | |

The **sprint lock** (`<repo>/.git/ngg-sprint.lock`, written by `sprint.ps1 start`) turns sprint mode on for every Claude Code session in this repo, so a subagent or another window can't slip past it. Only the owner removes it (`sprint.ps1 end`). `scripts/dev/test_guard.ps1` checks all three layers in a throwaway repo.

## Owner: start, watch, stop

```powershell
# 1. Check the plan, then create the sprint (branch, worktree, lock, git hooks, board)
.\scripts\dev\sprint.ps1 start -Name 2026-11-28 -Include feature/families-lead-play -DryRun
.\scripts\dev\sprint.ps1 start -Name 2026-11-28 -Include feature/families-lead-play

# 2. Launch: a terminal session with sprint settings (or open ..\ngg-sprint in VS Code)
.\scripts\dev\sprint.ps1 launch -Name 2026-11-28
#    then paste the mission prompt, with "/sprint-loop start" at its top

# 3. Watch: docs/sprint/BOARD.md in the sprint worktree, or
.\scripts\dev\sprint.ps1 status

# 4. End (your step; agents can't): removes the lock; branch and worktree stay for review
.\scripts\dev\sprint.ps1 end
```

## Tools considered (2026-11-27)

No MCP servers are configured. Each capability below is already met more cheaply; revisit one only when a sprint shows a real need.

| Capability | Chosen | Why not an MCP server or plugin |
|---|---|---|
| Run Godot, tests, sims; read errors | `scripts/dev/godot_run.ps1`, `gate.ps1`, `log_digest.py` | Godot MCP servers stream raw output into context, need Node and an editor add-on, run third-party code with the owner's rights, and couple to the editor the owner keeps open |
| GDScript diagnostics | `check_gd.ps1` (`--check-only`, catches parse and type errors) | the editor's language server needs a running editor and a TCP bridge |
| Screenshots, visual checks | `tests/visual/*_capture.gd`, then Read the PNG | Claude reads images natively |
| UI interaction | tests that click in the engine (`town_sidebar_validation.gd`) | already deterministic |
| Godot and history docs | WebSearch / WebFetch (`historian`) | a docs server adds tool schemas to every session |
| Code search | Grep, Glob, `project_index.py` | about 100 GDScript files don't need an index |
| Git | git, with the guard | a GitHub server works against the no-push, no-PR rules |
| Tasks and knowledge | `BOARD.md`, the docs, auto memory | they survive sessions; built-in task lists don't |
| Simulation analysis, profiling | `sim_digest.py`, `summarize_play.py`, `tests/benchmarks` | standard library only, small output |
| Agent teams | not enabled | experimental, interactive only, several times the tokens, and this repo's high-risk files are shared |

**If a session is interrupted:** open the sprint worktree again (`sprint.ps1 launch`, or `claude --continue` there) and say `/sprint-loop resume`. The session-start lines and the board's "Resume here" are enough to carry on.
