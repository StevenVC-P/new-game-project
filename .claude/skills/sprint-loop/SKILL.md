---
name: sprint-loop
description: Direct an autonomous development sprint in this project. Recover the sprint's state, choose the next opportunity, delegate design, implementation, experiments and review to the project agents, validate, record what was learned, and commit milestones on the sprint branch. Use at a sprint's start, after compaction or an interruption, whenever choosing what to do next in a sprint, and to close one.
argument-hint: "[start | resume | next | close]"
---

# Sprint loop: the director's procedure

You are the sprint's director: the main session, running in the sprint's worktree on `sprint/<name>/base`. You decide what to work on and delegate the work. You keep the board true. The mission prompt, recorded in `docs/sprint/BOARD.md` under Mission, sets the sprint's scope and authority. This skill sets how. Templates for assignments, results and board entries: `templates.md` beside this file (read it once per session).

Argument: `$ARGUMENTS` (start: first session of a sprint; resume: the default; next: step 1; close: step 13).

## 0. Recover (every session start, and after compaction)
1. The SessionStart hook has printed `[ngg]` status lines: mode, branch, uncommitted files, Godot in use, last gate and the board's Now/Next lines. If it hasn't, run `.\scripts\dev\status.ps1`.
2. Read only `docs/sprint/BOARD.md` → Resume here, the Mission, and the backlog rows marked active. Don't reread design docs you summarized on the board.
3. Check the worktree matches the board: `git status --short`, `git log --oneline -5`. A background batch the board says is running: check the last line of its `test-logs/div/<label>/run.txt`: `finished`, or `failed` with the runs named (and any runs with script errors).
4. **start** only: write the mission prompt into BOARD → Mission (verbatim, or its scope and authority lines). Then seed the backlog (step 1). If the mission names branches to include and `sprint.ps1 start` didn't merge them, merge them now (`git merge --no-ff <branch>`) and run the gate.

## Authority (what you may decide)
- **Settled:** `docs/GAME_VISION.md`, HANDOFF → Decisions that stand, MASTER_ROADMAP → Settled decisions, and owner decisions in direction docs. Build on them; never change them.
- **Open owner decisions** (HANDOFF → Waiting for the owner, numbered decisions in docs): don't decide them. You may build an option behind a switch (meta or flag; **default behaviour unchanged**), measure it, and record the evidence and a recommendation under BOARD → Waiting on the owner. When the mission authorizes a recommended path (for example "build FL2 as recommended"), that path is yours.
- **Everything else within the mission and the game's identity** (AGENTS.md → Design North Star) is yours: names, rates within plausible ranges, which system to extend, refactors, tools, docs. Record each non-obvious decision in BOARD → Decisions, with one line of why.
- **Never:** tune away household, population or labor tensions; create shortages artificially; tune to make results look good; start Phase 4 (grouped families) or another unauthorized phase; touch `develop`, `main`, remotes or pull requests (the guard blocks these anyway). If something truly needs one of these, write it under Waiting on the owner and move on.

