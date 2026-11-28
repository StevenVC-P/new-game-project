# Sprint Board

The sprint's live state; the director overwrites it, and git keeps the history. `scripts/dev/status.ps1` prints the Now, Next and Waiting lines at every session start. Formats: `.claude/skills/sprint-loop/templates.md`.

Sprint **2026-11-27** on `sprint/2026-11-27/base` in `ngg-sprint`, from chore/autonomous-studio + feature/families-lead-play, started 2026-11-27T10:03:07.

## Resume here
- **Now:** TOOLS2 under code review (task e768b91; cost question first). PERF1 investigating the 69-second days at about 200 people (ngg-s-perf1). FL2a measure batch running (ngg-s-runs). Base gate green: 74 of 74 at 995f01f.
- **Next:** merge TOOLS2, then the TOOLS matched growth runs (starts 0-4, arrivals 0 and 4, metas off/on); URB1a step 0 (read-only water block in the growth harness) then URB1a; IND1a matched arms on fed towns; FL2 results doc; GEO1b founding-site comparison; IND1b pottery; TOOL0.
- **Waiting on the owner:** see the section; plus an empty untracked `scripts/domain/town_petitions.gd` an engineer created by mistake in the owner's main folder (new-game-godot) - safe to delete.
- **Running:** IND1a code-reviewer; TOOLS1 designer; base gate.
- **Session note:** this director session runs from the main folder (VS Code), so the project's agent types and skills aren't registered here: agents are spawned as general-purpose with their role file (`.claude/agents/<role>.md`) to read first, and the guard hook isn't loaded in this session. The git hooks (no push; no develop/main/master ref change while the lock exists) are live. Task worktrees are made by hand from the base (`git worktree add`), since `isolation: "worktree"` would branch from the main folder's HEAD. Commit with Bash heredocs (PowerShell 5.1 writes a BOM). The gate runs its tests in parallel and can hold all four Godot slots for a few minutes. **A fresh worktree needs `godot --headless --path . --import` before any sim runs** (the gate's validate step does it; a bare run worktree doesn't), or every run dies with class-not-found errors.

## Mission
Owner's mission prompt, 2026-11-27 ("Autonomous Civilization Development — Open-Ended R&D Sprint"), as scope, authority and budget:
- **Authority:** design and implement new systems, expand existing ones, new industries, resources, geography and map features, economic relationships, population and settlement mechanics, player interactions and UI; refactor experimental systems; provisional balance; historically plausible mechanics; simulation and test tools; reject failed experiments; pursue opportunities not named. Ordinary design and implementation decisions are delegated: when uncertain, assume, document, continue.
- **Baseline:** include families-lead-play (done at start). Decisions 1–8 preserved. Decisions 9–12: implement the recommended options behind switches, consistent with the game's identity. Resolve stale or conflicting docs. **Phase 4 (grouped families) stays off-limits**; near a protected boundary, document it and take another avenue.
- **Priorities:** (3) industries and interconnected economic complexity (agriculture, husbandry, forestry, hunting/fishing, mining, carpentry, masonry, pottery, textiles, leather, metallurgy, tools, food processing and preservation, construction, transport, storage, trade), emerging from needs, labour, knowledge, geography, density and access, viable at different scales, no arbitrary tech tree; (4) geography that changes decisions, with tools and overlays to read it; (5) what becomes hard as settlements grow (20 to 1,000,000+ people), emergent rather than population penalties, and the abstractions that would let millions keep the household identity; (6) player agency for every system (player-agency-check skill); (7) independent discovery.
- **Workflow:** the sprint-loop; functional, testable prototypes over speculative docs; validation scaled to risk; switches for uncertain systems; hardships kept; negative results recorded.
- **Budget:** open-ended. Don't stop to save tokens, but maximise development per token (scripts over reasoning, digests, selective agents, the Godot process limit, results in files). Continue until limits, a total block, the owner says stop, or nothing productive remains. Don't end the sprint lock. No approval checkpoints.
- **Git:** sprint branches and worktrees only; commit milestones locally; never push, never merge into develop/main/master, never change protected refs, never bypass safeguards, never discard the owner's changes, never touch other projects.
- **Deliverables:** working experiments, local commits, tests, findings, decisions and assumptions, defects, rejected approaches, performance findings, new opportunities, how to evaluate each feature; a prioritized handoff (recommended for integration / needs more experiment / rejected / architectural concerns / owner decisions).

