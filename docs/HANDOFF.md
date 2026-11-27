# Handoff

What is true right now. Durable detail lives in the linked docs, and past milestones are in git history and each design doc's log. Update this when a milestone closes.

*Last updated: 2026-11-21.* This file describes `feature/families-lead-play`: `develop` (the builder, tax and working-to-need branches merged in `e93bd2c`, the docs cleanup in `f372a27`) plus FL1; 71 of 71 tests pass on this branch (2026-11-21). On `develop`: Phase 0 (Economic Foundations S1a–S9), master roadmap Phase 1 with S13, Phase 2 (S10, S11 off, S12, S14), Player Agency A and B, the player authority work, and founding preparation with keeping a family at its work. 67 of 67 tests pass, along with saves and determinism. `main` is unchanged since 2026-11-02 and awaits the owner's review.

## Current Objective

**Families lead, you play** (owner, 2026-11-21; `docs/FAMILIES_LEAD_PLAY.md`). The owner liked families leading but play became watching, and wants frequent decisions with spikes of management. FL1 (on `feature/families-lead-play`, unmerged) makes families lead by default again, with petitions families bring, season councils, auto-pause, and the home ladder where families lead. Its stand-in playtest: decisions now come in more than half of all minutes but without spikes; the calling petition is a trap (a "yes" takes a food producer off the land too early), so answering did worse than ignoring; without it, good answers pay (11 of 15 towns ok against 7). The owner's test (play matters more than the site) is not passed. Decisions 9–12 in that doc wait on the owner; the recommendation is FL2 (the calling's cost on its card, non-urgent petitions brought to the council) and a second measure before merging.

**The builder direction** (owner, 2026-11-16; `docs/BUILDER_DIRECTION.md`; a Town rules choice once FL1 merges). After playtest run 1 left the owner feeling unneeded, the game became a settlement builder whose citizens are families. B1 is on `feature/builder-direction` (from `develop`, unmerged):
- the player builds by default, and families leading is a Town rules choice;
- `HomeLadder` ranks homes as settlers, established or prosperous from the needs they had;
- town pages: Overview, Families and Planning, plus Community (tax and giving back only) while the town has a compact;
- the vision and philosophy docs were rewritten (decision 6).

Results and two open owner calls (does living well grow the town; a tool reserve for workshops) are in that doc. The playtest build is `playtest/2026-11-16-builder` (B1 plus replay start; throwaway). `feature/leadership-responses` stays unmerged (decision 5). Everything after the next bullet predates the change.

**Tax, giving back and working to need** (owner, 2026-11-19 and 11-20; on `feature/tax-and-release`, stacked on the builder branch):
- the compact is off the founding window, and towns start at Shared 60%; one release percentage of the community's holdings is open to families; families draw by culture (hoarders first, the proud last) (`docs/TAX_AND_RELEASE.md`);
- families work only as hard as they need, in four stages, and every guiding wisdom pushes production where it bears on the family (`HouseholdEffort`, `docs/WORK_TO_NEED.md`);
- open: builder towns have no cultural lever, because wisdom needs the social system, which is off there. Each doc's *Second reading* section holds the balance review's caveats.

**Master roadmap Phases 1–3 (authorized 2026-11-07; Phase 4 is not).** The order of all work is `docs/MASTER_ROADMAP.md`. Each sprint merges into `develop` at its gate.
- **On `develop`:** Phase 1 (`docs/phase1/`: land from position without floors, the land-use record, Stage C foundations, E13 V0, scale check and benchmark, X1 and X4), and S13 fish and game stocks.
- **Merged for the owner's playtest** (owner, 2026-11-08: "complete the game with all feedback and direction given"): Phase 2 (`docs/phase2/S10_S12_S14_review.md`; S11's farming year stays off), Player Agency A and B (`docs/player_agency/`), and community asks, relief work, keeping storehouses and compounding wisdom (`docs/PLAYER_AUTHORITY_INVESTIGATION.md`, section 9). The owner's earlier calls on Phase 2's rates were made by me and are open to reversal.
- **Founding and leadership** (owner, 2026-11-09; `docs/FOUNDING_AND_LEADERSHIP.md`). The player sets the founders' trades before founding and can keep a family at its work.
  - Led towns: 12 of 15 ok and 871 people, against 6 of 15 and 222 for unled towns.
  - The owner's test, play mattering more than the site, is only half met: play now matters about as much as the site. Open questions are in that doc.
  - Offices chosen from families high in prestige are a future system, not built.
