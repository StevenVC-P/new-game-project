# Agent Working Rules

Binding rules for any agent working in this Godot 4.6 project. Current status and open decisions are in `docs/HANDOFF.md`; known faults and work to take are in `docs/BACKLOG.md`; design authority is `docs/GAME_VISION.md`.

## Godot

- Main scene `scenes/app.tscn` (menus, saves), which runs `scenes/main.tscn`. Forward Plus, Jolt Physics.
- Never hard-code the Godot path. Scripts read `GODOT_BIN`, and locally it is in the untracked `.godot-exe`.

## Design North Star

- A household-rooted settlement game (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`). Households are the social, economic and cultural unit, not worker slots. Towns aggregate households, and regions aggregate towns.
- **Families lead their own lives and build the town; the player decides on culture, markets and the military** (owner, 2026-12-12; `docs/CITIES_DIRECTION.md`). Families choose their work and build their homes, workshops and the commons the town commissions; the player decides what is commissioned and which land opens, and never places a building, except where the player chose at the founding to plan the town: then the player stakes the ground, and families still choose their work, build and own (owner, 2026-12-30; `docs/BUILD_THE_TOWN.md`). Families bring the player petitions, and each season's council sets the town's course. A home's needs carry it from settlers to established to prosperous (`HomeLadder`). The builder mode is retired (`docs/archive/BUILDER_DIRECTION.md`).
- **A family's doings reach the world and come back** (owner, 2026-12-29; `docs/FAMILY_TO_WORLD.md`). Goods, people and beliefs travel the same roads, places keep what was done to them, and ways of life lead to unequal lives that the game shows and never scores.
- **Play has a rhythm:** frequent light decisions, with spikes of management. Judge changes by how often a player decides and how much those decisions change the town, not only by how towns do unattended.
- A household is about 3–6 people with one primary responsibility. Food scales with population. Labor comes from household capability.
- Don't tune away household, population or labor tensions without an owner decision.

## Game Identity (owner, 2026-11-27)

Every change keeps these true. `docs/GAME_VISION.md` holds the detail and wins on conflict.
- Households are the foundational social and economic unit. Settlements grow organically from the founding families into larger civilizations.
- The player meaningfully directs the civilization through active decisions and long-term policies.
- Industries sit inside interconnected economic systems, and geography matters.
- Population growth brings qualitatively new problems, not only bigger numbers.
- Hardship and scarcity stay meaningful. Progression is gradual and historically plausible.
- Large-scale civilization uses simulation abstractions that keep all of this true (GAME_VISION, Families At Scale).
- Established design constraints hold unless the owner designates them open to experimentation; a sprint's mission can.

## High-Risk Files

`scripts/main.gd`, `scenes/main.tscn`, `scenes/app.tscn`, `scripts/persistence/`, `project.godot`, `scripts/domain/city.gd`, `scripts/domain/household.gd`, and anything touching the calendar, production formulas, trade, map generation, or save/load.

High-risk means: change it only for the assigned goal, avoid unrelated rewrites, validate afterwards, and say why it changed.

## Branches and Commits

- `main` is stable. Never work on it directly, and never merge into it without the owner's review. A merge the owner asked for says "owner approved merge" in its message.
- `develop` is the integration branch. Branch from it as `feature/`, `fix/`, `chore/` or `docs/<short-name>`.
- **Merging into `develop` needs a full green gate** and no further word (owner, 2026-12-26). Claude Code sessions do it themselves. `main` waits for the owner: the guard asks them to confirm any commit, merge or push there.
- **Claude Code sessions may push `develop` and task branches** (owner, 2026-12-26: "you can confirm merges and pushes without me"). Not `main`, never forced, never a deletion: the guard and the repo's pre-push hook refuse those.
- **Autonomous sprints** (`docs/sprint/README.md`) run in their own worktree on `sprint/<name>/…` branches. They never commit to, merge into or change `develop` or `main`, never push, and never open or merge pull requests. The guard, the permission rules in `.claude/settings.json` and the repo's git hooks (`scripts/dev/install_git_hooks.ps1`) enforce this; `scripts/dev/test_guard.ps1` tests them.
- Work in a `git worktree` beside the main folder, not in the main folder itself. The owner playtests from the main folder and may have the editor open there.
- Commit logical units with clear messages. Keep `.godot/`, `.godot-exe` and other machine state out of commits.
- No force-push, reset, rebase or history rewrites unless the owner asks. `.claude/hooks/git_guard.ps1` blocks these for Claude Code.
- Don't delete files without instruction. Retire outdated docs to `docs/archive/`.
- Don't change gameplay scripts for documentation-only tasks.

## Working With the Owner

The owner doesn't read code. They review reports and playtest. Each milestone goes:
1. **Audit and propose.** When a brief says "propose" or "audit first", write the audit and the smallest coherent proposal, with numbered decisions, in a `docs/*.md` on a new branch. Commit it, report, and stop.
2. **Build exactly the approved scope** on a named branch. Approval with adjustments means build without asking again.
3. **Validate** with the tests and one smoke run while a behavior change is off by default. Matched simulations (same seeds, on against off, weights fixed first) run before it is proposed as the default, several milestones batched together (owner, 2026-12-13; `.claude/rules/tokens.md`).
4. **Report honestly,** costs included, and list the decisions waiting for the owner. Close the milestone in the docs (`docs/HANDOFF.md`).

**The backlog** (owner, 2027-01-01) is `docs/BACKLOG.md`, and there is no other. In a long session, or when told to carry on without a named task, take the top open row. A fault you find and don't fix gets a row there in the same commit, and a finished row is deleted.

"Don't run simulations yet" means exactly that. For an investigation ("before changing anything, investigate why"), trace real decisions on reproducible seeds and change nothing.

## Validation

`scripts/validate_project.ps1` (or `.sh`) runs a headless import pass. It is the pre-commit gate: it catches load, import and parse errors, not gameplay bugs. `scripts/run_tests.ps1` runs every rules test. `scripts/dev/gate.ps1` runs both and prints a short result. Tests and balance checks are listed in `docs/TESTING.md`; the dev tools in `scripts/dev/README.md`.

- **At most four Godot processes at once** across all worktrees (the owner's limit). The runners in `scripts/` and `scripts/dev/` count every Godot process on the machine and wait for a slot.
- Rules for each area of the code (saves, maps and determinism, the main scene, simulation, tests) are in `.claude/rules/`. Claude Code loads them when it touches matching files; other agents should read the one for the area they're changing.