## Backlog
| id | opportunity | value | cost | risk | depends on | status |
|---|---|---|---|---|---|---|
| FL2 | (done, measured) Calling's cost on its card (9b), non-urgent petitions held for the council (10), pause only for councils and urgent petitions; then FL2's measure (12) | H - the owner's open first group; fixes the trap and adds spikes | M | main.gd pause, petitions saves | base gate | next |
| IND1 | Industries wave 1 (brief `docs/sprint/briefs/IND1_industries.md`): IND1a cloth + honest soft needs; IND1b pottery, jars, spoilage; later leather, smoking, flax, milling | H - mission priority 1 | L | economy numbers, city.gd | brief done | IND1a active |
| GEO1 | Geography the player reads: overlays (soil, water, deposits, woods, pasture) and site comparison | H - mission priority 2; the owner's "site vs play" test needs a readable site | M | town map view | TOWN_MAP.md | idea |
| SCALE1 | What breaks as a town grows: run towns to 100 / 500 / 2,000 people, measure food per worker, travel share, wood radius, labour, cost per day | H - mission priority 3, evidence before mechanics | M | none (harness) | none | idea |
| WATER1 | Water and wells as a common work: fetching distance limits density; wells, then sanitation and disease from density | H - first emergent urban problem | M | errands, city.gd | SCALE1 | idea |
| STORE1 | Storage and spoilage: granary, pots, preservation make surplus keep | M - links pottery and preservation to winter | M | town_food | IND1 | idea |
| IRON1 | S15 iron and S16 tool tiers (Phase 3 Track D, authorized) | M | L | tools economy | IND1 charcoal | idea |
| FIRE1 | Fire in dense timber towns; stone and spacing as answers | M - urban hazard from building materials | M | city.gd | SCALE1 | idea |
| FL3 | Newcomers brought to the council too (meta, default off): councils become the spike, newcomer pauses go; measure as FL2M | H - FL2M: pauses still every 2.5-2.8 min, from newcomers; spikes weak | S | petitions saves | FL2 | next |
| TOOL0 | run_divergence.ps1: report failed runs instead of a false `finished`; import a fresh worktree before running | M - false results are costly | S | none | none | next |
| DIST1 | Neighbourhoods and districts that form from where trades and families settle | M | L | home_sites | SCALE1 | idea |

## Active work
| id | agent | branch | worktree | owns | started |
|---|---|---|---|---|---|
| IND1a | godot-engineer | sprint/2026-11-27/ind1a | ngg-s-ind1a | economy_balance.gd (own section), building_tiers, family_initiative, household_economy, home_ladder, city.gd (need readers), goods_need_bucket_helper, culture_effects, building registries, tests/ind1_cloth_validation.gd, docs/INDUSTRIES.md | 2026-11-27 |
| FL2 | godot-engineer | sprint/2026-11-27/fl2 | ngg-s-fl2 | town_petitions.gd, economy_balance.gd (petition constants), sidebar petition cards, tests/town_petitions*, divergence_check.gd choose_wisely, attention_observer.gd, FAMILIES_LEAD_PLAY/ARCHITECTURE/TESTING | 2026-11-27 |
| SCALE1 | godot-engineer | sprint/2026-11-27/scale1 | ngg-s-scale1 | tests/sim/growth_pressure_check.gd (new), TESTING.md line | 2026-11-27 |