- **The owner's playtest** was held on 2026-11-16 (run 1, unled on easy land: stable and small, "I just felt unneeded"), and it led to the builder direction. Runs 2 and 3 are still to come. The gathering's view lost its comparison and is a Town rules choice, not the default.

- **Economic Foundations:** backlog and sprint cards in `docs/ECONOMIC_FOUNDATIONS_ROADMAP.md`, tests and evidence in `docs/ECONOMIC_FOUNDATIONS_TEST_PLAN.md`, sprint reports in `docs/economic_foundations/`.
- **Design baseline for the economy and geography work:** `docs/RESOURCE_AND_PRODUCTION_AUDIT.md` (2026-11-02).

## State of Play

Detail on each system is in its doc: `AUTONOMOUS_OCCUPATIONS.md`, `OCCUPATION_RECONSIDERATION.md`, `HOUSEHOLD_SELF_SUFFICIENCY.md`, `EMERGENT_RECOGNITION_AND_LEADERSHIP.md`, `GUIDING_WISDOM.md`, `COMMUNITY_PRIORITIES.md`, `HOME_SITES.md`, `TOWN_UI.md`, `archive/PLAYER_AGENCY_AUDIT.md`.

- **The player builds by default** (2026-11-16). Esc > Town rules (or `-- --families-lead`) lets families lead.
- **Occupations:** families choose every trade with a hand-work stage: farm, woodcutter, toolmaker, fisher, hunter and herder. They choose by scored terms with seeded noise, and survival comes before a calling. Stone and craft workshops are player-built only. Quarries stand on stone deposits, and deposits run out (S1b).
- **Shared land:** woods, fishing water and pasture are divided among the workplaces of their kind in use. The tool trap is fixed. Kept woods are binding.
- **Reproducing the old defaults:** `--meta=comfort_calling_kept,water_not_shared,pasture_not_shared` on `tests/sim/intervention_check.gd`.
- **Accepted:** shared water cuts fishing towns' catch by up to 45%, and fishing balance may be revisited. Foundings are still decided by a few first-week work choices; no further occupation tuning is planned.

## Open Owner Decisions

Consolidated 2026-11-21. Decide the first group first.

**Families lead, you play (first):** decisions 9–12 in `docs/FAMILIES_LEAD_PLAY.md`: the calling trap, spikes at the council, keeping the ladder where families lead, and merging after FL2.

**The builder game** (stands for the builder rules)
1. **Working to need in builder towns.** It is on in every default town (the Shared compact turns it on, `HouseholdEffort.is_on`). It cost 14% of people in families-lead runs, has never been measured under the builder, and the builder has no lever against it (wisdom needs the social system). *Recommended:* measure the builder with effort on and off first. Then tie effort to the home ladder: a family short of its next rung keeps working, so building what creates wants is the lever.
2. **Living well grows the town** (`BUILDER_DIRECTION.md`, call 1). *Recommended:* first run the missing control (the basic builder with the ladder off). Then draw newcomers by the town's standing (the share of homes above settlers), not by how many homes it has, so answering needs beats building more.
3. **A tool reserve for workshops** (call 2). *Recommended:* yes, as the hearths have for wood.
4. **The wisdoms as levers** (`WORK_TO_NEED.md`, Second reading). Pride turns working to need off (+4%). Prepare's gain costs cold deaths (27 against 6). Endure is the strongest. *Recommended:* Pride moves a family one stage toward dedicated rather than straight to it. Trace Prepare's cold deaths before changing it. Nothing is retuned before the measurement in 1.
5. **Tax stances** (`TAX_AND_RELEASE.md`). *Recommended:* keep them; check the result town by town and re-run with working to need on; build Stage 2 (neighbours resent hoarders) next, because it makes the cost visible to the player; Stage 3 later. Retire the commons' "keep N days" reserve in favour of the release: one lever, not two.
6. **The master roadmap's "owner principles"** still say household autonomy and indirect influence. *Recommended restatement:* "the player builds; families decide how they live in it; culture shapes their needs and effort; the player's soft levers are culture, not orders."
7. **Playtest runs 2 and 3** on the merged build (builder, tax, working to need). *Recommended* before any new system, since all three changed after run 1.
8. **Push `develop` to `origin`.** It is far ahead of the remote and exists on one disk. *Recommended:* yes, as a backup (the owner pushes; `AGENTS.md`).

