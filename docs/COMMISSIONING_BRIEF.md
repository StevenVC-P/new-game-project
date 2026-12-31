# Commissioning commons (brief C2, 2026-12-12)

Status now: commissions are in every founded town. As it stood while being built: C2a measured 2026-12-13 (section "Measured: C2a"); C2b built (section "Built: C2b"). Approved by director for building (C0–C7 approved by the owner 2026-12-12; `docs/CITIES_DIRECTION.md`, decision 2). C2a built and merged to develop (off by default: meta `c2_commissions`, or `-- --commissions` at founding for a playtest); its measure is on `chore/c2a-measure`. C2b built and merged (2026-12-13, same switch; see "Built: C2b" at the end); its measure not run. C2c built and merged 2026-12-14, same switch (section "Built: C2c").

## The problem

In a families-lead town the player still places the commons by hand. `SidebarPlanningPage.build` (`scripts/ui/town_sidebar/planning_page.gd`) lists "Shared works" (road, storehouse, watch post, plus the well under `urb1_water` and the meeting hall under policies) as `select_tool` rows, and `main.gd` `try_place_selected_building` calls `city.construction.request_building(type, tile)` with the player's click. An optional "Commission a building" expander even lets the player place a family's workshop. Everything else already follows the owner's direction: families site their own homes (`HomeSites`, scored terms with reasons), take up their own work (`FamilyInitiative.choose_site`, `FamilyAmbitions`), and build through one pipeline (`TownConstruction`, `ConstructionProject`). Petitions that end in a build (`TownPetitions` BUILD_HOME and BUILD_IT) already let code pick the site (`find_site`, `find_home_site`: the nearest valid tile to the stockpile, no scoring, no reason). The council card (`TownPetitions.get_cards`) only opens the Community page; FAMILIES_LEAD_PLAY §2's "next common work to build" was never built, and §3 ("the player builds the commons") is what decision 2 replaces.

## The player's decision

The player says what the community needs and roughly where, never which tile. A commission is a work (storehouse, well, watch post, meeting hall) plus an area (below). It comes up:
- at each season's council (the steady spike, four a year): the council card shows the readings that argue for a commons, and offers "Commission a common work";
- as a petition, a family asking for one near its home (C2b), perhaps one every few months in a growing town;
- on the Planning page at any time, rarely (at most 2 open commissions at once).

The right answer depends on the town. A well belongs among the homes whose water walk is longest (`TownWater`), a storehouse near the workplaces that carry food and timber, a watch post toward the edge where the risk is. A tight area may hold no clear site, and a wide one lets the family site it where it suits them, which may be far from the need. Families decide: who sites it, where within the area, who builds it and when (spare days and free families, as today). The player never sees a placement cursor.

## How it works

**1. The area is a named zone, not a brush.** An area is one of a short list of predicates over tiles the town map already holds, chosen from buttons that show how many clear sites each holds today:
- *Among the homes*: within 4 tiles of a home or residential land (`HomeSites.get_land`).
- *At the heart*: within 8 tiles of the stockpile (`city.logistics.stockpile_tile`).
- *By the water*: within 3 tiles of fresh water (`TownWater.is_fresh`).
- *Out toward the edge*: 8 to 16 tiles from the stockpile.
- *Near the Ashfords* (petitions only): within 6 tiles of the petitioning family's home (`city.logistics.get_home_tile`).
- *Anywhere in the town*: every tile; the escape that always works while any valid land exists.