## Done
- FL2: calling cost on its card, wise stand-in reads it (with FL1's 30-day store check kept); work/land/calling/settler petitions brought to the season's council (up to 3); FL1 restored by metas `fl1_petition_pacing`, `no_calling_cost`. Merge 5ee2778 (task 2a2b85b + review fix cdb0076). Gate 72/72 on the task branch; review bug fixed (the family's construction share was left out of the cost); save audit clean. Not yet measured.
- IND1a: weaver trade, wool not worn raw, spinning as side work (yields to hunger), own cloth first, honest soft-need count; metas `ind1_cloth`, `ind1_needs`, default off. Merge f6aa66e (task 7458cc3 + fixes ddda1db). Off play matches the base field for field (reference-town md5). Unmeasured in play: smoke towns made no cloth (one underfed, one without wool).
- GEO1a: Z cycles five read-only map lenses (soil, water, woods, stone & clay, pasture), legend and one-line summary each. Merge 02be03d, pasture fix 25ba145. Reviewed read-only. Screens: soil and woods read clearly; the soil lens marks most of a fertile map green (true, but little contrast).
- URB1: brief `docs/sprint/briefs/URB1_urban_pressures.md` (039c102): water fetching and wells first (kill rule if homes never sit far from water), then fouled water and sickness, fire, congestion.
- TOOLS1: investigation `docs/sprint/briefs/TOOLS1_tool_collapse.md` (d56c26e).
- SCALE1: `tests/sim/growth_pressure_check.gd`, growth stand-in, `--arrivals=K` boom stressor, SNAP/LIMIT/END lines. Merge fd1aec8. Deterministic (--repeat). Test-only.

## Decisions
- 2026-11-27 parallel work: two engineers may hold different sections of one shared file (FL2: petition constants; IND1a: a new section of economy_balance.gd); no two engineers on city.gd, household.gd, main.gd or persistence at once - wall-clock gain, and merges conflict only by section; reversible by serializing.
- 2026-11-27 start: the owner hadn't run `sprint.ps1 start`; the director ran it (dry run first, clean), from chore/autonomous-studio + feature/families-lead-play, so the lock and hooks were in place before any work - it only adds safeguards; reversible by the owner's `sprint.ps1 end`.

## Findings
- SCALE1: **no balanced town grows past 25-39 people under today's rules**, even with 4 extra arriving families a month (starts 0-2, growth and led stand-ins). The first binding limit is arrivals blocked by food shortage (day 449-509). By year 8: no toolmaker, 0 tools, farms at about the hand-work third (5 farms making 7.4 food a day against 4.0 each nominal), fields on 13 tiles with soil 0.69, departures 162 per 100 a year. Land, woods and travel aren't binding (2-7% of ground used). 40-70 ms a day at 15-30 people. (`test-logs/b_balanced_y8_arrivals4_growth.txt`; TOOLS1 traces the cause.)
- TOOLS1: **the growth wall is stranded goods, not scarcity.** Under the shared compact the toolmaker idles for wood every winter (it may use only community wood above the hearths' reserve; woodcutters' 500-1,000 private wood can't be bought: the market has no want for a workshop's inputs); community-funded holdings draw upkeep only from community tools while the toolmaker's 35-40% share finds no buyer; an empty toolmaker still counts as a producer, so no one takes the trade up. Led run, seed 169371232: 116 tools in toolmakers' shares, community 0, 15 of 18 workplaces by hand, people 58 → 22. A free monthly probe moving stranded tools: year-4 people 29 → 69. Tools fail before food; soil isn't the first cause.
- TOOLS1: harness observer effect suspected: a run's outcome changed with `--targets` (TOOLS2 fixes it).
- FL2M (`docs/sprint/results/FL2_measure.md`; FL2a at 464f273 against FL1's FLP1a/b at cdb749f, 15 towns a policy, 5 years, 0 invariant violations): **the trap is fixed, the rhythm isn't.** Wise turns callings down far more (11 yes / 77 no, against 24 / 30); wise 4 → 7 of 15 ok and 257 → 477 people, led_wise 3 → 5 and 213 → 391; against no player (FL1's none, 545) wise's paired change −19.2 → −4.5, still not above none; sign tests p = 0.12 (noise). Rhythm unchanged: 47-57% of minutes with a new decision, quiet stretch ≤ 2 min; spikes cluster only mildly at councils (40-56% of spike months against a third by chance); a pause every 2.5-2.8 min (target ≥ 3) because newcomer petitions rose about 50%; relief didn't rise. Play beats site: no (16.4 across players against 19-30 across sites). Day cost unchanged (55.6 ms median).
- TOOLS2 smoke (seed 169371232, 4 years, arrivals 4; metas off/on): food ratio year 3 0.40/0.80, year 4 0.56/0.81; toolmaker gone by year 4 off, stays on; by-hand workplaces year 3 2 of 9 / 0 of 10; both arms still stall at 24 people about day 450-480 (arrivals blocked for food). One seed: direction only. With metas on the mean tick was 452 ms against 83 ms (in review).
- Scale: on today's build, seed 190248778 grows to about 196 people by day 1079 with no metas (so the 39-person cap isn't universal), but some of its days take up to 69 s (PERF1).
- URB1: `TownErrands.is_beside_water` counts sea tiles, so coastal towns drink salt water (fixed under URB1a's meta).
- IND1a reference fingerprint went stale when FL2 merged (FL2 changes petition timing); regenerated on 464f273, which matched the merged base with IND1a off (995f01f).
- Tooling defect: `scripts/run_divergence.ps1` writes `finished` to run.txt even when every run exited with an error (the first FL2a batch: 20 logs of 75 bytes). To fix: count failed runs and say so in run.txt.
- FL2 review: relief and newcomer petitions now keep their own 40-day pace, so relief may open more often than in FL1; up to 5 petitions can stand open. Measure relief openings a year against FL1.
- IND1: soft needs are counted lumpily: a town draws max(1, ceil(people/90)) garments a day and a supplied home keeps it 30 days, so one garment a month clothes up to 90 people; household goods likewise (ceil(homes/30)). No craft can be scale-dependent under this rule. Fixed behind `ind1_needs`. (`docs/sprint/briefs/IND1_industries.md`, The problem)
- IND1: raw wool meets the clothing need directly; clay serves only bricks; nothing preserves food (fish, game, meat lose half in about 115 days); callings such as "Of the Loom" and "Of the Deep Earth" have little or no work to draw to.

## Waiting on the owner
- FL-9/10 (decisions 9 and 10, `docs/FAMILIES_LEAD_PLAY.md`): FL2 is built (default on, metas restore FL1) and measured: the calling trap is gone (answering no longer costs the town), but councils don't yet make spikes and pauses still come every 2.5-2.8 minutes, now mostly from newcomers. Options: (a) adopt FL2 as is; (b) FL2 plus newcomers brought to the council too (they're not urgent: an arrival can wait a few weeks) and auto-pause only for councils and relief; (c) revert to FL1. Recommended: (b), measured the same way before merging. Evidence: `docs/sprint/results/FL2_measure.md`. Meanwhile: FL2 stays on in the sprint build.
- IND1-1: should cloth rather than raw wool meet the clothing need by default? Recommended: yes, after arm C's measure. Meanwhile: behind `ind1_cloth`, default off.
- IND1-2: should the honest soft-need count be the default? Recommended: yes; arm B shows its cost first. Meanwhile: `ind1_needs`, default off.
- TOOLS-1: should holdings' upkeep and workshops' inputs reach families' own goods through the market (`upkeep_tools_reach`, `workshop_inputs_at_market`)? It changes the property model's upkeep rule and the market's wants (touches the tax-and-release direction and open decision 1). Recommended: yes if TOOLS2's matched runs show towns keep tools without free transfers. Meanwhile: built behind metas, default off.
- TOOLS-2: an empty toolmaker no longer counting as a producer (`vacant_not_producer`, tools only) is the parked "tool gap". Recommended: on, with the measure. Meanwhile: behind a meta, default off.
- IND1-3: the store keeps its jars before homes get pots - a rule or a council lever? Recommended: a rule for now (IND1b).

## Sprint report
(Written at close, for the owner: what changed, evidence, costs, decisions made, decisions waiting, what to playtest.)
