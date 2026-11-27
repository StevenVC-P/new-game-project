---
name: close-milestone
description: Close a milestone or end a working session in this project by bringing docs/HANDOFF.md, the system's design doc and the archive up to date, keeping always-read context lean. Use when a milestone's work is built and reported, when a branch is left unmerged for the owner, or before ending a session on unfinished work.
---

# Close a milestone

The next session starts with no memory of this one, and it reads `CLAUDE.md`, `AGENTS.md` and `docs/HANDOFF.md` first. Keep them true and short. The owner's standing instruction is to reduce token use, which means no history, no repetition, and outdated docs retired.

1. **Design doc first.** Record the results, decisions and open owner calls in the system's own doc (`docs/<SYSTEM>.md`), along with the matched-run tables. That doc holds the detail; HANDOFF only links to it.

2. **`docs/HANDOFF.md`:**
   - Update the *Last updated* date and the first paragraph (what `develop` holds, the test count).
   - **Current Objective:** replace finished work with what is next. Don't append history.
   - **In Flight:** one line per unmerged branch giving its base, worktree, doc, and what it waits for (an owner decision, a merge word, a playtest). Remove lines for merged or abandoned branches.
   - **Open Owner Decisions:** add new calls as numbered items with options, and remove the ones the owner has answered.
   - **Decisions Made:** add the owner's answers that would otherwise be re-litigated.
   - **Risks:** only project-level risks. Code gotchas belong in `.claude/rules/` for their area.

3. **Retire** superseded or finished docs to `docs/archive/` and list them in `docs/archive/README.md`. Fix links that pointed at them.

4. **`CLAUDE.md` / `AGENTS.md`:** change them only if how to work in the project changed (a new command, a new high-risk file, a new rule). Never put status in them.

5. **Commit** the doc changes on the same branch as the work they describe, so a merge carries both.

6. **Report to the owner:** what was built, the evidence, the costs, the decisions waiting for them, and the branch to merge or playtest. Don't merge without their word (`AGENTS.md`).

**In a sprint** (`docs/sprint/BOARD.md` exists and the branch is `sprint/*`): for each milestone, do steps 1, 3 and 5, and update BOARD (Done, Findings, Decisions, Resume here). HANDOFF changes once, at the sprint's close. Its In Flight line names the sprint branch, its worktree and BOARD's Sprint report; the owner decisions the sprint raised go under Open Owner Decisions. BOARD's Sprint report is step 6.