Hovering a button lights its tiles with the existing lens overlay (`scripts/ui/town_lenses.gd`); nothing is clicked on the map. This is the simplest form that keeps the player out of placement and needs no new tile data. (Rejected: a brush, which is `HomeSites.mark`'s two corners again and is placement by another name; a district, which is C6.)

**2. The commission.** `TownCommissions.commission(city, work, area)` records `{id, work, area, day, source ("council" | "player" | "petition"), household}` in `city.commissions` and shows the cost first: materials (`EconomyBalance.get_build_cost`, under the player's chosen material, which stays the player's call for communal work, D6), build work in family-days, and the usual days to raise it. Nothing is deducted at commissioning: the project draws from the stores as any project does (`TownConstruction`, `can_supply`), so a town short of timber waits and the card says why. That wait is the real cost; no new price.

**3. The family chooses the site.** The next day `TownCommissions.advance_day` (called beside `TownPetitions.advance_day`, `city.gd:1121`) finds the siting family: among households with a home in or nearest the area, the one with the highest civic desire (`HouseholdCharacter` communal labor and deferential, minus self-governing and solitary, as `TownSocial.on_project_finished` already reads them) plus `FamilyInitiative.get_noise(city, household, "commons_site")`; ties go to the lower household id. Using the `HomeSites` pattern, every tile in the area that passes `construction.validate` is ranked by a rough score, the best 64 get the full terms, and the best valid one wins (ties to the earlier tile, row by row). Terms are in tiles of walking, each with a reason in the family's words:

| Work | Terms |
|---|---|
| Storehouse | walk from workplaces and fields that haul to it (carrying is real work, `TownLogistics`); nearness to homes; clear and not fertile ground; a road at the door |
| Well | homes within WELL_PEOPLE-weighted reach that now fetch from farther (`TownWater.will_draw_from`); not on a hill (`WELL_HILL_WORK_FACTOR`); beside, not on, the lanes |
| Watch post | open ground toward the edge; sight of homes; away from the stockpile |
| Meeting hall | centrality to homes; nearness to the stockpile; clear ground |

The terms use stored state only (home tiles, buildings, tile data), never the day's unsaved working values, so a load cannot change the pick. No game RNG is used; the noise is the seeded hash `FamilyInitiative.get_noise` already uses. With no valid site in the area, the commission stays open with "no clear ground in <area>", the player is told on the Overview as a notice, and nothing else happens. C2c adds an answer: open the land (below).

**4. Building reuses the pipeline.** The siting calls `city.construction.request_building(work, site, ConstructionProject.REQUESTED_BY_TOWN, siting_family_id, -1, material)`. No new construction code: crew, spare days, hauling, blocked reasons, relief work (`TownCommons.pay_relief`), cancel and priority all apply. `Building.is_unclaimed_type` already keeps wells and halls from waiting on a claimant, and `TownSocial.is_communal` already makes these four commons "communal" so a family that helps gets trust and a `built_together` memory. `ConstructionProject` gains two saved fields: `commission_id` (default -1) and `site_note` (the reasons). `REQUESTED_BY_TOWN` exists but nothing sets it today; this is its first use.

**5. Regard follows from what exists, plus one thing.** Completion goes through `TownSocial.on_project_finished` (builders gain trust; strongly communal families gain a little). New: the siting family gets `adjust_standing(+0.5)` and `civic_acts += 1` (the pattern of `contest_land` yielding land), and homes within the work's reach that now benefit get `adjust_trust(+0.25)`, only for a work that serves them (a well they will draw from). A petition answered "Commission it" gives the petitioner +0.5 trust, "Not now" -0.25 (`TownPetitions.apply_answer`'s existing sizes).

**6. Petitions that ask for a commons (C2b).** A new kind COMMONS (`ANSWERS`: Commission it, Not now), non-urgent, so it comes at the council (`COUNCIL_KINDS`, FL2 pacing, 30-day lapse). It arises only from readings the Planning page already prints: a household whose water walk takes a big share of its day with no well within reach (`TownWater.get_share_of`, under `urb1_water`); food spoiling in the open while the kept share is low (`TownFood.get_kept_factor`); policies on, no meeting hall, and a by-law paused (`TownPolicies.has_meeting_hall`); a raid or wolves near an edge home (`city.defense`). "Commission it" opens the commission with the area "Near <family>". Unanswered, it lapses and changes nothing.

## What the player reads: one card

The Underway list and a notice on completion show one card per commission, from `ConstructionDisplayHelper.get_requester_text` (extended, "the town" today):

> **Storehouse** (commissioned by you at the spring council; area: among the homes). Sited by the Ashfords, 3 tiles from the stockpile and beside 9 homes, on poor soil, with a road at the door (6 timber, 8 family-days). 11 families helped. Done in 19 days (day 214).

While waiting, the card says the stage: "waiting for a family to site it", "no clear ground in <area>", "waiting for 4 timber", "building, 4 of 8 days". A commission whose site is poor reads honestly: "the only clear ground was out by the edge, 14 tiles from the homes it serves".

## What happens to direct placement