**Families-lead only (parked).** *Recommended:* leave these until families leading is played again, and keep `feature/leadership-responses` as a reference branch.
- proficiency's cost (novices at 60%, `HOUSEHOLD_SELF_SUFFICIENCY.md`);
- the tool gap;
- the "it knows the work" pull;
- the Speaker;
- occupation reconsideration's rate;
- the guiding-wisdom list.

**Still standing:**
- a harder stores disruption for validation (recommended: the first autumn);
- generated worlds (seed choice, ice, frontier climate);
- town building (`TOWN_BUILDING_MODEL.md`);
- upkeep plates;
- balance after the town terrain.

## Decisions Made (don't re-litigate without the owner)

- Woods can be cleared and spread back, and paths in use hold the land. Nobody walks through buildings, sites or the stockpile. Routes run on tile lines, fields can be trampled and fenced, and the road tool stays. Paths form from walking.
- Town building: the player plans and families build. Everything goes through one construction pipeline, and tier 0 never deadlocks.
- Map scales: the town map is the region ×4, the regional map is the atlas magnified, the whole planet is viewable, and only frontier land can be settled (on unclaimed or contested land, not frozen ground). One player settlement.
- Generated continent-style planets with a new seed each launch; the authored planet is the test world.
- Decoration never shows what the tile data doesn't hold (enforced by tests).
- Saves: named slots plus one autosave each season and on quit.
- Families lead by default again; families bring petitions, each season's council sets the town's course, and the builder is a Town rules choice (owner, 2026-11-21: `FAMILIES_LEAD_PLAY.md` decisions 1–8; on `feature/families-lead-play` until it merges).

## In Flight (unmerged, as of 2026-11-21)

Each line: branch (worktree), what it holds, what it waits for. Remove a line when its branch merges or is dropped.

- `feature/families-lead-play` (`ngg-flp`): the proposal, FL1 and its results (`docs/FAMILIES_LEAD_PLAY.md`); it holds all of `docs/families-lead-play`, which can be dropped. Waits on decisions 9–12. The run worktrees `ngg-flp-base` (baseline, `f92f537`) and `ngg-flp-runs` (`cdb749f`) hold the playtest logs; remove them after FL2's measure.
- `feature/leadership-responses`: asks, records and five tabs. Stays unmerged (builder decision 5).
- `playtest/2026-11-16-builder` (the main folder): the throwaway playtest build.
- `chore/autonomous-studio` (`ngg-autonomy`, from `develop`, 2026-11-27): the autonomous-sprint setup (`docs/sprint/README.md`): four working agents and a code reviewer, the sprint skills, the dev tools in `scripts/dev/`, and the stricter guard with its git hooks. No gameplay change. Waits for the owner's mission prompt; a sprint starts from this branch (`sprint.ps1 start`), so merging into `develop` can wait.

## Where Things Are

- **Comparison harnesses** (commands in `TESTING.md`):
  - `tests/sim/wisdom_check.gd` (`--no-reconsider`, `--no-self-sufficiency`, `--no-proficiency-effects`, `--no-secondary`, `--disrupt=`);
  - `tests/sim/speaker_check.gd`;
  - `tests/sim/workplace_choice_check.gd`;
  - `tests/sim/intervention_check.gd` (`--leave-out`, `--veto`, `--meta`, `--trace`, `--trace-tools`, `--provisions`).

  A 12-town, 6-year run takes 20–60 minutes per process. Run them in parallel from separate `git worktree`s.
- **Worktrees:** the detached run copies were pruned on 2026-11-21 (owner's word), except `ngg-auth-runs`, which holds unrecorded run logs. Remove run worktrees once their results are in a doc (`matched-runs` skill).
- **Merged feature branches** are kept for reference.
- **Saves were cleared for the playtest** (owner, 2026-11-08). The old day-82 town is in `saves_backup_2026-11-08/` beside `saves/`.
- **Deferred map work:**
  - draw the player's town on the regional map;
  - roads beyond the town's spur, abandoned settlements, mines;
  - trade only with towns in the neighbourhood;
  - town map generation runs on the main thread (about 40 ms);
  - integrated-GPU performance is untested.

## Risks And Gotchas

Code gotchas live with the code they concern, in `.claude/rules/` (saves, maps and determinism, the main scene, simulation, tests). Only project-level risks stay here.

- **Flaky test:** `tests/world_map_flow_validation.gd`, wheel-zoom drift (fails about 2 runs in 8 on a busy machine). It waits a frame count instead of for the animation to end.
- **Python on Windows:** write files with `newline=''`.
