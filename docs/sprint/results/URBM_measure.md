# URBM: does water create a decision, and do wells answer it? (matched runs, 2026-12-03)

Base 65740e3 (the sprint base), worktree `ngg-s-runs`. Harness `tests/sim/growth_pressure_check.gd`, 5 years, `--yearly --seasonal --targets=20,40,100`, TOOLS2-style growth stand-in (the harness default). Raw logs and digests: `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\urbm\` (`digest.py`, `digest_out.md`, `extra_out.md`, `batch.ps1`).

## Design (fixed before the runs, not changed after)
- **Arms:** OFF (no `urb1_water`), WATER (`--meta=urb1_water`, no wells), WELLS (`--meta=urb1_water --wells=dig`).
- **Sites (9):** river fertile_valley 0, 1 and rocky_highland 1; coastal balanced 3 and forested 1 (the brief's step-0 sites); dry forested 0, 2 and balanced 0, 1 (balanced 1 chosen as dry, confirmed in its SNAP "no_drinking_water"). **Conditions:** natural growth (`--arrivals=0`) and a mild boom (`--arrivals=2`). 54 runs, 18 matched triples. Two workers, 3 h timeout (each run took 1-3 min).
- **Smoke:** forested_0, 1 year, wells arm, `--repeat`: replay identical, no invariant lines. Across all 54 runs: no invariant, crash or timeout lines; stderr logs empty.
- The harness's `water` block has two readings. "kept-route share" is the read-only step-0 estimate and is 0 for a family with no drinking water at all; "game share" is the game's own `water_share` including the cap. For dry and coastal sites only the game reading shows the hardship, so tables below use it for targets.

## Headline (what the evidence supports)
1. **Without wells, water on this map is a death sentence on dry and coastal sites, not a hardship.** WATER arm: 0 of 4 coastal and 5 of 8 dry towns lived to day 1800 (the rest are mostly tiny: median peak 12 people against 65 off; sign test on peak people 2 more / 16 fewer / 0 ties, p = 0.001). At 20 people 93% of dry-site families and 100% of coastal families are at the 0.25 cap. Nothing in the town can answer it except a well. It also emptied towns fast: median emptied day 599 (range 299-1589).
2. **A well by about day 40 restores the town.** WELLS vs WATER peak people 14 more / 1 fewer / 3 ties, p = 0.001; 8 of 8 dry and 3 of 4 coastal towns survive (the one loss, forested_1 natural growth, had its well on day 34 and 0 short-water days, so the loss is not water). WELLS vs OFF peak people: 12 more / 6 fewer, p = 0.24, noise; dry sites 4 / 4. Year-1 people on dry sites: off 29.5, water about 7, wells 28.5: the ~40 days at the cap before the first well cost almost nothing by year 1. Short-water family-days in the wells arm: 0-200 per run.
3. **On a river the cost is real, moderate and not a decision at hamlet size.** River towns pay a tenth of the day (game median 0.071 at 20 people, 0.106 at 40, 0.067 at the one 100-person town), nobody reaches the cap, and WATER vs OFF on rivers is not distinguishable (peak people 2 more / 4 fewer, p = 0.69; n = 6). A well on a river cut the share to about 0.015-0.024, but did not change people (peak 3 / 1 / 2, p = 0.63) or food per adult (0.568 off, 0.708 water, 0.592 wells; noise). fertile_valley_0 (homes 6 tiles from the bank) never digs a well because it never needs one.
4. **The decision the player faces is "dig a well at once" on dry and coastal sites and "optional" on rivers.** This run cannot say whether *where* or *when beyond day 40* matters, because the stand-in digs one well at the same rule and the first well always came on day 32-51 (median 40), nearest the block's middle (median distance to a source 4-7 tiles at 20-100 people, wells arm). No arm varied well siting or timing, and no town in the wells arm had more than 2 wells. I did not add arms after seeing results.

## Targets (brief's, fixed beforehand): met or not
| Target | Result | Verdict |
|---|---|---|
| 20-40 people median water share <= 0.06 | River sites (game share): 0.071 at 20 people (n=4), 0.106 at 40 (n=3). p90 0.087 / 0.140 (target <= 0.12: met at 20, not at 40). Dry/coastal: 0.25, at the cap. | **Not met** (rivers 0.07-0.11; the brief's step-0 had 0.055 at 22 people on fertile_valley_1; the median here includes sites with homes 18 tiles out) |
| ~100 people, no wells: median 0.08-0.15, >= 10% at cap | Only one WATER-arm town reached 100 people (fertile_valley_1, boom): game median 0.067 (kept-route estimate 0.086), p90 0.11, 0% at the cap. No dry or coastal WATER-arm town reached 100 (they empty or stay under 20 people at the cap). | **Not testable as specified, and where read, not met** (n = 1; at-cap 0%). The cap is reached only by towns that then die. |
| ~100 people with wells: median <= 0.07, p90 <= 0.12, <= 2% at cap | n = 4 towns reached 100 (river, coastal, 2 dry): median 0.029, p90 0.048, 0% at cap. At 20 and 40 people on dry sites 0.025 / 0.020. | **Met** |
| Well-digger beats no-wells on food per working adult by >= 5% (and departures) | At the 100-person snapshot the only paired site is fertile_valley_1 boom: 0.836 (water) -> 0.949 (wells), +13.5%. Across all years 3-5 and all runs: 0.529 water, 0.607 wells, sign test 4 better / 3 worse / 2 ties, p = 1.0, and the WATER arm is only the survivors. Departures: 9 fewer / 6 more / 3 ties, p = 0.61 (noise). | **Not demonstrated on the measure as specified (n = 1 paired, rest survivor-biased).** On survival and population the well wins clearly (headline 2). |
| Added cost < 2 ms/day at 100 households | `cost_ms.day_mean_30` is wall-clock with two or more Godot processes running. The one site where all three arms reached 100 people (fertile_valley_1 boom): off 93.0, water 96.3 (+3.2), wells 111.5 (+18.4) ms. | **Not determined**; cannot separate 2 ms from machine noise. Needs an isolated, single-process benchmark (`scale_check.gd` with the meta on) |

## Costs and findings that make the feature look worse
- Dry and coastal sites are unplayable without the well: 9 of 12 are emptied. The brief's second risk (a 0.25 cap makes dry and coastal sites unplayable from day one) is confirmed for the no-well case; the well answers it, so the hardship is "fair" only if the player is told to dig at once. The wells stand-in dug a well in 16 of the 18 site-conditions (all but fertile_valley_0, both conditions).
- Under the boom, WELLS had more cold family-days than WATER (4691 vs 873, 7 / 1 / 1, p = 0.07; all sites 13 / 3 / 2, p = 0.021) because the town it keeps is bigger, not because water time cost heat; cold departures in the boom were also higher with wells (6 / 0 / 2 in the first 8 triples, p = 0.031, before the last site finished). Cold and hunger by water arm are otherwise not different (hungry family-days 8 / 8 / 2 ties, WELLS vs WATER p = 1.0). There is no sickness or water cause in `HouseholdMortality` yet, so deaths are hunger and cold only; no overwork or other new departure cause appeared.
- WELLS vs OFF on rivers: a well did not raise river towns' people (peak 48 vs 34.5 off, noise), and river year-5 people 11 vs 30.5 off, noise at n = 6 with chaotic towns (rocky_highland_1 empties in all arms).
- WELLS vs OFF cost deaths on river sites (7 vs 2.5 median, n = 6, noise).

## Reading for the player
- **Is a dry site without a well a fair hardship or a death sentence?** A death sentence on this map. Every family is at the cap (0.25) in the first weeks and towns of 5-20 people drain away over 1-4 years. Wells are the only answer and they work.
- **Does where and when the well goes matter?** On this evidence the *when* is dominated by "within the first season": 32-51 days left a 40-day window that cost 0-200 short-water family-days and nothing by year 1. Whether a later well (a month 3, 6) would still rescue a town was not tried; whether siting changes the 0.015-0.033 median share was not tried (one well, stand-in siting). The only place siting visibly matters in these data is the river (a 0.07-0.11 share without a well versus 0.015-0.024 with one), which changed no population or food measure. To answer the question a follow-up would need arms varying the dig day (for example a first well on day 40, 120, 240) and the siting rule (block middle, bank, heart), both stand-in changes in the harness, not game code.
- Water in this build makes "dig a well" the first decision on every dry and coastal site (12 of 12) and an optional one on rivers (no well was dug on 2 of the 6 river site-conditions, and on the others it changed no population or food measure).

## Caveats
- n = 9 sites x 2 conditions; one river site (fertile_valley_1) supplies nearly every 100-person river reading. Rocky_highland_1 empties in every arm, including OFF. Dry/coastal 100-person readings in the no-wells arm do not exist.
- Dry/coastal sign tests across arms compare towns that diverge by chaos after the first weeks; sign tests count a town as one pair, with ties for equal values.
- The stand-in is one fixed digging rule; "wells" here means that rule, not a player.
- "Food per working adult" is `food_per_working_adult_90d` at year ends (mean years 3-5) and in the 100-person snapshot; a town with no people has no reading, so survivors only.
- Cost is wall-clock and unreliable at this parallelism.
- Determinism: one repeat run only (smoke).

---
# Appendix: tables (generated by `test-logs/urbm/digest.py` and `extra.py`)
Columns "water vs off" and "wells vs water" give (new more / new less / ties, two-sided sign test p). Medians with [min-max]. Sites: river (3), coastal (2), dry (4), each x natural growth and boom.

﻿# URBM digest (18 complete triples of 18 site-conditions)

Invariant/crash/timeout lines: none 

## All sites (18 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 25.0 [4-53] | 10.0 [0-38] | 23.0 [10-48] | 1/16/1 p=0.0 | 15/0/3 p=0.0 |
| people year 2 | 33.5 [0-111] | 8.0 [0-70] | 36.0 [0-98] | 3/15/0 p=0.008 | 14/0/4 p=0.0 |
| people year 3 | 52.0 [0-177] | 2.0 [0-77] | 44.5 [0-174] | 2/14/2 p=0.004 | 14/1/3 p=0.001 |
| people year 4 | 47.5 [0-245] | 3.5 [0-82] | 56.5 [0-242] | 3/14/1 p=0.013 | 13/1/4 p=0.002 |
| people year 5 | 45.0 [0-270] | 0.0 [0-106] | 63.5 [0-279] | 1/16/1 p=0.0 | 13/1/4 p=0.002 |
| peak people | 65.0 [5-270] | 12.5 [0-106] | 79.5 [10-279] | 2/16/0 p=0.001 | 14/1/3 p=0.001 |
| food per working adult (90d, mean yrs 3-5) | 0.528 [0.36-0.83] | 0.529 [0.29-0.87] | 0.607 [0.35-0.92] | 4/4/0 p=1.0 | 4/3/2 p=1.0 |
| food per working adult at the 100-person snapshot | 0.742 [0.51-1.11] | 0.836 [0.84-0.84] | 0.683 [0.57-1.03] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |
| reached 100 people (1 = yes) | 0.0 [0-1] | 0.0 [0-1] | 0.0 [0-1] | 0/5/13 p=0.062 | 4/0/14 p=0.125 |
| deaths (5y, people) | 7.0 [0-39] | 3.0 [0-34] | 8.0 [0-32] | 4/10/4 p=0.18 | 9/3/6 p=0.146 |
|   hunger deaths | 3.0 [0-28] | 2.0 [0-31] | 2.5 [0-24] | 5/8/5 p=0.581 | 6/5/7 p=1.0 |
|   cold deaths | 1.5 [0-28] | 0.0 [0-7] | 1.5 [0-18] | 3/9/6 p=0.146 | 8/2/8 p=0.109 |
| departures (5y, people) | 18.5 [5-80] | 18.5 [0-70] | 19.0 [4-67] | 7/10/1 p=0.629 | 6/9/3 p=0.607 |
|   hunger departures | 18.0 [2-71] | 18.5 [0-61] | 12.0 [0-64] | 9/8/1 p=1.0 | 4/10/4 p=0.18 |
|   cold departures | 0.0 [0-14] | 0.0 [0-9] | 0.0 [0-13] | 3/6/9 p=0.508 | 7/1/10 p=0.07 |
|   overwork departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/18 p=1 | 0/0/18 p=1 |
|   no_hardship departures | 0.0 [0-4] | 0.0 [0-0] | 0.0 [0-4] | 0/1/17 p=1.0 | 2/0/16 p=0.5 |
| cold family-days (5y) | 2088.0 [104-11633] | 272.5 [0-4640] | 2037.5 [5-9551] | 4/14/0 p=0.031 | 13/3/2 p=0.021 |
| hungry (short) family-days (5y) | 2029.5 [494-9871] | 1124.0 [0-9250] | 1478.0 [287-9178] | 9/9/0 p=1.0 | 8/8/2 p=1.0 |
| water short family-days (end) | - | 0.0 [0-19860] | 19.0 [0-200] | 0/0/0 p=1 | 6/3/9 p=0.508 |
| first well day | - | - | 40.0 [32-51] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0.0 [0-0] | 0.0 [0-0] | 1.0 [0-2] | 0/0/18 p=1 | 16/0/2 p=0.0 |
| cost ms/day at 100 people | 63.71 [41.68-140.47] | 96.26 [96.26-96.26] | 84.81 [72.23-111.46] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |

## Arrivals 0 (9 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 23 [5-31] | 10 [2-24] | 14 [10-28] | 0/8/1 p=0.008 | 7/0/2 p=0.016 |
| people year 2 | 30 [0-49] | 2 [0-32] | 19 [0-42] | 1/8/0 p=0.039 | 7/0/2 p=0.016 |
| people year 3 | 41 [0-70] | 0 [0-49] | 27 [0-54] | 0/8/1 p=0.008 | 7/0/2 p=0.016 |
| people year 4 | 43 [0-102] | 0 [0-64] | 37 [0-84] | 0/8/1 p=0.008 | 6/0/3 p=0.031 |
| people year 5 | 44 [0-95] | 0 [0-81] | 51 [0-91] | 0/8/1 p=0.008 | 6/0/3 p=0.031 |
| peak people | 54 [5-102] | 10 [2-81] | 51 [10-91] | 0/9/0 p=0.004 | 7/0/2 p=0.016 |
| food per working adult (90d, mean yrs 3-5) | 0.582 [0.51-0.83] | 0.787 [0.7-0.87] | 0.742 [0.35-0.92] | 2/1/0 p=1.0 | 2/0/1 p=0.5 |
| food per working adult at the 100-person snapshot | 0.533 [0.51-0.56] | - | - | 0/0/0 p=1 | 0/0/0 p=1 |
| reached 100 people (1 = yes) | 0 [0-1] | 0 [0-0] | 0 [0-0] | 0/2/7 p=0.5 | 0/0/9 p=1 |
| deaths (5y, people) | 3 [0-21] | 2 [0-7] | 3 [0-12] | 2/4/3 p=0.688 | 4/1/4 p=0.375 |
|   hunger deaths | 2 [0-8] | 1 [0-3] | 1 [0-5] | 1/3/5 p=0.625 | 3/1/5 p=0.625 |
|   cold deaths | 0 [0-6] | 0 [0-1] | 0 [0-2] | 1/2/6 p=1.0 | 2/1/6 p=1.0 |
| departures (5y, people) | 14 [5-34] | 17 [6-21] | 12 [4-31] | 4/4/1 p=1.0 | 1/6/2 p=0.125 |
|   hunger departures | 10 [4-34] | 16 [6-19] | 11 [0-29] | 6/2/1 p=0.289 | 1/5/3 p=0.219 |
|   cold departures | 0 [0-14] | 0 [0-2] | 0 [0-0] | 1/2/6 p=1.0 | 0/1/8 p=1.0 |
|   overwork departures | 0 [0-0] | 0 [0-0] | 0 [0-0] | 0/0/9 p=1 | 0/0/9 p=1 |
|   no_hardship departures | 0 [0-0] | 0 [0-0] | 0 [0-0] | 0/0/9 p=1 | 0/0/9 p=1 |
| cold family-days (5y) | 1121 [104-3132] | 176 [0-1794] | 300 [5-1230] | 2/7/0 p=0.18 | 6/2/1 p=0.289 |
| hungry (short) family-days (5y) | 970 [494-4574] | 878 [562-1835] | 810 [287-1761] | 6/3/0 p=0.508 | 3/5/1 p=0.727 |
| water short family-days (end) | - | 0 [0-19860] | 38 [0-190] | 0/0/0 p=1 | 4/1/4 p=0.375 |
| first well day | - | - | 37.5 [32-42] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0 [0-0] | 0 [0-0] | 1 [0-1] | 0/0/9 p=1 | 8/0/1 p=0.008 |
| cost ms/day at 100 people | 42.85 [41.68-44.02] | - | - | 0/0/0 p=1 | 0/0/0 p=1 |

## Arrivals 2 (9 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 30 [4-53] | 10 [0-38] | 29 [10-48] | 1/8/0 p=0.039 | 8/0/1 p=0.008 |
| people year 2 | 54 [7-111] | 8 [0-70] | 61 [7-98] | 2/7/0 p=0.18 | 7/0/2 p=0.016 |
| people year 3 | 65 [0-177] | 7 [0-77] | 86 [15-174] | 2/6/1 p=0.289 | 7/1/1 p=0.07 |
| people year 4 | 76 [0-245] | 12 [0-82] | 123 [7-242] | 3/6/0 p=0.508 | 7/1/1 p=0.07 |
| people year 5 | 46 [0-270] | 3 [0-106] | 166 [0-279] | 1/8/0 p=0.039 | 7/1/1 p=0.07 |
| peak people | 76 [14-270] | 15 [0-106] | 166 [24-279] | 2/7/0 p=0.18 | 7/1/1 p=0.07 |
| food per working adult (90d, mean yrs 3-5) | 0.507 [0.36-0.71] | 0.439 [0.29-0.71] | 0.56 [0.4-0.69] | 2/3/0 p=1.0 | 2/3/1 p=1.0 |
| food per working adult at the 100-person snapshot | 0.869 [0.69-1.11] | 0.836 [0.84-0.84] | 0.683 [0.57-1.03] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |
| reached 100 people (1 = yes) | 0 [0-1] | 0 [0-1] | 1 [0-1] | 0/3/6 p=0.25 | 4/0/5 p=0.125 |
| deaths (5y, people) | 16 [2-39] | 5 [0-34] | 13 [7-32] | 2/6/1 p=0.289 | 5/2/2 p=0.453 |
|   hunger deaths | 5 [1-28] | 3 [0-31] | 4 [0-24] | 4/5/0 p=1.0 | 3/4/2 p=1.0 |
|   cold deaths | 4 [0-28] | 0 [0-7] | 6 [0-18] | 2/7/0 p=0.18 | 6/1/2 p=0.125 |
| departures (5y, people) | 25 [10-80] | 26 [0-70] | 33 [11-67] | 3/6/0 p=0.508 | 5/3/1 p=0.727 |
|   hunger departures | 25 [2-71] | 26 [0-61] | 20 [2-64] | 3/6/0 p=0.508 | 3/5/1 p=0.727 |
|   cold departures | 0 [0-9] | 0 [0-9] | 7 [0-13] | 2/4/3 p=0.688 | 7/0/2 p=0.016 |
|   overwork departures | 0 [0-0] | 0 [0-0] | 0 [0-0] | 0/0/9 p=1 | 0/0/9 p=1 |
|   no_hardship departures | 0 [0-4] | 0 [0-0] | 0 [0-4] | 0/1/8 p=1.0 | 2/0/7 p=0.5 |
| cold family-days (5y) | 3689 [144-11633] | 873 [0-4640] | 4691 [2845-9551] | 2/7/0 p=0.18 | 7/1/1 p=0.07 |
| hungry (short) family-days (5y) | 4024 [958-9871] | 1885 [0-9250] | 2773 [1201-9178] | 3/6/0 p=0.508 | 5/3/1 p=0.727 |
| water short family-days (end) | - | 0 [0-2700] | 0 [0-200] | 0/0/0 p=1 | 2/2/5 p=1.0 |
| first well day | - | - | 44.0 [37-51] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0 [0-0] | 0 [0-0] | 1 [0-2] | 0/0/9 p=1 | 8/0/1 p=0.008 |
| cost ms/day at 100 people | 81.0 [58.46-140.47] | 96.26 [96.26-96.26] | 84.81 [72.23-111.46] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |

## Site kind river (6 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 14.5 [4-31] | 10.0 [2-27] | 13.5 [10-29] | 1/5/0 p=0.219 | 4/0/2 p=0.125 |
| people year 2 | 10.5 [0-50] | 19.5 [2-43] | 21.5 [9-72] | 3/3/0 p=1.0 | 4/0/2 p=0.125 |
| people year 3 | 16.5 [0-70] | 28.5 [0-73] | 30.5 [4-73] | 2/3/1 p=1.0 | 3/1/2 p=0.625 |
| people year 4 | 19.0 [0-89] | 31.5 [0-82] | 12.0 [0-123] | 2/3/1 p=1.0 | 2/1/3 p=1.0 |
| people year 5 | 30.5 [0-126] | 11.0 [0-106] | 11.0 [0-166] | 1/4/1 p=0.375 | 2/1/3 p=1.0 |
| peak people | 34.5 [5-126] | 46.0 [2-106] | 48.0 [14-166] | 2/4/0 p=0.688 | 3/1/2 p=0.625 |
| food per working adult (90d, mean yrs 3-5) | 0.568 [0.51-0.83] | 0.708 [0.46-0.87] | 0.592 [0.35-0.92] | 2/2/0 p=1.0 | 1/2/2 p=1.0 |
| food per working adult at the 100-person snapshot | 0.788 [0.79-0.79] | 0.836 [0.84-0.84] | 0.949 [0.95-0.95] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |
| reached 100 people (1 = yes) | 0.0 [0-1] | 0.0 [0-1] | 0.0 [0-1] | 0/0/6 p=1 | 0/0/6 p=1 |
| deaths (5y, people) | 2.5 [0-16] | 4.0 [0-29] | 7.0 [2-16] | 3/2/1 p=1.0 | 2/1/3 p=1.0 |
|   hunger deaths | 2.0 [0-5] | 2.0 [0-22] | 3.0 [0-11] | 2/1/3 p=1.0 | 1/2/3 p=1.0 |
|   cold deaths | 0.0 [0-8] | 0.5 [0-7] | 1.5 [0-12] | 3/1/2 p=0.625 | 2/1/3 p=1.0 |
| departures (5y, people) | 18.0 [10-25] | 18.5 [10-70] | 25.0 [11-67] | 4/1/1 p=0.375 | 2/2/2 p=1.0 |
|   hunger departures | 18.0 [10-25] | 18.5 [10-61] | 24.0 [6-55] | 4/1/1 p=0.375 | 1/2/3 p=1.0 |
|   cold departures | 0.0 [0-4] | 0.0 [0-9] | 0.0 [0-12] | 1/1/4 p=1.0 | 2/0/4 p=0.5 |
|   overwork departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/6 p=1 | 0/0/6 p=1 |
|   no_hardship departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/6 p=1 | 0/0/6 p=1 |
| cold family-days (5y) | 321.0 [104-3340] | 1088.0 [172-4640] | 1937.5 [367-4466] | 4/2/0 p=0.688 | 3/1/2 p=0.625 |
| hungry (short) family-days (5y) | 1005.5 [573-4024] | 1541.0 [858-7650] | 1478.0 [810-5713] | 5/1/0 p=0.219 | 1/3/2 p=0.625 |
| water short family-days (end) | - | 0.0 [0-0] | 0.0 [0-0] | 0/0/0 p=1 | 0/0/6 p=1 |
| first well day | - | - | 42.0 [32-42] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0.0 [0-0] | 0.0 [0-0] | 1.0 [0-1] | 0/0/6 p=1 | 4/0/2 p=0.125 |
| cost ms/day at 100 people | 93.04 [93.04-93.04] | 96.26 [96.26-96.26] | 111.46 [111.46-111.46] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |

## Site kind coastal (4 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 26.5 [25-30] | 9.5 [4-15] | 18.0 [10-24] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| people year 2 | 51.5 [32-76] | 2.5 [0-8] | 40.0 [0-70] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| people year 3 | 63.0 [40-65] | 0.0 [0-7] | 57.0 [0-107] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| people year 4 | 43.5 [42-76] | 0.0 [0-7] | 46.5 [0-176] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| people year 5 | 26.5 [13-44] | 0.0 [0-0] | 50.5 [0-213] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| peak people | 65.0 [43-76] | 9.5 [4-15] | 69.0 [10-213] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
| food per working adult (90d, mean yrs 3-5) | 0.492 [0.36-0.65] | 0.386 [0.39-0.39] | 0.635 [0.47-0.78] | 1/0/0 p=1.0 | 1/0/0 p=1.0 |
| food per working adult at the 100-person snapshot | - | - | 1.028 [1.03-1.03] | 0/0/0 p=1 | 0/0/0 p=1 |
| reached 100 people (1 = yes) | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-1] | 0/0/4 p=1 | 1/0/3 p=1.0 |
| deaths (5y, people) | 16.5 [6-33] | 1.0 [0-3] | 7.5 [1-32] | 0/4/0 p=0.125 | 3/0/1 p=0.25 |
|   hunger deaths | 11.0 [2-28] | 1.0 [0-3] | 4.5 [0-24] | 0/4/0 p=0.125 | 2/0/2 p=0.5 |
|   cold deaths | 4.0 [0-6] | 0.0 [0-0] | 0.0 [0-8] | 0/3/1 p=0.25 | 1/0/3 p=1.0 |
| departures (5y, people) | 50.0 [19-80] | 21.0 [9-27] | 22.0 [9-64] | 0/4/0 p=0.125 | 2/1/1 p=1.0 |
|   hunger departures | 47.5 [5-71] | 21.0 [9-27] | 15.5 [9-64] | 1/3/0 p=0.625 | 1/2/1 p=1.0 |
|   cold departures | 7.0 [0-14] | 0.0 [0-0] | 0.0 [0-9] | 0/3/1 p=0.25 | 1/0/3 p=1.0 |
|   overwork departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/4 p=1 | 0/0/4 p=1 |
|   no_hardship departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-4] | 0/0/4 p=1 | 1/0/3 p=1.0 |
| cold family-days (5y) | 3996.0 [147-5496] | 184.5 [55-295] | 2754.5 [24-5827] | 0/4/0 p=0.125 | 3/1/0 p=0.625 |
| hungry (short) family-days (5y) | 6100.5 [970-9871] | 942.5 [649-1906] | 2089.0 [375-9178] | 0/4/0 p=0.125 | 2/2/0 p=1.0 |
| water short family-days (end) | - | 0.0 [0-0] | 0.0 [0-84] | 0/0/0 p=1 | 1/0/3 p=1.0 |
| first well day | - | - | 44.0 [34-51] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0.0 [0-0] | 0.0 [0-0] | 1.0 [1-1] | 0/0/4 p=1 | 4/0/0 p=0.125 |
| cost ms/day at 100 people | - | - | 72.23 [72.23-72.23] | 0/0/0 p=1 | 0/0/0 p=1 |

## Site kind dry (8 triples)

| measure | off | water | wells | water vs off (more/less/tie) | wells vs water (more/less/tie) |
|---|---|---|---|---|---|
| people year 1 | 29.5 [16-53] | 9.0 [0-38] | 28.5 [16-48] | 0/7/1 p=0.016 | 8/0/0 p=0.008 |
| people year 2 | 42.0 [19-111] | 7.5 [0-70] | 40.0 [7-98] | 0/8/0 p=0.008 | 7/0/1 p=0.016 |
| people year 3 | 68.0 [7-177] | 0.0 [0-77] | 52.0 [13-174] | 0/7/1 p=0.016 | 8/0/0 p=0.008 |
| people year 4 | 99.0 [11-245] | 0.0 [0-64] | 81.0 [8-242] | 1/7/0 p=0.07 | 8/0/0 p=0.008 |
| people year 5 | 71.0 [18-270] | 0.0 [0-81] | 89.0 [6-279] | 0/8/0 p=0.008 | 8/0/0 p=0.008 |
| peak people | 99.0 [28-270] | 11.5 [0-81] | 89.0 [19-279] | 0/8/0 p=0.008 | 8/0/0 p=0.008 |
| food per working adult (90d, mean yrs 3-5) | 0.528 [0.46-0.73] | 0.417 [0.29-0.7] | 0.593 [0.4-0.86] | 1/2/0 p=1.0 | 2/1/0 p=1.0 |
| food per working adult at the 100-person snapshot | 0.695 [0.51-1.11] | - | 0.652 [0.57-0.68] | 0/0/0 p=1 | 0/0/0 p=1 |
| reached 100 people (1 = yes) | 1.0 [0-1] | 0.0 [0-0] | 0.0 [0-1] | 0/5/3 p=0.062 | 3/0/5 p=0.25 |
| deaths (5y, people) | 9.5 [0-39] | 3.5 [0-34] | 9.0 [0-21] | 1/4/3 p=0.375 | 4/2/2 p=0.688 |
|   hunger deaths | 4.0 [0-9] | 3.0 [0-31] | 1.5 [0-5] | 3/3/2 p=1.0 | 3/3/2 p=1.0 |
|   cold deaths | 2.5 [0-28] | 0.5 [0-3] | 2.5 [0-18] | 0/5/3 p=0.062 | 5/1/2 p=0.219 |
| departures (5y, people) | 13.0 [5-36] | 18.5 [0-60] | 15.5 [4-50] | 3/5/0 p=0.727 | 2/6/0 p=0.289 |
|   hunger departures | 4.5 [2-36] | 18.0 [0-57] | 6.0 [0-43] | 4/4/0 p=1.0 | 2/6/0 p=0.289 |
|   cold departures | 0.0 [0-7] | 0.0 [0-3] | 1.5 [0-13] | 2/2/4 p=1.0 | 4/1/3 p=0.375 |
|   overwork departures | 0.0 [0-0] | 0.0 [0-0] | 0.0 [0-0] | 0/0/8 p=1 | 0/0/8 p=1 |
|   no_hardship departures | 0.0 [0-4] | 0.0 [0-0] | 0.0 [0-3] | 0/1/7 p=1.0 | 1/0/7 p=1.0 |
| cold family-days (5y) | 2493.0 [199-11633] | 353.5 [0-2292] | 2086.0 [5-9551] | 0/8/0 p=0.008 | 7/1/0 p=0.07 |
| hungry (short) family-days (5y) | 2029.5 [494-6375] | 1045.5 [0-9250] | 1513.0 [287-4429] | 4/4/0 p=1.0 | 5/3/0 p=0.727 |
| water short family-days (end) | - | 0.0 [0-19860] | 117.0 [38-200] | 0/0/0 p=1 | 5/3/0 p=0.727 |
| first well day | - | - | 38.0 [32-50] | 0/0/0 p=1 | 0/0/0 p=1 |
| wells at end | 0.0 [0-0] | 0.0 [0-0] | 1.0 [1-2] | 0/0/8 p=1 | 8/0/0 p=0.008 |
| cost ms/day at 100 people | 58.46 [41.68-140.47] | - | 84.81 [78.72-100.41] | 0/0/0 p=1 | 0/0/0 p=1 |

## Water readings at the snapshots (median of runs that reached it; arms water / wells)

| at | arm | n reached | kept-route share median | game share median | game p90 | game at cap share | no drinking water (families) | distance median tiles |
|---|---|---|---|---|---|---|---|---|
| 20 | off river | 4 | 0.081 | None | None | None | 0.0 | 18.4 |
| 20 | off coastal | 4 | 0.0 | None | None | None | 6.0 | 0.0 |
| 20 | off dry | 8 | 0.0 | None | None | None | 6.0 | 0.0 |
| 20 | off all | 16 | 0.0 | None | None | None | 6.0 | 0.0 |
| 20 | water river | 4 | 0.084 | 0.071 | 0.087 | 0.0 | 0.0 | 17.7 |
| 20 | water coastal | 2 | 0.0 | 0.25 | 0.25 | 1.0 | 6.0 | 0.0 |
| 20 | water dry | 4 | 0.0 | 0.25 | 0.25 | 0.928 | 6.0 | 0.0 |
| 20 | water all | 10 | 0.0 | 0.25 | 0.25 | 0.818 | 6.0 | 0.0 |
| 20 | wells river | 4 | 0.015 | 0.014 | 0.018 | 0.0 | 0.0 | 2.7 |
| 20 | wells coastal | 3 | 0.0 | 0.25 | 0.25 | 1.0 | 6 | 0.0 |
| 20 | wells dry | 7 | 0.027 | 0.024 | 0.046 | 0.0 | 0 | 7.0 |
| 20 | wells all | 14 | 0.015 | 0.024 | 0.041 | 0.0 | 0.0 | 2.7 |
| 40 | off river | 3 | 0.114 | None | None | None | 0 | 18.4 |
| 40 | off coastal | 4 | 0.0 | None | None | None | 12.0 | 0.0 |
| 40 | off dry | 6 | 0.0 | None | None | None | 11.5 | 0.0 |
| 40 | off all | 13 | 0.0 | None | None | None | 11 | 0.0 |
| 40 | water river | 3 | 0.113 | 0.106 | 0.14 | 0.0 | 0 | 18.4 |
| 40 | water dry | 2 | 0.0 | 0.25 | 0.25 | 0.959 | 12.5 | 0.0 |
| 40 | water all | 5 | 0.095 | 0.112 | 0.149 | 0.0 | 0 | 18.4 |
| 40 | wells river | 3 | 0.015 | 0.014 | 0.023 | 0.0 | 0 | 2.2 |
| 40 | wells coastal | 3 | 0.017 | 0.015 | 0.02 | 0.0 | 0 | 2.2 |
| 40 | wells dry | 6 | 0.029 | 0.022 | 0.046 | 0.0 | 0.0 | 6.2 |
| 40 | wells all | 12 | 0.018 | 0.017 | 0.029 | 0.0 | 0.0 | 2.5 |
| 100 | off river | 1 | 0.074 | None | None | None | 0 | 18.4 |
| 100 | off dry | 5 | 0.0 | None | None | None | 29 | 0.0 |
| 100 | off all | 6 | 0.0 | None | None | None | 28.5 | 0.0 |
| 100 | water river | 1 | 0.086 | 0.067 | 0.11 | 0.0 | 0 | 17.8 |
| 100 | water all | 1 | 0.086 | 0.067 | 0.11 | 0.0 | 0 | 17.8 |
| 100 | wells river | 1 | 0.024 | 0.021 | 0.039 | 0.0 | 0 | 4.0 |
| 100 | wells coastal | 1 | 0.029 | 0.029 | 0.045 | 0.0 | 0 | 4.0 |
| 100 | wells dry | 3 | 0.033 | 0.03 | 0.063 | 0.0 | 0 | 6.1 |
| 100 | wells all | 5 | 0.032 | 0.029 | 0.051 | 0.0 | 0 | 4.1 |

## Per-site end people, first well day, share at 100 (water / wells)

| site | kind | arr | off end (peak, day) | water end (peak, day) | wells end (peak, day) | first well day | share med @100 water/wells | at cap @100 water/wells | food/adult @100 off/water/wells |
|---|---|---|---|---|---|---|---|---|---|
| balanced_0 | dry | 0 | 35 (35, d1799) | 0 (9, d1079E) | 6 (19, d1799) | 38 | None/None | None/None | None/None/None |
| balanced_1 | dry | 0 | 95 (96, d1799) | 81 (81, d1799) | 91 (91, d1799) | 32 | None/None | None/None | 0.505/None/None |
| balanced_3 | coastal | 0 | 26 (43, d1799) | 0 (4, d479E) | 51 (51, d1799) | 42 | None/None | None/None | None/None/None |
| fertile_valley_0 | river | 0 | 15 (23, d1799) | 7 (14, d1799) | 7 (14, d1799) | None | None/None | None/None | None/None/None |
| fertile_valley_1 | river | 0 | 72 (72, d1799) | 68 (68, d1799) | 83 (83, d1799) | 32 | None/None | None/None | None/None/None |
| forested_0 | dry | 0 | 54 (54, d1799) | 0 (13, d599E) | 76 (76, d1799) | 38 | None/None | None/None | None/None/None |
| forested_1 | coastal | 0 | 44 (64, d1799) | 0 (10, d479E) | 0 (10, d599E) | 34 | None/None | None/None | None/None/None |
| forested_2 | dry | 0 | 57 (102, d1799) | 0 (4, d389E) | 87 (87, d1799) | 37 | None/None | None/None | 0.561/None/None |
| rocky_highland_1 | river | 0 | 0 (5, d509E) | 0 (2, d749E) | 0 (14, d1439E) | 42 | None/None | None/None | None/None/None |
| balanced_0 | dry | 2 | 18 (28, d1799) | 9 (12, d1799) | 17 (31, d1799) | 46 | None/None | None/None | None/None/None |
| balanced_1 | dry | 2 | 270 (270, d1799) | 3 (77, d1799) | 279 (279, d1799) | 50 | None/0.049 | None/0.0 | 1.106/None/0.652 |
| balanced_3 | coastal | 2 | 13 (66, d1799) | 0 (9, d779E) | 50 (87, d1799) | 46 | None/None | None/None | None/None/None |
| fertile_valley_0 | river | 2 | 0 (14, d929E) | 15 (24, d1799) | 15 (24, d1799) | None | None/None | None/None | None/None/None |
| fertile_valley_1 | river | 2 | 126 (126, d1799) | 106 (106, d1799) | 166 (166, d1799) | 42 | 0.086/0.024 | 0.0/0.0 | 0.788/0.836/0.949 |
| forested_0 | dry | 2 | 85 (102, d1799) | 0 (11, d809E) | 220 (220, d1799) | 38 | None/0.033 | None/0.0 | 0.95/None/0.683 |
| forested_1 | coastal | 2 | 27 (76, d1799) | 0 (15, d1589E) | 213 (213, d1799) | 51 | None/0.029 | None/0.0 | None/None/1.028 |
| forested_2 | dry | 2 | 264 (264, d1799) | 0 (0, d299E) | 182 (182, d1799) | 37 | None/0.032 | None/0.0 | 0.695/None/0.569 |
| rocky_highland_1 | river | 2 | 46 (46, d1799) | 7 (73, d1799) | 0 (72, d1559E) | 42 | None/None | None/None | None/None/None |

﻿## Wells vs off (does a well restore the off town?)

| kind | n | people y1 off/wells | people y3 off/wells | people y5 off/wells | peak off/wells | wells vs off peak (more/less/tie) | deaths off/wells | cold fam-days off/wells |
|---|---|---|---|---|---|---|---|---|
| river | 6 | 14.5/13.5 | 16.5/30.5 | 30.5/11.0 | 34.5/48.0 | 5/1/0 p=0.219 | 2.5/7.0 | 321.0/1937.5 |
| coastal | 4 | 26.5/18.0 | 63.0/57.0 | 26.5/50.5 | 65.0/69.0 | 3/1/0 p=0.625 | 16.5/7.5 | 3996.0/2754.5 |
| dry | 8 | 29.5/28.5 | 68.0/52.0 | 71.0/89.0 | 99.0/89.0 | 4/4/0 p=1.0 | 9.5/9.0 | 2493.0/2086.0 |
| all | 18 | 25.0/23.0 | 52.0/44.5 | 45.0/63.5 | 65.0/79.5 | 12/6/0 p=0.238 | 7.0/8.0 | 2088.0/2037.5 |

## Survival (town not emptied by day 1800) by arm and kind

| kind | off alive | water alive | wells alive |
|---|---|---|---|
| river | 4/6 | 5/6 | 4/6 |
| coastal | 4/4 | 0/4 | 3/4 |
| dry | 8/8 | 3/8 | 8/8 |

## Per-site first well day and well count, wells arm (arr, site: day, wells, water-short family-days, year-1 people off/water/wells)

- a0 balanced_0 (dry): first well day 38, wells 1, short-water days wells 38 / water 0; year1 19/5/17; water arm emptied day 1079
- a0 balanced_1 (dry): first well day 32, wells 1, short-water days wells 160 / water 19860; year1 24/24/28; water arm emptied day -
- a0 balanced_3 (coastal): first well day 42, wells 1, short-water days wells 84 / water 0; year1 25/4/13; water arm emptied day 479
- a0 fertile_valley_0 (river): first well day None, wells 0, short-water days wells 0 / water 0; year1 23/14/14; water arm emptied day -
- a0 fertile_valley_1 (river): first well day 32, wells 1, short-water days wells 0 / water 0; year1 15/10/13; water arm emptied day -
- a0 forested_0 (dry): first well day 38, wells 1, short-water days wells 190 / water 0; year1 16/13/16; water arm emptied day 599
- a0 forested_1 (coastal): first well day 34, wells 1, short-water days wells 0 / water 0; year1 28/10/10; water arm emptied day 479
- a0 forested_2 (dry): first well day 37, wells 1, short-water days wells 74 / water 0; year1 31/4/23; water arm emptied day 389
- a0 rocky_highland_1 (river): first well day 42, wells 1, short-water days wells 0 / water 0; year1 5/2/12; water arm emptied day 749
- a2 balanced_0 (dry): first well day 46, wells 1, short-water days wells 46 / water 2700; year1 28/7/31; water arm emptied day -
- a2 balanced_1 (dry): first well day 50, wells 2, short-water days wells 200 / water 1170; year1 53/38/48; water arm emptied day -
- a2 balanced_3 (coastal): first well day 46, wells 1, short-water days wells 0 / water 0; year1 25/9/23; water arm emptied day 779
- a2 fertile_valley_0 (river): first well day None, wells 0, short-water days wells 0 / water 0; year1 14/10/10; water arm emptied day -
- a2 fertile_valley_1 (river): first well day 42, wells 1, short-water days wells 0 / water 0; year1 31/27/29; water arm emptied day -
- a2 forested_0 (dry): first well day 38, wells 1, short-water days wells 190 / water 0; year1 31/11/29; water arm emptied day 809
- a2 forested_1 (coastal): first well day 51, wells 1, short-water days wells 0 / water 0; year1 30/15/24; water arm emptied day 1589
- a2 forested_2 (dry): first well day 37, wells 2, short-water days wells 74 / water 0; year1 32/0/29; water arm emptied day 299
- a2 rocky_highland_1 (river): first well day 42, wells 1, short-water days wells 0 / water 0; year1 4/5/28; water arm emptied day -
