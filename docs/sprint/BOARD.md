# Sprint Board

The sprint's live state; the director overwrites it, and git keeps the history. `scripts/dev/status.ps1` prints the Now, Next and Waiting lines at every session start. Formats: `.claude/skills/sprint-loop/templates.md`.

Sprint **2026-11-27** on `sprint/2026-11-27/base` in `ngg-sprint`, from chore/autonomous-studio + feature/families-lead-play, started 2026-11-27T10:03:07.

## Resume here
- **Now:** IND1a under code review (save audit clean); TOOLS1 investigation (designer; `docs/sprint/briefs/TOOLS1_tool_collapse.md`); base gate at fd1aec8 running.
- **Next:** IND1a review fixes then merge; FL2 measure (sim-scientist, run worktree at the merged base); TOOLS1 fix behind a switch; GEO1 lenses; IND1a matched arms A-D.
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
| FL2 | Calling's cost on its card (9b), non-urgent petitions held for the council (10), pause only for councils and urgent petitions; then FL2's measure (12) | H - the owner's open first group; fixes the trap and adds spikes | M | main.gd pause, petitions saves | base gate | next |
| IND1 | Industries wave 1 (brief `docs/sprint/briefs/IND1_industries.md`): IND1a cloth + honest soft needs; IND1b pottery, jars, spoilage; later leather, smoking, flax, milling | H - mission priority 1 | L | economy numbers, city.gd | brief done | IND1a active |
| GEO1 | Geography the player reads: overlays (soil, water, deposits, woods, pasture) and site comparison | H - mission priority 2; the owner's "site vs play" test needs a readable site | M | town map view | TOWN_MAP.md | idea |
| SCALE1 | What breaks as a town grows: run towns to 100 / 500 / 2,000 people, measure food per worker, travel share, wood radius, labour, cost per day | H - mission priority 3, evidence before mechanics | M | none (harness) | none | idea |
| WATER1 | Water and wells as a common work: fetching distance limits density; wells, then sanitation and disease from density | H - first emergent urban problem | M | errands, city.gd | SCALE1 | idea |
| STORE1 | Storage and spoilage: granary, pots, preservation make surplus keep | M - links pottery and preservation to winter | M | town_food | IND1 | idea |
| IRON1 | S15 iron and S16 tool tiers (Phase 3 Track D, authorized) | M | L | tools economy | IND1 charcoal | idea |
| FIRE1 | Fire in dense timber towns; stone and spacing as answers | M - urban hazard from building materials | M | city.gd | SCALE1 | idea |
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
- SCALE1: `tests/sim/growth_pressure_check.gd`, growth stand-in, `--arrivals=K` boom stressor, SNAP/LIMIT/END lines. Merge fd1aec8. Deterministic (--repeat). Test-only.

## Decisions
- 2026-11-27 parallel work: two engineers may hold different sections of one shared file (FL2: petition constants; IND1a: a new section of economy_balance.gd); no two engineers on city.gd, household.gd, main.gd or persistence at once - wall-clock gain, and merges conflict only by section; reversible by serializing.
- 2026-11-27 start: the owner hadn't run `sprint.ps1 start`; the director ran it (dry run first, clean), from chore/autonomous-studio + feature/families-lead-play, so the lock and hooks were in place before any work - it only adds safeguards; reversible by the owner's `sprint.ps1 end`.

## Findings
- SCALE1: **no balanced town grows past 25-39 people under today's rules**, even with 4 extra arriving families a month (starts 0-2, growth and led stand-ins). The first binding limit is arrivals blocked by food shortage (day 449-509). By year 8: no toolmaker, 0 tools, farms at about the hand-work third (5 farms making 7.4 food a day against 4.0 each nominal), fields on 13 tiles with soil 0.69, departures 162 per 100 a year. Land, woods and travel aren't binding (2-7% of ground used). 40-70 ms a day at 15-30 people. (`test-logs/b_balanced_y8_arrivals4_growth.txt`; TOOLS1 traces the cause.)
- Tooling defect: `scripts/run_divergence.ps1` writes `finished` to run.txt even when every run exited with an error (the first FL2a batch: 20 logs of 75 bytes). To fix: count failed runs and say so in run.txt.
- FL2 review: relief and newcomer petitions now keep their own 40-day pace, so relief may open more often than in FL1; up to 5 petitions can stand open. Measure relief openings a year against FL1.
- IND1: soft needs are counted lumpily: a town draws max(1, ceil(people/90)) garments a day and a supplied home keeps it 30 days, so one garment a month clothes up to 90 people; household goods likewise (ceil(homes/30)). No craft can be scale-dependent under this rule. Fixed behind `ind1_needs`. (`docs/sprint/briefs/IND1_industries.md`, The problem)
- IND1: raw wool meets the clothing need directly; clay serves only bricks; nothing preserves food (fish, game, meat lose half in about 115 days); callings such as "Of the Loom" and "Of the Deep Earth" have little or no work to draw to.

## Waiting on the owner
- IND1-1: should cloth rather than raw wool meet the clothing need by default? Recommended: yes, after arm C's measure. Meanwhile: behind `ind1_cloth`, default off.
- IND1-2: should the honest soft-need count be the default? Recommended: yes; arm B shows its cost first. Meanwhile: `ind1_needs`, default off.
- IND1-3: the store keeps its jars before homes get pots - a rule or a council lever? Recommended: a rule for now (IND1b).

## Sprint report
(Written at close, for the owner: what changed, evidence, costs, decisions made, decisions waiting, what to playtest.)
