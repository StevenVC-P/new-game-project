# Handoff

What is true right now. Durable detail lives in the linked docs, and past milestones are in git history and each design doc's log. Update this when a milestone closes.

*Last updated: 2026-12-13.* `develop` holds the 2026-11-27 sprint and, since 2026-12-12, the cities milestones below (each merge confirmed by the owner); gate 101 of 101 at 37bd321 (C1b). Not pushed: it is 364 commits ahead of `origin/develop`. The main folder checks out `develop` for the playtest. `main` is unchanged since 2026-11-02 and waits for the owner's review.

## Current Objective

0. **The cities direction** (owner, 2026-12-12; `docs/CITIES_DIRECTION.md`): families build everything; the player decides on culture, markets and the military; production lines and towns growing into cities. Its roadmap C0–C7 is approved and authorized (owner, 2026-12-12: "love it, go for all of it"), built in order, each milestone measured before it becomes the default. Merges into `develop` still take the owner's confirmation. Where each stands:
   - **C0, the builder mode retired:** merged. Town rules offers only "Families lead".
   - **C1, the family market** (`docs/MARKET_MODEL.md`): M1–M3 and work's worth merged, all behind metas, off. The 30-town measure found no significant gain; the crash towns traced to one cause, the market sees only families' goods while the community holds most of them (`docs/market/MARKET_MEASURE.md`).
   - **C1b, the community's store at market:** merged, off (metas `community_market`, and `community_inputs_paid` for workshops paying, off in every arm: it stopped all tool-making in the smoke run). The community keeps a month of its hearths' and toolmakers' wood. In the four-town smoke run it is still below BASE.
   - **C1c–C1d, the price from paying demand:** on `feature/c1b-community-market`, after the merged C1b. C1c fixed a 6× tool price but trapped prices at 0.01 where nobody could pay; C1d lets the price move only on paying demand: no town empties now, but M2C is at or above BASE in only 2 of 4 smoke towns, and a price no one pays can stand for years (tools at 26 in marginal_s0, never traded). The 60-town measure waits (`docs/CITIES_DIRECTION.md`, Next).
   - **C2a, commissioning a storehouse; a family sites it** (`docs/COMMISSIONING_BRIEF.md`): merged, off (`commissions_enabled`, founding flag `--commissions`). Measured over 60 towns: commons built with no placement, the same build time, positive regard, town outcomes unchanged. The results and harness are on `chore/c2a-measure`, unmerged. Next: C2b (every commons kind, the petition, builder priority for commissions), then C2c (opening land).
   - **C3a, iron comes to town** (`docs/TOOLS_LINE_BRIEF.md`): merged, off (meta `c3_iron`, a Town rules trial). The smoke run: both viable ore towns took up smelting, but iron strands in the smelter's share. C3 is measured on C1's market once it works, with harness ore towns (only 1 of 222 harness sites has ore by woods). The order of work: `docs/CITIES_DIRECTION.md`, Next.
   - **In every matched harness, ten years is mostly collapse** (C2a's measure: 11 of 30 wise towns alive at year 10, the median town empty, the same with every switch off). This is the tools wall the C3 line is for.
   - **C5, grouped families:** the brief is merged (`docs/GROUPED_FAMILIES_BRIEF.md`); its nine owner calls wait (below). Built once towns pass about 300 people.
1. **Playtest the integrated build** (`docs/PLAYTEST_PLAN.md`). The sprint is ended (lock removed) and integrated (`docs/sprint/INTEGRATION_PLAN.md`, steps 0–9 done; step 5, the calling card's tools line, is the owner's call). Nothing from the sprint has been played by a person yet. The 2026-11-19 autosave is in `saves_backup_2026-12-12/` beside `saves/` (Godot's user folder), so the playtest starts fresh.

**Why the sprint moved little** (owner, 2026-12-12: "it doesn't seem like it moved very far"): it measured experiments that mostly ended switched off, and nothing was integrated as it went. Its finding that matters most is LEAD1: a town left alone already plays the good answer, so leading adds little. That is a design question for the owner, not a balance problem. A sprint now gets a playable target and integrates into `develop` as it goes. The final report is BOARD → Sprint report.

## State of Play

- **Families lead** (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`): petitions families bring, the season's council, a pause on each new decision; the calling card shows what the town would lose; newcomers wait for the council. The builder mode is retired: Town rules no longer offers it, and `-- --builder` keeps it for development and tests (`docs/archive/BUILDER_DIRECTION.md`).
- **The cities milestones are all off by default.** The market's metas are harness-only and not saved; before one becomes the default it needs a saved field (save audit, 2026-12-13). C2a and C3a already latch theirs (`commissions_enabled`, `iron_line_stage`).
- **From the sprint, on by default:** months about 10× faster in grown towns; map lenses (Z on the town map); the founding window says what the land means; the newcomer card says what a family brings and how its values fit; winter stores options that unlock after their problem; standing policies (a switch on the Community page); four measured fixes (`SprintDefaults`, `docs/ARCHITECTURE.md`).
- **Off, switches only:** cloth and pottery, water and wells, the tools outlook, families reckoning their own wood, cutting on shares, need-valued wood, cohesion and friction, the cost of neglecting petitions. Each result is in `docs/sprint/results/`.
- **The tools wall** is still how grown towns collapse, around year 5 to 8.
- **Occupations, land and building** are unchanged since 2026-11-21: families choose every trade with a hand-work stage by scored terms with seeded noise; families build through one pipeline, and the player plans the commons (commissioning by area is milestone C2).

## Open Owner Decisions

2. **`calling_tools_cost` for the playtest** (integration step 5). It changes only what the calling card says; LEAD3 found it accurate. *Recommended:* on.
3. **What leading should add** (LEAD1). Leading adds little over leaving a town alone; penalising neglect felt unfair to half-engaged players (LEAD5–6). *Recommended:* let the family market answer it first. A town whose prices tell it what is short gives the player choices with visible costs.
4. **Push `develop` to `origin`.** It exists on one disk, 364 commits ahead. *Recommended:* yes (the owner pushes; `AGENTS.md`).
5. **After the playtest:** remove the rejected experiments' code (INTEGRATION_PLAN, step 10), prune about 50 worktrees (including the scratch `ngg-c3a-base`), decide `develop` → `main`.
6. **C5's nine calls** (`docs/GROUPED_FAMILIES_BRIEF.md`, Owner calls), each with a recommendation. None blocks C1–C4.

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

## In Flight (unmerged, as of 2026-12-13)

- `feature/c1b-community-market` (`ngg-c1b`): C1c–C1d on top of the merged C1b (above).
- `chore/c2a-measure` (`ngg-c2a-measure`): C2a's measure, results in its brief, and harness-only changes to `divergence_check.gd` (the `c2_player_places` baseline); unmerged.
- Merged and removable once the owner prunes: `ngg-cities`, `ngg-market`, `ngg-market-ui`, `ngg-c1`, `ngg-c2`, `ngg-c2a`, `ngg-c3`, `ngg-c3a`, `ngg-c5`, `ngg-integrate`, `ngg-merge`. `ngg-c3a-base` and `ngg-c1b-pre` are detached scratch copies (the guard blocks a forced worktree remove).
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