**Recommendation: retire it in families-lead towns, keep the code dormant; no fallback.** When `commissions_enabled` is on (it becomes the default after the measure), the Planning page drops the storehouse, watch post, well and hall rows and the optional "Commission a building" expander (the owner's rule: the player never places a family's building), and `main.gd` ignores the keys T and O and a map click with those tools. `TownConstruction.request_building` (the domain API) is untouched, since petitions, families and tests call it. The retired rows stay behind `-- --builder` and `--meta=c2_direct_placement`, as the builder was. A fallback would give the player a way round the very decision this creates; "Anywhere in the town" is the always-available answer. Designations (residential land, work ground, clear, keep, till) stay: they set conditions, not buildings. **Roads stay a player designation in C2** (two clicks laying a stretch of lane is closer to land use than to a family's building); a commissioned road between two named places is a C2b question once the measure is in.

## Systems it touches

- New `scripts/domain/town_commissions.gd` (`TownCommissions`: areas, siting, card text, saved state), a static class like `TownPetitions`.
- `scripts/domain/city.gd` (high risk): `commissions: Array`, `next_commission_id`, `commissions_enabled` (saved, default false; the meta `c2_commissions` sets it for comparison runs, as `policies_enabled`), one call in the daily tick.
- `scripts/domain/construction_project.gd`: `commission_id`, `site_note`.
- `scripts/domain/town_petitions.gd` (C2b): kind COMMONS, council card lines.
- `scripts/domain/economy_balance.gd`: every number (zone radii, 64/8 candidate counts, caps, the civic standing step), under a Commissions heading. Costs and work days are the existing ones.
- `scripts/ui/construction_display_helper.gd`, `scripts/ui/town_sidebar/planning_page.gd`, `scripts/ui/town_lenses.gd` (zone highlight); `scripts/main.gd` only dispatches the `commission` action and drops retired keys (no simulation logic; high risk).
- Goods move only through `TownLedger` via the project, as always.

## Scale

Per family: nothing new each day. Per commission: one siting (rough rank over at most ~1,700 area tiles, full terms on 64, routes on 8, the same shape and cost as `HomeSites`, measured there at 14 to 36 ms), plus one pass over households to find the siting family and the homes it serves, O(households). At 20 households: a commission or two a year, no cost to notice. At 200: perhaps ten a year, a few ms each. At 2,000: dozens a year, still once each and never per day; the daily cost is the existing construction scan plus a check of at most 3 open commissions. Area tiles and homes are read from tile data and `city.logistics`, never copied per family. With grouped families (Phase 4) the "household" in the siting terms becomes the group's home tile and the count of homes served becomes its size; the function does not change.

## Grounding

Game convention, with plain history behind it: village wells, granaries and halls were decided by the assembly or manor court and raised by the villagers' common labour on land the village held, sited by custom and need, not by a lord's survey. No new rates: every cost and work figure is already in `economy_balance.gd`. New numbers (zone radii, caps) are conventions, chosen before any run and not tuned to a result. The `historian` agent is not needed.

## Milestones

Each behind `City.commissions_enabled` (meta `c2_commissions`), default off until measured.

**C2a: one commons, end to end (the storehouse, which is the granary, since it keeps food dry; it exists in the default game, unlike the well).** Files: `town_commissions.gd` (new), `city.gd`, `construction_project.gd`, `construction_display_helper.gd`, `planning_page.gd`, `town_lenses.gd`, `economy_balance.gd`, `main.gd` (action and keys), `tests/town_commissions_validation.gd` (new), `tests/town_sidebar_validation.gd` (keys), `tests/sim/divergence_check.gd` (wise and led_wise stand-ins commission instead of placing; strict never does). The owner plays: at a council, commission a storehouse in an area, watch a family site and build it, read the card.

**C2b: every commons kind.** Well, watch post, meeting hall with their terms; the COMMONS petition and council lines; retire the rows and the expander when switched on. Files: `town_commissions.gd`, `town_petitions.gd`, `town_water.gd` (reading), `town_policies.gd` (hall reading), `planning_page.gd`, `main.gd`, `tests/town_petitions_validation.gd`, `tests/town_water_validation.gd`, `tests/village_policies_validation.gd`.

**C2c: opening land.** When an area holds no valid site, the commission offers "open the land": it marks woods in the area for clearing through `TownWoodland` (the nearest woods to the area's centre, so woodcutters fell them as today) and sites once ground is clear; wet or hill ground is never marked. Also lets a commission name an existing designation (till, residential) as its area. Districts beside the map are C6, not here. Files: `town_commissions.gd`, `town_woodland.gd` (a marking call only), `planning_page.gd`, test additions.

## Measures

Matched runs, switch on against off, the `divergence_check.gd` stand-ins (none, strict, wise, generous, led_wise), 30 towns, same seeds, boom and natural growth, 10 years:
- **Commons built with no placement:** every commons in the on runs has `commission_id >= 0` and `requested_by == town`; zero player placements.
- **Build time and cost:** days from commission to done, materials, and family-days, against the player-placed ones off. Target: median within 25% of off; no commission waiting on a site more than 10 days where valid ground exists.
- **Site quality:** mean walk of served homes or workplaces to the commons, against the player-placed site (wise stand-in, nearest to stockpile). Target: within 1 tile or better; a worse site must come with a reason on the card.
- **Regard:** mean trust change of builders and of the siting family; household count with `built_together`. Target: positive, no household's trust below off by more than noise.
- **Town outcomes:** people, hunger deaths, food spoiled (storehouse), water walk (well) within noise of off; the led against unled gap (led_wise against wise) must not shrink.
- **Costs to watch:** commissions never sited, dead commissions at year end, area choices where "anywhere" was needed, time per siting.

## Saves and determinism

New fields (`city.commissions`, `next_commission_id`, `commissions_enabled`, the two project fields) are plain data and default to empty or off, so `SaveCodec.restore` leaves them at defaults in old saves. A saved town with player-placed commons loads unchanged: their projects and buildings are `requested_by == player`, untouched; a commission can be switched on mid-game and only governs later ones. The site is stored in the project when chosen, so a load never re-picks it; an unsited commission re-runs its siting the next day from stored state alone. No game RNG, and no tile or map change, so the world fingerprint is unchanged and no save is refused. Acceptance (`tests/town_commissions_validation.gd`): (1) the same seed gives the same site and note, twice; (2) save mid-wait, load, continue equals continuing straight (`save-determinism-auditor` before merging); (3) an area with no valid site stays open and reports it; (4) a site is never on residential land it cannot take, nor water, rock or an occupied tile; (5) the project is `REQUESTED_BY_TOWN`, funded from the stores, built by the existing crews; (6) a town with the switch off plays field for field as before; (7) an old save with a player-placed storehouse loads and finishes it; (8) the retired rows and keys are gone only with the switch on.

## Owner calls

None are irreversible, and all are within decision 2. For awareness, with the director's recommendations already applied:
- **Retire direct placement, no fallback** (recommended above). If the owner wants a fallback after playing, a single "place it yourself" button is a one-line return.
- **Roads stay a designation in C2.** Revisit at C2b's measure.
- **Becoming the default** is the usual call after the measure, as for every C milestone.

## Risks and the cheapest check

Riskiest assumption: that a family's scored siting is good enough, and legible enough, that the player stops wanting to place the building. Cheapest check, before any UI: build only `TownCommissions` siting for the storehouse and run it headless on 12 real town maps against `find_site` (the nearest valid tile) and a hand-placed wise site; compare mean carrying distance and the reasons produced. If siting loses by more than a tile or two, tune the terms first (fixed before the run, not to its result). Second risk: an area too small to hold a site, leaving the player stuck. The check is the count of "no clear ground" outcomes per area in the same run; the always-valid "Anywhere" and the card's plain statement are the answer, and C2c's open-the-land lifts it. Third: a stand-in player who commissions every season floods the town's timber; the cap of 2 open commissions and the stores' own wait cover it, and `strict` and `generous` stand-ins in the measure show it.

## Measured: C2a (2026-12-13)

Commissioned storehouse against the player-placed one, as `docs/COMMISSIONING_BRIEF.md` "Measures" asks. Code: develop at c0039cc, unchanged. Harness change: commit 2fc51f7 on `chore/c2a-measure` (from c0039cc), `tests/sim/divergence_check.gd` and `tests/sim/c2a_digest.py`; read-only records, no game change. Everything below is in `test-logs/c2a_measure/` of the `ngg-c2a-measure` worktree (`run.txt`, `digest_year10.md`, `digest_year3.md`, the per-batch logs).

### What was compared, and what the harness could not say before

`divergence_check.gd` already had a wise stand-in that commissions a storehouse at the first council when `c2_commissions` is on, but with the switch off it places nothing at all: no baseline of "the player placed it" existed. I added one harness-only meta, `c2_player_places`: at the same council, on the same condition (no storehouse standing or planned), the wise player places the storehouse by hand at the valid tile nearest the stockpile (`choose_commission_site`, the brief's "wise stand-in, nearest to stockpile"), requested as `player`. The TOWN lines now carry a `c2` block: at the moment of the decision, the site a family would choose and the site the hand rule would choose, both computed from the same town state with their walks and search times; each storehouse project's life (who requested it, days supplying, days with a crew, builders, trust of builders and others before and after, built_together homes); the commissions' states; food spoiled.

- **Off** = `--meta=c2_player_places`. **On** = `--meta=c2_commissions`. Same players (wise, led_wise), same towns and seeds, 5 environments x 6 starts = 30 towns each, natural growth, 10 years, ordinary condition, `--every-year`. Arms are identical until the council on day 92 (checked: same decision day in 60 of 60 pairs).
- **none and strict** never commission, so on against the unchanged game is an inertness check, 30 towns each.
- Fixed beforehand: sizes, arms, players, years and the measures. Nothing changed after results. Paired by (environment, start, seed); sign test is two-sided exact on non-zero differences.
- Not run: `generous` (never commissions, same path as strict), boom (`growth_pressure_check.gd --arrivals=4`; it has no `c2` hooks and I did not extend it), a third arm with no storehouse at all.

### Per target

| Target (brief) | Verdict | Numbers (off -> on; medians [range]) |
|---|---|---|
| Commons built with no placement | **Met** | All 60 storehouse projects in the on arm (30 wise, 30 led_wise) have `commission_id >= 0` and `requested_by == town`; 0 player placements on, 60 off. The switch is inert for none and strict: 30 of 30 towns identical in people, households, deaths, departures, short days, buildings, stores, flows, trust, success, at years 3 and 10, for each. 0 invariant violations, 0 script errors, 8 of 8 towns identical on `--repeat` (4 years). |
| Build time and cost within 25% of off | **Met** (by construction) | Median days commission to done: wise 389 -> 358 (-8%), led_wise 274 -> 274 (0%). Cost 8 timber and 8 family-days in all 46 built, both arms: it is the same project. Paired days differ in 7 of 21 (wise) and 7 of 25 (led_wise) towns, sign p = 1.0 for both. The "requested to done" row shows -1 day, p < 0.001, only because a family sites it the day after the commission. |
| No commission waits on a site more than 10 days where valid ground exists | **Met** | Days commission to siting: 1 in 60 of 60 (range 1 to 1). Never sited: 0. "Anywhere" needed: 0 of 60 (the homes area held a median 65 clear sites, minimum 4). |
| Site quality within 1 tile or better, a worse site with a reason on the card | **Partly met** | Paired on the same town state, family site minus hand-rule site. Load-weighted carrying walk after the storehouse: wise -0.48 [-4.04 to +0.47], led_wise -0.41 [-4.04 to +0.26]; worse by more than 1 tile in 0 of 60. Mean distance to homes: -0.95 and -0.74 (better; worse by more than 1 tile in 3 and 5 of 30). **Mean distance to workplaces: +1.04 [-3.09 to +6.88] and +1.55 [-2.58 to +3.85] (worse; by more than 1 tile in 15 and 17 of 30).** Distance to the stockpile +3.75 and +3.50 tiles (the hand rule always picks 2 tiles; families pick 6). Homes within reach 4 -> 6 (wise), 5 -> 5.5 (led_wise); carrying saved per day (the family's own term) 0.65 -> 4.15 and 1.95 -> 5.20. The family tile equals the hand tile in 0 of 30 (wise) and 3 of 30 (led_wise). Every card carries its reason ("6 tiles from the stockpile and beside 6 homes, where 1 workplace would carry less, on poor soil"); a family site on farmland in 3 and 4 of 30 (hand rule 4 and 3). |
| Regard positive, no household below off by more than noise | **Met for builders and the siting family; per-household trust not measurable** | Builders' trust change: wise 0.475 -> 0.500 (paired 2 up, 1 down, 18 same), led_wise 0.500 -> 0.500 (0 up, 1 down, 24 same); other families 0.25 both. Siting family (on only): +0.70 [-1.5 to +2.1] (n = 19) and +0.875 [0 to 1.84] (n = 22); standing at completion 3.75 and 2.88. Homes with a built_together memory at completion 2 -> 2 and 1 -> 1. Town mean trust, on minus off: year 3 -0.053 (wise, p = 0.42), -0.028 (led_wise, p = 0.77); year 10 -0.067 (p = 1.0) and -0.142 (p = 0.51): medians 0, direction slightly negative, inside the noise. Only the town mean is recorded, not each household's trust. |
| Town outcomes within noise | **Met, with one near-signal** | People, on minus off, paired: wise year 3 median 0 [-38 to +14], 3 better / 9 worse / 18 same, **p = 0.15**; year 10 7 / 5 / 18, p = 0.77. led_wise year 3 3 / 4 / 23, p = 1.0; year 10 4 / 5 / 21, p = 1.0. Across all 10 years, wise p runs 0.15 to 1.0 and led_wise 0.39 to 1.0. Hunger deaths, departures, short days, food spoiled and tick ms: every sign test at years 3 and 10, p >= 0.48. Towns ok: wise 17 / 17 at year 3, 11 / 11 at year 10; led_wise 21 / 21 and 6 / 5. Food spoiled (what a storehouse is for): median difference 0 at every year; mean -11 (wise) and -73 (led_wise) of about 1,000 and 1,900, p = 0.54 and 1.0. Water walk: not applicable in C2a. |
| led_wise minus wise gap does not shrink | **Met at year 3; not distinguishable later** | People gap per matched town, off -> on: year 3 median +7.0 -> +6.5 (mean +11.4 -> +12.7; 11 better / 5 worse, p = 0.21); year 5 median 2.0 -> 1.5 (mean +12.7 -> +10.1, p = 0.82); year 10 median 0 -> 0 (mean +3.3 -> -4.6, p = 1.0, floor-limited as most towns are gone). No reliable shrinkage, no reliable growth. |
| Costs to watch | see below | Never sited 0 of 60. Open at year 10: wise 8 off / 9 on, led_wise 5 / 5; all but one (wise, in a town still alive) are in towns that had already died. Search time for one siting (function only): family 4.7 ms [0.9 to 13.1] (wise), 4.4 ms (led_wise); hand rule 32 ms. Daily tick cost: paired median 0.02 ms, p = 0.86. |

### Results by year (people, on minus off, paired; 30 towns each)

| Year | wise: ok off/on, median people off/on, better/worse/same (p) | led_wise: ok off/on, median people off/on, better/worse/same (p) |
|---|---|---|
| 1 | 19/19, 20/20, 0/1/29 (1.00) | 23/23, 23/23, 0/0/30 (1.00) |
| 3 | 17/17, 27/26, 3/9/18 (0.15) | 21/21, 32/33, 3/4/23 (1.00) |
| 5 | 13/13, 9/15, 6/10/14 (0.45) | 14/15, 28/36, 5/7/18 (0.77) |
| 10 | 11/11, 0/0, 7/5/18 (0.77) | 6/5, 0/0, 4/5/21 (1.00) |

The two arms part ways in a few towns once the storehouse stands in a different place (people differ in 12 of 30 wise towns and 7 of 30 led_wise by year 3), in both directions; that is the whole outcome difference.

### Surprising or worth the owner's eye

1. **A storehouse takes about a year to go up in either arm, and commissioning does not change that.** Commission to done: median 389 (wise) and 274 (led_wise) days, with a tail to 3,170 days. Crew at work: a median of 25 and 19 days; the rest is waiting. The blocked reasons over all projects are "no builders free" (about 30,000 project-days in wise) and "waiting for 8 wood" (about 9,000). Counting towns with the storehouse standing: by year 1, 9 of 30 (wise) and 11 of 30 (led_wise) in both arms; by year 3, 20 and 21. The commission queues for the same spare builder days as a player-placed one. If the owner wants a commissioned commons to arrive on a council's rhythm, that is a construction-priority question, not a siting one.
2. **Families site the storehouse farther from the stockpile than the hand rule: 6 tiles against 2.** That is a choice, not a failure of the siting (the hand rule's site beside the stockpile saves about 0.7 to 2 tiles of carrying a day, the family's 4 to 5), but the plain mean walk to workplaces is worse by about 1 to 1.5 tiles in half the towns, so "within 1 tile" does not hold on that one measure. The cards name the reasons, but the homes and "carry less" reasons say nothing about the workplaces that do not carry less. A baseline that was not the nearest-the-stockpile rule would be a fairer comparison; this is the one the brief names.
3. **Ten years is mostly the baseline collapsing.** Towns ok falls to 11 of 30 (wise) and 6 of 30 (led_wise) by year 10, and the median town has no people left, in both arms and for none and strict (none 11 of 30, strict 10). It is the same in the off arm and in the unchanged game, so it is not C2a, but it limits year-10 outcomes to a floor; year 3 and 5 carry the outcome comparison. I did not look into why towns die.
4. **Each town commissions exactly once** (the stand-in commissions a storehouse at the first council, day 92, while the town has none), so the cap of 2 open commissions, repeat commissions, the other areas (heart, water, edge) and the "no clear ground" path were never exercised in a run (the validation test covers them).
5. 14 of 60 on-arm storehouses were still unfinished at year 10, 13 of 60 in the off arm, nearly all in towns that had died first.

### Director decisions after the measure (2026-12-13)

- **Site quality is judged by the load-weighted carrying walk**, not the plain mean walk to workplaces. A storehouse serves what is carried to it, and on that measure the family's site is never worse than the hand rule's by more than 1 tile (0 of 60) and is better on the median. The plain walk stays reported.
- **C2b gives a commissioned commons first claim on spare builder days**, so a council's commission is built on the council's rhythm, not after a year in the queue. C2b's measure: days from commission to done, and what the families' own building loses.
- **The isolating arm waits for C2b's measure.** The wise player's year-3 tendency (3 better, 9 worse, p = 0.15) is not significant. The arm runs before C2 becomes the default.

### What this does not measure

- Only the storehouse and only the "among the homes" area; the stand-in never chooses any other area or work.
- Per-household trust (only the town mean, the builders' and the siting family's).
- Natural growth only; the brief's boom runs were not made. `generous` was not run.
- Against a town with no storehouse at all: not run. The off arm has the player-placed one, as the brief says, so "does the storehouse matter" is open, and the food-spoiled number is the only reading on it.
- Whether the harm tendency in the wise player's year 3 (3 better / 9 worse, p = 0.15) is a real effect of the farther site, the one-day later start or the siting family's standing. The arms differ in site, in one day, and in who is recorded as requester. An isolating arm (the player-placed switch placing at the family's tile, as `player`) would separate site from process; I did not run it.
- The game itself (UI, card text on screen, saves); `tests/town_commissions_validation.gd` covers saves.

## Built: C2b (2026-12-13, `feature/c2b-commons`)

Behind the same switch as C2a (`City.commissions_enabled`, meta `c2_commissions`); off, the town plays and saves as before.

- **Every commons kind.** `TownCommissions.get_works`: the storehouse and the watch post wherever commissions are on, the well only under `urb1_water`, the meeting hall only under standing policies. Terms, in tiles of walking a day, each with a reason: the **well** saves the walk for water of the families who would fetch from it (each one's round trips over what is nearer than its nearest water now, the first `WELL_PEOPLE` people only), a hill counts against it, a lane beside it for and a worn path under it against; the **watch post** wants distance from the stockpile (up to the edge ring), homes in sight, and open ground; the **meeting hall** wants a short mean walk from the homes, nearness to the stockpile, no farmland, and a road. Numbers in `EconomyBalance`, Commissioning commons (C2b block), all conventions fixed before any run. A finished well gives each family that will fetch from it +0.25 trust ("a well near home").
- **The COMMONS petition.** `TownPetitions.COMMONS` (answers "Commission it", "Not now"), non-urgent, brought at the council (last of `COUNCIL_KINDS`; also monthly under FL1's pacing), at most one at a time, from `TownCommissions.get_needs`: food lying in the open (at least 150, under half of it roofed, no storehouse planned; the families who carry food in ask first, farthest from a store first); a family whose water takes at least `POLICY_SIGNAL_WATER_SHARE` of its day with no well planned it would fetch from (longest walk first); rules paused for want of a meeting hall (`TownPolicies.get_waiting_for_hall`; the most civic family first); a raid not driven off, or wolves at a workplace in winter, with no watch post standing or planned (the wolves' families first, then the homes farthest out). A family asks only where open ground near its home can take the work. "Commission it" opens the commission in the area `NEAR` (within 6 tiles of the asker's home) and gives +0.5 trust; "Not now" -0.25; unanswered it lapses and changes nothing. A petition's commission whose family has left closes.
- **Council lines.** `TownCommissions.get_council_lines` adds families walking far for water, raids against watch posts kept, and rules waiting for a meeting hall, beside C2a's food under a roof and what is commissioned.
- **Direct placement retired while on.** The Planning page's **Shared works** keeps only the road; the storehouse, watch post, well and hall rows and the optional **Commission a building** expander are gone; `main.gd` ignores T and O (`select_building_type` refuses a retired tool, which also covers the B catalog and the rows) and a map click with a commons tool. The meta `c2_direct_placement` keeps them; a builder town (`-- --builder`) has no commissions. `TownConstruction.request_building` is untouched. The family-building keys (1-0, Q-R, Y, U, H) and the Overview's "Plan a farm" style buttons are unchanged: the brief names only T and O.
- **Builders' first claim** (director, after C2a's measure). `TownCommissions.order_builders`, called in `TownConstruction.advance_day` after the housing priority's order: the commissioned sites move to the front of the day's workable list, the rest keep their order behind them. Free families (no holding) are handed out down that list, so a commission gets them first. Spare time is unchanged where the gathering is on (a family's own site, the well it will fetch from, and the work it chose to help come first); without the gathering, first-come spare time follows the same list. On a day the order changed anything, `note_builders` adds to the commission's record: `first_days`, `first_builders` (free families on it those days), and `families_waited` / `others_waited` (site-days the families' own projects, `REQUESTED_BY_HOUSEHOLD`, and the other sites had no builder at all, counted on the first commission with builders). The waits are an upper bound on what the families' building gave up; the switch-off arm gives the true difference.

For the measure: days commission to done against C2a's (median 274 to 389), the four record counters per commission, the families' own projects' days to done on against off, and the COMMONS petitions' tallies (`commons:commission`, `commons:not_now`, `commons:lapsed`, `commons:not_commissioned` in `City.petition_counts`). The harness stand-ins answer a COMMONS petition with its first answer (wise, generous) or its second (strict), as for any kind; the stand-ins that place commons directly still can, since the domain API is open: `divergence_check.gd` `build_meeting_hall` (policy stand-ins) and `growth_pressure_check.gd`'s well placement; the measure's harness should switch them to commissioning with the switch on (not done here: harness files are outside C2b's claim).

## Built: C2c (2026-12-14, `feature/c2c-open-land`, same switch)
- **Opening the land** (`scripts/domain/town_land_opening.gd`). Where an area holds no clear site, its button on the Planning page reads "At the heart (fell 4)": commissioning there also opens the land. A commission already waiting for ground offers the same on its card and on the Overview's notice. It marks the trees of one footprint for clearing, the woodcutters fell them as any marked woods, and a family sites the work on the day the last one is down, wherever in the area suits it best.
- **Which ground:** the footprint with the fewest trees, then the nearest to the heart (a petition's: the asking family's home). The brief said "the nearest woods to the area's centre"; fewest trees first costs the woodcutters least and leaves the woods standing. Never water, rock, hill, roads or built ground, and never woods the player keeps.
- **The card** counts the tiles felled and says what holds the clearing up (no working woodcutter, none can reach them, no food). Withdrawn, closed or sited elsewhere, the marks it made come off. The player's own marks stay.
- **Families' buildings are no longer the player's to place** (owner, 2026-12-12: the player never places a building). With the switch on every building tool is retired: the keys 1-0, Q-R, Y, U and H pick up nothing, the B catalog lists only land tools, and a card's "Plan a farm" becomes "Ask families for food" (an appeal). Plots, residential land, roads, work ground, clearing, keeping and tilling stay. `TownConstruction.request_building` is untouched, and `c2_direct_placement` and `-- --builder` keep the tools.
- **Not built:** naming an existing designation (tilled or residential land) as a commission's area. "Among the homes" already covers residential land, and no common work belongs on tilled land.
- **Saves:** two keys on a commission's record, read with defaults, so older saves load. A save made while the trees come down plays on as the original.
