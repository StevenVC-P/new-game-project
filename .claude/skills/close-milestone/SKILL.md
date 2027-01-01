---
name: close-milestone
description: Close a milestone or end a working session in this project by bringing docs/HANDOFF.md, the system's design doc and the archive up to date, keeping always-read context lean. Use when a milestone's work is built and reported, when a branch is left unmerged for the owner, or before ending a session on unfinished work.
---

# Close a milestone

The next session starts with no memory of this one, and it reads `CLAUDE.md`, `AGENTS.md` and `docs/HANDOFF.md` first. Keep them true and short. The owner's standing instruction is to reduce token use, which means no history, no repetition, and outdated docs retired.

1. **Design doc first.** Record the results, decisions and open owner calls in the system's own doc (`docs/<SYSTEM>.md`), along with the matched-run tables. That doc holds the detail; HANDOFF only links to it.

2. **`docs/HANDOFF.md`:**
   - Update the *Updated* date.
   - **Waiting for the owner:** one table row for each thing built and not yet played: what it is, the question to answer by playing, the doc. Remove the row once they answer. A story of what was built belongs in the design doc, not here.
   - **How far each milestone is:** change the line, don't add one.
   - **Next:** the order of work only; single faults and gaps live in `docs/BACKLOG.md`. Replace finished work with what is next. An unmerged branch gets one line with its worktree and what it waits for.
   - **Decisions that stand:** add the owner's answers that would otherwise be argued again.
   - **Risks and gotchas:** only project-level risks. Code gotchas belong in `.claude/rules/` for their area.

   **`docs/BACKLOG.md`:** delete the rows this work finished, and add a row for every fault, gap, missing measure or idea it turned up and left. Anything the report calls "not fixed", "not built" or "not measured" needs a row.

3. **Retire** superseded or finished docs to `docs/archive/` and list them in `docs/archive/README.md`. Fix links that pointed at them. A new doc gets its line in `docs/README.md`; `python scripts/dev/check_docs.py` must say `docs ok`.

4. **`CLAUDE.md` / `AGENTS.md`:** change them only if how to work in the project changed (a new command, a new high-risk file, a new rule). Never put status in them.

5. **Commit** the doc changes on the same branch as the work they describe, so a merge carries both.

6. **Report to the owner:** what was built, the evidence, the costs, the decisions waiting for them, and what to look for when they play. A full green gate is what a merge into `develop` needs; `main` needs their word (`AGENTS.md`).

**In a sprint** (`docs/sprint/BOARD.md` exists and the branch is `sprint/*`): for each milestone, do steps 1, 3 and 5, and update BOARD (Done, Findings, Decisions, Resume here). HANDOFF changes once, at the sprint's close. Its In Flight line names the sprint branch, its worktree and BOARD's Sprint report; the owner decisions the sprint raised go under Waiting for the owner. BOARD's Sprint report is step 6.
