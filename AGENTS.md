# Agent Working Rules

Binding rules for any agent working in this Godot 4.6 project. Current status and open decisions are in `docs/HANDOFF.md`; design authority is `docs/GAME_VISION.md`.

## Godot

- Main scene `scenes/app.tscn` (menus, saves), which runs `scenes/main.tscn`. Forward Plus, Jolt Physics.
- Never hard-code the Godot path. Scripts read `GODOT_BIN`, and locally it is in the untracked `.godot-exe`.

## Design North Star

- A household-rooted settlement game (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`). Households are the social, economic and cultural unit, not worker slots. Towns aggregate households, and regions aggregate towns.
- **Families lead their own lives; the player builds what the town holds in common and decides what families bring to it.** Families choose their work and build their own homes. They bring the player petitions, and each season's council sets the town's course. A home's needs carry it from settlers to established to prosperous (`HomeLadder`). The player building every workplace is a Town rules choice (`docs/BUILDER_DIRECTION.md`).
- **Play has a rhythm:** frequent light decisions, with spikes of management. Judge changes by how often a player decides and how much those decisions change the town, not only by how towns do unattended.
- A household is about 3–6 people with one primary responsibility. Food scales with population. Labor comes from household capability.
- Don't tune away household, population or labor tensions without an owner decision.

## High-Risk Files

`scripts/main.gd`, `scenes/main.tscn`, `scenes/app.tscn`, `scripts/persistence/`, `project.godot`, `scripts/domain/city.gd`, `scripts/domain/household.gd`, and anything touching the calendar, production formulas, trade, map generation, or save/load.

High-risk means: change it only for the assigned goal, avoid unrelated rewrites, validate afterwards, and say why it changed.

## Branches and Commits

- `main` is stable. Never work on it directly, and never merge into it without the owner's review. A merge the owner asked for says "owner approved merge" in its message.
- `develop` is the integration branch. Branch from it as `feature/`, `fix/`, `chore/` or `docs/<short-name>`.
- **Merge into `develop` only on the owner's word,** or under a standing authorization recorded in `docs/HANDOFF.md`. Passing the tests is not a merge word, and neither is the owner accepting a result.
- **Don't push unless the owner asks.** This project narrows the workspace's autonomous commit, push and merge rule (`D:\AI\.claude\rules\git-workflow.md`): only committing on a feature branch is autonomous here.
- Work in a `git worktree` beside the main folder, not in the main folder itself. The owner playtests from the main folder and may have the editor open there.
- Commit logical units with clear messages. Keep `.godot/`, `.godot-exe` and other machine state out of commits.
- No force-push, reset, rebase or history rewrites unless the owner asks. `.claude/hooks/git_guard.ps1` blocks these for Claude Code.
- Don't delete files without instruction. Retire outdated docs to `docs/archive/`.
- Don't change gameplay scripts for documentation-only tasks.

## Working With the Owner

The owner doesn't read code. They review reports and playtest. Each milestone goes:
1. **Audit and propose.** When a brief says "propose" or "audit first", write the audit and the smallest coherent proposal, with numbered decisions, in a `docs/*.md` on a new branch. Commit it, report, and stop.
2. **Build exactly the approved scope** on a named branch. Approval with adjustments means build without asking again.
3. **Validate** with the tests, plus matched simulations for behavior changes (same seeds, on against off, weights fixed first).
4. **Report honestly,** costs included, and list the decisions waiting for the owner. Close the milestone in the docs (`docs/HANDOFF.md`).

"Don't run simulations yet" means exactly that. For an investigation ("before changing anything, investigate why"), trace real decisions on reproducible seeds and change nothing.

## Validation

`scripts/validate_project.ps1` (or `.sh`) runs a headless import pass. It is the pre-commit gate: it catches load, import and parse errors, not gameplay bugs. `scripts/run_tests.ps1` runs every rules test. Tests and balance checks are listed in `docs/TESTING.md`.

- **At most four Godot processes at once** across all worktrees (the owner's limit).
- Rules for each area of the code (saves, maps and determinism, the main scene, simulation, tests) are in `.claude/rules/`. Claude Code loads them when it touches matching files; other agents should read the one for the area they're changing.
