# Handoff

What is true right now. Durable detail lives in the linked docs, and past milestones are in git history and each design doc's log. Update this when a milestone closes.

*Last updated: 2026-12-12.* This file describes `chore/sprint-integration`: the 2026-11-27 sprint's base (`sprint/2026-11-27/base`), plus `feature/replay-start` and the DEF-SAVE1 fix. `develop` is still at `f372a27` (2026-11-21); bringing this branch in is a fast-forward (`docs/sprint/INTEGRATION_PLAN.md`). `main` is unchanged since 2026-11-02 and waits for the owner's review.

## Current Objective

1. **Integrate the sprint, then playtest it** (`docs/sprint/INTEGRATION_PLAN.md`, `docs/PLAYTEST_PLAN.md`). The sprint lock is still on: the owner ends the sprint (`.\scripts\dev\sprint.ps1 end`), then gives the word to fast-forward `develop`. Nothing from the sprint has been played by a person yet.
2. **The family market** (owner, 2026-12-12: "follow the proposed plan"; `docs/MARKET_MODEL.md`, on `feature/family-market`). Prices come from supply and demand alone, and each family works out its demand from its own current and future needs. Milestones behind the meta `family_market`: M1, families reckon every good over their values' horizon and no price is capped; M2, supply follows price (work choice weighs what a trade's goods fetch); M3, the player reads why a good is dear or cheap. Each is measured before it is offered as the default.

**Why the sprint moved little** (owner, 2026-12-12: "it doesn't seem like it moved very far"): it measured experiments that mostly ended switched off, and nothing was integrated as it went. Its finding that matters most is LEAD1: a town left alone already plays the good answer, so leading adds little. That is a design question for the owner, not a balance problem. A sprint now gets a playable target and integrates into `develop` as it goes. The final report is BOARD → Sprint report.

## State of Play

- **Families lead by default** (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`): petitions families bring, the season's council, a pause on each new decision; the calling card shows what the town would lose; newcomers wait for the council. `-- --builder` (or Esc > Town rules) founds a town the player builds, with the home ladder (`docs/BUILDER_DIRECTION.md`).
- **From the sprint, on by default:** months about 10× faster in grown towns; map lenses (Z on the town map); the founding window says what the land means; the newcomer card says what a family brings and how its values fit; winter stores options that unlock after their problem; standing policies (a switch on the Community page); four measured fixes (`SprintDefaults`, `docs/ARCHITECTURE.md`).
- **Off, switches only:** cloth and pottery, water and wells, the tools outlook, families reckoning their own wood, cutting on shares, need-valued wood, cohesion and friction, the cost of neglecting petitions. Each result is in `docs/sprint/results/`.
- **The tools wall** is still how grown towns collapse, around year 5 to 8.
- **Occupations, land and building** are unchanged since 2026-11-21: families choose every trade with a hand-work stage by scored terms with seeded noise; the player plans and families build through one pipeline.

## Open Owner Decisions

1. **Which game the playtest opens with.** The build plays families-lead by default (owner, 2026-11-21); the builder direction (2026-11-16) made the builder the default before that. *Recommended:* playtest families-lead first, since nothing of it has been played, then the builder.
2. **`calling_tools_cost` for the playtest** (integration step 5). It changes only what the calling card says; LEAD3 found it accurate. *Recommended:* on.
3. **What leading should add** (LEAD1). Leading adds little over leaving a town alone; penalising neglect felt unfair to half-engaged players (LEAD5–6). *Recommended:* let the family market answer it first. A town whose prices tell it what is short gives the player choices with visible costs.
4. **Push `develop` to `origin`** after the integration. It exists on one disk. *Recommended:* yes (the owner pushes; `AGENTS.md`).
5. **After the playtest:** remove the rejected experiments' code (INTEGRATION_PLAN, step 10), prune about 45 worktrees, decide `develop` → `main`.

Older calls still standing, unchanged since 2026-11-21: working to need in builder towns, living well growing the town, the wisdoms as levers, tax stances, the master roadmap's owner principles, and the families-lead-only list (proficiency's cost, the tool gap, the Speaker, the reconsideration rate). They are in git history at `f372a27:docs/HANDOFF.md`; revisit them after the playtest.

## Decisions Made (don't re-litigate without the owner)

- Families lead by default; the builder is a Town rules choice (2026-11-21).
- **No price caps or floors in bartering; families plan needs 1, 3, 6 or 12 months ahead by their values and trade, sell or share what they hold beyond that** (2026-12-03). The player never sets a price or a wage; the player's levers change supply and demand (2026-12-12).
- Winter options W1, W2 and W4 are player settings, unlocked by their problem; the community's wood is the player's to sell, barter, donate or offer (2026-12-03).
- Standing policies unlock when problems arrive that they answer; higher tiers need their institution (2026-11-28).
- In experimental work the director decides mechanic and direction details; only irreversible or vision-level calls go to the owner (2026-12-05).
- Town building: the player plans and families build, through one construction pipeline.
- Map scales, generated worlds, saves (named slots, seasonal autosave), and decoration showing only what tile data holds: unchanged.

## In Flight (unmerged, as of 2026-12-12)

- `chore/sprint-integration` (`ngg-integrate`): this branch. Waits for the owner to end the sprint and give the word to fast-forward `develop`.
- `feature/family-market` (`ngg-market`, from this branch): M1 of the family market.
- `sprint/2026-11-27/*` and about 45 worktrees: the sprint's task branches; kept until after the playtest.
- `playtest/2026-11-16-builder` (the main folder): the old playtest build; the main folder moves to `develop` at integration step 9.
- `feature/leadership-responses`: stays unmerged (builder decision 5).

## Where Things Are

- **Dev tools:** `scripts/dev/README.md` (the gate, one run, digests, `fast_logs.ps1`). Comparison harnesses: `docs/TESTING.md`; matched growth runs: `tests/sim/growth_pressure_check.gd` and `tests/sim/divergence_check.gd` (`--meta=` for switches).
- **Sprint record:** `docs/sprint/BOARD.md` (Decisions, Findings, Sprint report), `docs/sprint/briefs/`, `docs/sprint/results/`.
- **Saves:** the owner's 2026-11-16 saves come from a branch the sprint never tested. Back up `saves/` and start fresh for the playtest.

## Risks And Gotchas

Code gotchas live with the code they concern, in `.claude/rules/`. Project-level risks only:

- **D: is a spinning disk.** Run `scripts/dev/fast_logs.ps1 -Worktree <path>` on every new worktree, and import it once before any sim run (`godot --headless --path . --import`).
- **Relative paths from agents land in the main folder** (PowerShell resets there). Use absolute paths.
- **Flaky test:** `tests/world_map_flow_validation.gd`, wheel-zoom drift (about 2 runs in 8 on a busy machine); the gate reruns it once.
- **Python on Windows:** write files with `newline=''`.