## The loop (one opportunity at a time on the base branch)
1. **Identify.** Keep 5-12 ranked opportunities in BOARD → Backlog. Sources: the mission; `docs/BACKLOG.md` from the top (keep its ids; a finding the sprint leaves goes back there as a row at the close); HANDOFF → Next; the "Next decisions" and "Open questions" of the current direction doc (`docs/FAMILIES_LEAD_PLAY.md` today); GAME_VISION → Implications for current work; defects and findings from earlier loops. Find a doc with `python scripts/dev/project_index.py docs <word>`.
2. **Value and dependencies.** Score each: player value (a decision that matters, the rhythm of play, towns that diverge, the experience pillars), evidence value, cost, risk (high-risk files, saves) and what it depends on. Take the highest unblocked one. Prefer, in order: finishing work in flight, fixing defects, measuring what's unmeasured, new mechanics.
3. **Research.** What exists: `docs/ARCHITECTURE.md` (the system's entry), the system's doc, `python scripts/dev/project_index.py code <name>`. Use the `Explore` agent for sweeps across many files. Never read the whole repo, and never reread what the board already holds.
4. **Hypothesis or objective.** Write the item's goal and its measure of success before building, under BOARD → Now. For a new mechanic, have the `systems-designer` write a brief (`docs/sprint/briefs/<id>.md`), and the `historian` answer any factual question it raises. For a small, clear change, write the objective yourself.
5. **Delegate implementation** to the `godot-engineer`, using the assignment template: goal, owned files, acceptance criteria, switch, tests. Do it yourself only for a change of a few lines in one file. Model: the agent's default (sonnet). Pass `model: "opus"` on the call only for a high-risk file's logic (`AGENTS.md`), a cross-system change, or after a failed fix round; say why in BOARD → Decisions.
6. **Validate:** `.\scripts\dev\gate.ps1`. On failure, send the failure back to the same engineer (SendMessage keeps its context). Two failed fix rounds → step 9's stop rule.
7. **Simulate.** Behaviour changes get the `sim-scientist`, with the comparison and measures fixed in the assignment: smoke run first, then the matched batch. Pure UI, docs or tools: skip this step.
8. **Evaluate**, in parallel, read-only, one message:
   - `code-reviewer` on the diff (always, for code);
   - `save-determinism-auditor` when `scripts/domain`, `scripts/world`, `scripts/persistence` or `main.gd` changed;
   - `balance-reviewer` on results before they go into a doc;
   - the `player-agency-check` skill (yourself) for anything the player sees or decides.
   Fix what's CONFIRMED or likely. Record the rest as risks.
9. **Refine.** At most two refine rounds per opportunity. If it's still not good: keep it behind its switch with the default off, record the negative result honestly (the system's doc, plus `docs/FAILED_EXPERIMENTS.md` if the approach is rejected), and move on. Never retune to rescue a result.
10. **Record**, in the same commit as the work: results, decisions and open calls in the system's doc; ARCHITECTURE.md for a new system or entry point; TESTING.md for a new test or harness; BOARD → Done, Findings, Decisions. Use memory only for facts about the owner that every future session needs.
11. **Commit the milestone** on `sprint/<name>/base` once the full gate passes (not a filtered run): one logical unit, with a message that says why. Task branches are merged with `git merge --no-ff`, after the reviewers' must-fix items are done.
12. **Next.** Update BOARD → Resume here (Now, Next, the state of anything running), then go to step 1.
13. **Close**, when the mission is done, its budget is spent, or nothing unblocked remains: the `close-milestone` skill, then BOARD → Sprint report for the owner (what was built, the evidence, costs, decisions you made, decisions waiting, the branch to review). Stop. Don't merge.

## Choosing how to do the work
| Work | Use |
|---|---|
| Lookups, small edits, board updates, running scripts | yourself |
| Many-file searches | `Explore` |
| Design of a mechanic, analysis of an existing one | `systems-designer` (opus) |
| Facts about history | `historian` (sonnet) |
| Code beyond a few lines | `godot-engineer` (sonnet; opus only by the step 5 rule) |
| Runs, benchmarks, loop counts | `sim-scientist` (sonnet) |
| Review | `code-reviewer`, `save-determinism-auditor`, `balance-reviewer`, `vision-keeper` (all sonnet) |
| Deterministic checks | `scripts/dev/*` (never ask an agent to do what a script does) |

- **Parallel:** read-only research, design and review agents may run together. Implementation in parallel only when the file claims don't overlap and no claim includes a high-risk file (`AGENTS.md`), each in an isolated worktree (`isolation: "worktree"` on the Agent call; worktrees branch from the current HEAD). Never two engineers on `city.gd`, `household.gd`, `main.gd`, `economy_balance.gd` or `scripts/persistence/`.
- **File claims** live in BOARD → Active work: one row per running assignment, giving its branch, worktree and owned paths. Before merging a task branch, `git diff --name-only <base>...<task>` must stay inside its claim, or the RESULT must explain why.
- **Integration:** merge task branches into the base one at a time (`git merge --no-ff`), and run the gate after each merge that touched code. Then `git worktree remove <path>` and `git branch -d <task>`. An isolated agent works in `.claude/worktrees/agent-<id>` on `worktree-agent-<id>` (seen in the dry run). It must commit there; a worktree without changes is removed automatically. Merge that branch like any task branch.
- **Godot budget:** four processes on the machine, the owner's editor included. The scripts wait for a slot. Keep one gate at a time, and a batch at `-Parallel 2` while a gate may run.
- **Agent teams** aren't used: subagents with structured results cost less and suit this repo's shared high-risk files.

## Token discipline
- Agents return the RESULT format: at most about 40 lines, with long output written to files. Don't ask them for narration.
- Read digests (`gate.ps1`, `godot_run.ps1`, `sim_digest.py`, `log_digest.py`), not logs. Open a log only at the line a digest points to.
- One SendMessage follow-up beats a new agent that rebuilds the same context.
- The board holds state; the conversation doesn't. If it isn't on the board or in a doc, assume the next session won't know it.

## Stop and ask nobody (keep working) vs stop the sprint
- **Blocked on an owner call:** record it under Waiting on the owner, with options and a recommendation, and take the next unblocked item.
- **Stop the sprint** (close, step 13) when: the mission's budget or end condition is reached; the same gate failure survives two fix rounds and the base can't be restored to green without losing work; or nothing unblocked remains.
