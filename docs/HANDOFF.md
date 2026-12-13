# Handoff

What is true right now. Durable detail lives in the linked docs, and past milestones are in git history and each design doc's log. Update this when a milestone closes.

*Last updated: 2026-12-12.* `develop` holds the 2026-11-27 sprint (fast-forwarded on the owner's word, 2026-12-12), plus `feature/replay-start` and the DEF-SAVE1 fix; gate 97 of 97. Not pushed: it is 336 commits ahead of `origin/develop`. The main folder checks out `develop` for the playtest. `main` is unchanged since 2026-11-02 and waits for the owner's review.

## Current Objective

0. **The cities direction** (owner, 2026-12-12; `docs/CITIES_DIRECTION.md`): families build everything; the player decides on culture, markets and the military; production lines and towns growing into cities. Its milestone roadmap C0–C7 is approved and authorized (owner, 2026-12-12: "love it, go for all of it"). C0, retiring the builder mode, is built. C1, fixing the family market, is next; the C5 brief is written alongside. Each milestone is measured before it becomes the default, and merges into `develop` still take the owner's confirmation.
1. **Playtest the integrated build** (`docs/PLAYTEST_PLAN.md`). The sprint is ended (lock removed) and integrated (`docs/sprint/INTEGRATION_PLAN.md`, steps 0–9 done; step 5, the calling card's tools line, is the owner's call). Nothing from the sprint has been played by a person yet. The 2026-11-19 autosave is in `saves_backup_2026-12-12/` beside `saves/` (Godot's user folder), so the playtest starts fresh.
2. **The family market** (owner, 2026-12-12: "follow the proposed plan"; `docs/MARKET_MODEL.md`, on `feature/family-market`). Prices come from supply and demand alone, and each family works out its demand from its own current and future needs. Milestones behind the meta `family_market`: M1, families reckon every good over their values' horizon and no price is capped; M2, supply follows price (work choice weighs what a trade's goods fetch); M3, the player reads why a good is dear or cheap. Each is measured before it is offered as the default.

**Why the sprint moved little** (owner, 2026-12-12: "it doesn't seem like it moved very far"): it measured experiments that mostly ended switched off, and nothing was integrated as it went. Its finding that matters most is LEAD1: a town left alone already plays the good answer, so leading adds little. That is a design question for the owner, not a balance problem. A sprint now gets a playable target and integrates into `develop` as it goes. The final report is BOARD → Sprint report.

## State of Play

- **Families lead** (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`): petitions families bring, the season's council, a pause on each new decision; the calling card shows what the town would lose; newcomers wait for the council. The builder mode is retired (on `feature/cities-direction`): Town rules no longer offers it, and `-- --builder` keeps it for development and tests (`docs/archive/BUILDER_DIRECTION.md`).
- **From the sprint, on by default:** months about 10× faster in grown towns; map lenses (Z on the town map); the founding window says what the land means; the newcomer card says what a family brings and how its values fit; winter stores options that unlock after their problem; standing policies (a switch on the Community page); four measured fixes (`SprintDefaults`, `docs/ARCHITECTURE.md`).
- **Off, switches only:** cloth and pottery, water and wells, the tools outlook, families reckoning their own wood, cutting on shares, need-valued wood, cohesion and friction, the cost of neglecting petitions. Each result is in `docs/sprint/results/`.
- **The tools wall** is still how grown towns collapse, around year 5 to 8.
- **Occupations, land and building** are unchanged since 2026-11-21: families choose every trade with a hand-work stage by scored terms with seeded noise; families build through one pipeline, and the player plans the commons (commissioning by area is milestone C2).

## Open Owner Decisions

2. **`calling_tools_cost` for the playtest** (integration step 5). It changes only what the calling card says; LEAD3 found it accurate. *Recommended:* on.
3. **What leading should add** (LEAD1). Leading adds little over leaving a town alone; penalising neglect felt unfair to half-engaged players (LEAD5–6). *Recommended:* let the family market answer it first. A town whose prices tell it what is short gives the player choices with visible costs.
4. **Push `develop` to `origin`** after the integration. It exists on one disk. *Recommended:* yes (the owner pushes; `AGENTS.md`).
5. **After the playtest:** remove the rejected experiments' code (INTEGRATION_PLAN, step 10), prune about 45 worktrees, decide `develop` → `main`.

Older calls still standing, unchanged since 2026-11-21: working to need in builder towns (retired), living well growing the town, the wisdoms as levers, tax stances, the master roadmap's owner principles, and the families-lead-only list (proficiency's cost, the tool gap, the Speaker, the reconsideration rate). They are in git history at `f372a27:docs/HANDOFF.md`; revisit them after the playtest.

## Decisions Made (don't re-litigate without the owner)

- **Families build everything; the player decides on culture, markets and the military** (2026-12-12, `docs/CITIES_DIRECTION.md`). The builder mode is retired and archived, not deleted. The player commissions commons and opens land, and families pick the site and build. Grouped families: brief now, build once towns pass about 300 people. The map grows by districts beside the core map.
- The cities roadmap C0–C7 is approved, all of it (2026-12-12).
- Families lead by default (2026-11-21).
- **No price caps or floors in bartering; families plan needs 1, 3, 6 or 12 months ahead by their values and trade, sell or share what they hold beyond that** (2026-12-03). The player never sets a price or a wage; the player's levers change supply and demand (2026-12-12).
- Winter options W1, W2 and W4 are player settings, unlocked by their problem; the community's wood is the player's to sell, barter, donate or offer (2026-12-03).
- Standing policies unlock when problems arrive that they answer; higher tiers need their institution (2026-11-28).
- In experimental work the director decides mechanic and direction details; only irreversible or vision-level calls go to the owner (2026-12-05).
- Town building: families build, through one construction pipeline; the player commissions what the town holds in common.
- Map scales, generated worlds, saves (named slots, seasonal autosave), and decoration showing only what tile data holds: unchanged.

## In Flight (unmerged, as of 2026-12-12)

- `feature/cities-direction` (`ngg-cities`, from `develop`): the direction doc and roadmap, and C0 (the builder mode retired from the menu).
- `chore/sprint-integration` (`ngg-integrate`): merged into `develop` (fast-forward); can be removed.
- `feature/family-market` (`ngg-market`, from `develop`): M1 and M2 of the family market, behind switches; the matched measure is running. `feature/family-market-m3` (`ngg-market-ui`): M3, the Overview's market card, untested.
- `sprint/2026-11-27/*` and about 45 worktrees: the sprint's task branches; kept until after the playtest.
- `playtest/2026-11-16-builder`: the old playtest build; can be dropped.
- `feature/leadership-responses`: stays unmerged (builder decision 5; the builder is retired).

## Where Things Are

- **Dev tools:** `scripts/dev/README.md` (the gate, one run, digests, `fast_logs.ps1`). Comparison harnesses: `docs/TESTING.md`; matched growth runs: `tests/sim/growth_pressure_check.gd` and `tests/sim/divergence_check.gd` (`--meta=` for switches).
- **Sprint record:** `docs/sprint/BOARD.md` (Decisions, Findings, Sprint report), `docs/sprint/briefs/`, `docs/sprint/results/`.
- **Saves:** older saves come from a branch the sprint never tested; the last one is in `saves_backup_2026-12-12/`.

## Risks And Gotchas

Code gotchas live with the code they concern, in `.claude/rules/`. Project-level risks only:

- **D: is a spinning disk.** Run `scripts/dev/fast_logs.ps1 -Worktree <path>` on every new worktree, and import it once before any sim run (`godot --headless --path . --import`).
- **Relative paths from agents land in the main folder** (PowerShell resets there). Use absolute paths.
- **Flaky test:** `tests/world_map_flow_validation.gd`, wheel-zoom drift (about 2 runs in 8 on a busy machine); the gate reruns it once.
- **Python on Windows:** write files with `newline=''`.
