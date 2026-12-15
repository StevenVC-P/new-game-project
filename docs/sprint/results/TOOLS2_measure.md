# TOOLS2 measure (TM1): do growing towns keep tools and food when goods reach the work that needs them?

Run 2026-11-28 by the sim-scientist from worktree `ngg-s-runs` at 2f5e68c (sprint base with TOOLS2 merged). Harness `tests/sim/growth_pressure_check.gd`, `--years=6 --yearly --targets=20,100,500`, one town per run (`--starts=1 --from=k`), environments balanced, forested, fertile_valley, starts 0-3. Arms: OFF (no meta), ON (`upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer`), ONTOOLS (`upkeep_tools_reach,vacant_not_producer`). Boom = `--arrivals=4` (OFF, ON, ONTOOLS); natural = `--arrivals=0` (OFF, ON). 60 runs; design fixed before running; nothing tuned or rerun. Raw logs, runner and digest: `test-logs/tm/` in the worktree (`digest.py`, full tables in `digest_out.md`, reproduced below).

## Headline

- Boom, 12 paired towns. Median people at year 6: OFF 6.5, ON 25.5, ONTOOLS 27 (year 4: 33 / 46 / 63; peak: 81.5 / 101 / 104). Sign test ON vs OFF: year 6 better 7, worse 1, tied 1, p=0.07; peak better 7, worse 1, tied 4, p=0.07. ONTOOLS vs OFF: year 6 6/1/1 p=0.125; peak 5/2/5 p=0.45. None reaches p<0.05: a leaning, not proof.
- Natural, 12 pairs. Median people at year 6: OFF 29.5, ON 50.5; peak 38 / 51. Sign test year 6: 7/2/3 p=0.18; peak 5/2/5 p=0.45. Noise. Two natural towns (forested_2, forested_3) are identical OFF vs ON: the metas never fired there.
- Tools per working adult at year 6 (boom, median): OFF 0.08, ON 0.27, ONTOOLS 0.22. A toolmaker is still working at year 6 in 4/12 OFF towns, 7/12 ON, 5/12 ONTOOLS (natural: 8/12 vs 10/12). Food ratio at year 6 barely moves (0.54 / 0.58 / 0.57; natural 0.84 / 0.85). Proper workplaces worked by hand: no clear change (median 3 / 3 / 2 boom, 0 / 0 natural).
- Where the fix helps most: boom towns that otherwise collapse. balanced_0 ends at 2 people OFF against 57 ON (40 ONTOOLS); fertile_valley_3 0 vs 9; forested_3 0 vs 10; forested_1 3 vs 6. Towns that were already doing well are unchanged or slightly mixed.
- Market-inputs fix (ON vs ONTOOLS): adds nothing detectable. Peak median 101 vs 104, year 6 median 25.5 vs 27; towns are identical or near identical in most cells. Not worth its own switch on this evidence.

## First binding limit

Unchanged by the fixes. Boom: `arrivals_food_shortage` first in 9 of the 12 towns in every arm (the rest `arrivals_food_production_too_low`, plus runs with no LIMIT line because they timed out or never bound). Natural: `arrivals_no_empty_house` first in 8 of 12 towns in both arms, then food shortage. With the fixes on, the first bind is still food, and tool shortage is not what binds first. The fixes delay collapse more than they remove the food limit.

## Reaching 100 and 500

No town reaches 500 in any arm. The largest peak is 328 (forested_2 start 2, seed 2487541759, ON, boom, year 6, not yet at 500). No natural town reaches 100.
Boom towns reaching 100 (SNAP at 100, seed, day, same towns in each arm unless noted): OFF 5, ON 6, ONTOOLS 6.
- balanced_1 seed 190248778: OFF day 779; ON and ONTOOLS day 989 (later with the fix).
- balanced_3 seed 2289068894: day 599 in all arms.
- fertile_valley_1 seed 1763305896: day 629 in all arms.
- fertile_valley_2 seed 1107006684: OFF and ONTOOLS day 1649; ON day 1679.
- forested_2 seed 2487541759: OFF and ONTOOLS day 1289; ON day 1529 (later).
- forested_0 seed 46146651: ON day 839, ONTOOLS day 869, OFF never (peak 75). The one new town to reach 100.
In 3 of the 5 towns where both arms reach 100, the fix reaches it equal or later, not earlier.

## Costs and caveats, stated plainly

- 8 boom runs hit the 3600 s timeout (they were big, slow towns): OFF fertile_valley_1 and forested_2; ON fertile_valley_1 and forested_0; ONTOOLS balanced_1, fertile_valley_1, forested_0, forested_2. They are cut at year 3-5, so their year-6 values are missing and they drop out of the year-6 sign tests; their peaks are lower bounds. This removes the largest towns from the year-6 comparison, and two of the best ON results (forested_0, fertile_valley_1) are among them.
- 4 natural runs logged one `SCRIPT ERROR` each at `household_economy.gd:220` (`'type'` on a Nil), in OFF and ON alike (fertile_valley_1, forested_2), so it is pre-existing and not caused by the metas. It did not stop the runs. Needs an owner.
- A boom is a stressor: in all arms many towns grow past 100 and then shrink or empty (for example balanced_2 empties in all three arms). Year-6 people therefore measure collapse as much as growth.
- Departures per 100 are the last year's value from the END line, so a collapsed town reads as very large; use the per-town table, not a median.
- Mean ms per day is not comparable: the same size reads from 30 to 3000 ms depending on machine load (other work shared the slots). Not reported.
- Determinism was checked only in the smoke run (balanced_0, forested_0, 1 year, ON: repeats identical). No determinism check on the batch.
- One seed per cell, 12 towns per arm; years 2, 4, 6 from yearly lines. No tuning was done.

## Full digest (generated by `test-logs/tm/digest.py`)


## Arrivals=4 (boom)

### Per town

| town | arm | y2 | y4 | y6 | peak | reach100 (day) | food y2/y4/y6 | tools/adult y2/y4/y6 | by hand y6 | toolmakers y6 | depart/100 last yr | first limit | ms/day @20 | @100 | crash |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| balanced_0 | OFF | 47 | 25 | 2 | 47 | no | 0.817/0.561/0.746 | 0.23/0.0/0.0 | 0 | 0 | 650.0 | arrivals_food_shortage@449 | 147.0 | - |  |
| balanced_0 | ON | 44 | 38 | 57 | 57 | no | 0.84/0.813/0.578 | 1.13/1.7/1.54 | 5 | 1 | 0.0 | arrivals_food_shortage@479 | 144.0 | - |  |
| balanced_0 | ONTOOLS | 44 | 50 | 40 | 50 | no | 0.84/0.695/0.778 | 1.06/1.77/1.8 | 3 | 1 | 30.0 | arrivals_food_shortage@479 | 132.0 | - |  |
| balanced_1 | OFF | 92 | 170 | 54 | 196 | yes d779 | 0.806/0.29/0.539 | 2.1/1.15/0.68 | 24 | 1 | 27.78 | arrivals_food_shortage@1409 | 36.0 | 317.0 |  |
| balanced_1 | ON | 81 | 161 | 198 | 198 | yes d989 | 0.772/0.827/0.648 | 1.54/0.8/0.27 | 20 | 2 | 0.0 | arrivals_food_shortage@839 | 36.0 | 545.0 |  |
| balanced_1 | ONTOOLS | 81 | 161 | None | 161 | yes d989 | 0.772/0.827/- | 1.54/0.8/- | - | - | - | arrivals_food_shortage@839 | 34.0 | 497.0 | CRASH |
| balanced_2 | OFF | 62 | 0 | 0 | 62 | no | 0.382/0.517/- | 0.67/0.0/- | - | - | 1400.0 | arrivals_food_shortage@839 | 1002.0 | - |  |
| balanced_2 | ON | 62 | 0 | 0 | 62 | no | 0.428/0.288/- | 0.51/0.0/- | - | - | 1300.0 | arrivals_food_shortage@839 | 2180.0 | - |  |
| balanced_2 | ONTOOLS | 62 | 0 | 0 | 62 | no | 0.428/-/- | 0.51/-/- | - | - | 2100.0 | arrivals_food_shortage@839 | 1018.0 | - |  |
| balanced_3 | OFF | 137 | 33 | 10 | 137 | yes d599 | 0.61/0.688/0.451 | 1.0/0.93/0.0 | 1 | 0 | 130.0 | arrivals_food_shortage@989 | 1834.0 | 637.0 |  |
| balanced_3 | ON | 137 | 63 | 8 | 137 | yes d599 | 0.604/0.741/0.441 | 0.86/0.6/0.43 | 1 | 1 | 187.5 | arrivals_food_shortage@989 | 1793.0 | 647.0 |  |
| balanced_3 | ONTOOLS | 137 | 63 | 8 | 137 | yes d599 | 0.604/0.741/0.441 | 0.86/0.6/0.43 | 1 | 1 | 187.5 | arrivals_food_shortage@989 | 1737.0 | 800.0 |  |
| fertile_valley_0 | OFF | 18 | 20 | 34 | 34 | no | 0.64/0.715/0.497 | 0.0/0.0/0.08 | 3 | 2 | 26.47 | none | 77.0 | - |  |
| fertile_valley_0 | ON | 11 | 28 | 41 | 49 | no | 0.704/0.706/0.369 | 0.0/0.0/0.07 | 7 | 2 | 43.9 | arrivals_food_shortage@1469 | 36.0 | - |  |
| fertile_valley_0 | ONTOOLS | 11 | 28 | 41 | 49 | no | 0.704/0.706/0.369 | 0.0/0.0/0.07 | 7 | 2 | 43.9 | arrivals_food_shortage@1469 | 36.0 | - |  |
| fertile_valley_1 | OFF | 124 | None | None | 223 | yes d629 | 0.915/-/- | 4.45/-/- | - | - | - | n/a | 40.0 | 810.0 | CRASH |
| fertile_valley_1 | ON | 124 | None | None | 223 | yes d629 | 0.915/-/- | 4.45/-/- | - | - | - | n/a | 67.0 | 838.0 | CRASH |
| fertile_valley_1 | ONTOOLS | 124 | None | None | 223 | yes d629 | 0.915/-/- | 4.45/-/- | - | - | - | n/a | 54.0 | 689.0 | CRASH |
| fertile_valley_2 | OFF | 37 | 89 | 59 | 106 | yes d1649 | 0.719/0.779/0.609 | 7.5/6.31/2.53 | 16 | 1 | 40.68 | arrivals_food_production_too_low@359 | 1830.0 | 506.0 |  |
| fertile_valley_2 | ON | 37 | 89 | 63 | 109 | yes d1679 | 0.719/0.779/0.296 | 7.5/6.31/2.43 | 17 | 2 | 41.27 | arrivals_food_production_too_low@359 | 1779.0 | 380.0 |  |
| fertile_valley_2 | ONTOOLS | 37 | 89 | 74 | 115 | yes d1649 | 0.719/0.779/0.545 | 7.5/6.31/1.96 | 17 | 2 | 32.43 | arrivals_food_production_too_low@359 | 1757.0 | 523.0 |  |
| fertile_valley_3 | OFF | 69 | 21 | 0 | 69 | no | 0.835/0.473/- | 0.15/0.0/- | - | - | 2200.0 | arrivals_food_shortage@509 | 2238.0 | - |  |
| fertile_valley_3 | ON | 45 | 26 | 9 | 48 | no | 0.617/0.476/0.856 | 0.16/1.83/0.12 | 0 | 1 | 0.0 | arrivals_food_shortage@869 | 2241.0 | - |  |
| fertile_valley_3 | ONTOOLS | 45 | 36 | 24 | 48 | no | 0.617/0.462/0.614 | 0.16/1.14/0.0 | 2 | 0 | 25.0 | arrivals_food_shortage@869 | 3355.0 | - |  |
| forested_0 | OFF | 43 | 59 | 69 | 75 | no | 0.857/0.31/0.402 | 3.07/3.52/0.43 | 19 | 2 | 0.0 | arrivals_food_shortage@479 | 129.0 | - |  |
| forested_0 | ON | 87 | 214 | None | 214 | yes d839 | 0.85/0.394/- | 4.76/2.49/- | - | - | - | arrivals_food_production_too_low@1319 | 18.0 | 581.0 | CRASH |
| forested_0 | ONTOOLS | 87 | 216 | None | 216 | yes d869 | 0.839/0.416/- | 4.66/2.25/- | - | - | - | arrivals_food_production_too_low@1349 | 21.0 | 773.0 | CRASH |
| forested_1 | OFF | 88 | 35 | 3 | 88 | no | 0.619/0.605/0.621 | 1.15/1.0/0.0 | 1 | 0 | 200.0 | arrivals_food_shortage@239 | 30.0 | - |  |
| forested_1 | ON | 93 | 46 | 6 | 93 | no | 0.653/0.865/0.878 | 1.03/1.32/0.0 | 3 | 0 | 166.67 | arrivals_food_shortage@239 | 59.0 | - |  |
| forested_1 | ONTOOLS | 93 | 73 | 30 | 93 | no | 0.652/0.689/0.57 | 1.02/0.68/0.0 | 2 | 0 | 103.33 | arrivals_food_shortage@239 | 28.0 | - |  |
| forested_2 | OFF | 39 | 144 | None | 263 | yes d1289 | 0.782/0.747/- | 11.96/7.42/- | - | - | - | arrivals_food_shortage@839 | 1783.0 | 983.0 | CRASH |
| forested_2 | ON | 39 | 83 | 328 | 328 | yes d1529 | 0.761/0.901/0.973 | 11.79/15.53/3.14 | 0 | 2 | 0.0 | arrivals_food_shortage@839 | 1823.0 | 902.0 |  |
| forested_2 | ONTOOLS | 39 | 144 | None | 263 | yes d1289 | 0.782/0.747/- | 11.96/7.42/- | - | - | - | arrivals_food_shortage@839 | 1801.0 | 1039.0 | CRASH |
| forested_3 | OFF | 21 | 0 | 0 | 52 | no | 0.527/-/- | 1.0/-/- | - | - | 1200.0 | arrivals_food_shortage@509 | 1380.0 | - |  |
| forested_3 | ON | 33 | 38 | 10 | 52 | no | 0.44/0.484/0.565 | 0.12/0.69/0.0 | 0 | 0 | 150.0 | arrivals_food_shortage@509 | 1378.0 | - |  |
| forested_3 | ONTOOLS | 33 | 45 | 10 | 52 | no | 0.443/0.535/0.8 | 0.12/0.0/0.22 | 1 | 1 | 110.0 | arrivals_food_shortage@509 | 1373.0 | - |  |

### Medians and paired sign tests (new vs OFF; better = more people)

| arm | n pairs | med y2 | med y4 | med y6 | med peak | towns >=100 | towns >=500 | med food y6 | med tools/adult y6 | med by-hand y6 | towns toolmaker alive y6 | y6 b/w/t p | peak b/w/t p |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| OFF | 12 | 54.5 | 33 | 6.5 | 81.5 | 5 | 0 | 0.54 | 0.08 | 3 | 4/12 | - | - |
| ON | 12 | 53.5 | 46 | 25.5 | 101.0 | 6 | 0 | 0.58 | 0.27 | 3 | 7/12 | 7/1/1 p=0.07 | 7/1/4 p=0.07 |
| ONTOOLS | 12 | 53.5 | 63 | 27.0 | 104.0 | 6 | 0 | 0.57 | 0.22 | 2 | 5/12 | 6/1/1 p=0.125 | 5/2/5 p=0.453 |

### First binding limit (kind counts)

- OFF: {'arrivals_food_shortage': 9, 'none': 1, 'n/a': 1, 'arrivals_food_production_too_low': 1}
- ON: {'arrivals_food_shortage': 9, 'n/a': 1, 'arrivals_food_production_too_low': 2}
- ONTOOLS: {'arrivals_food_shortage': 9, 'n/a': 1, 'arrivals_food_production_too_low': 2}

## Arrivals=0 (natural)

### Per town

| town | arm | y2 | y4 | y6 | peak | reach100 (day) | food y2/y4/y6 | tools/adult y2/y4/y6 | by hand y6 | toolmakers y6 | depart/100 last yr | first limit | ms/day @20 | @100 | crash |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| balanced_0 | OFF | 19 | 23 | 30 | 30 | no | 0.628/0.631/0.824 | 0.0/0.0/16.74 | 0 | 1 | 0.0 | arrivals_no_empty_house@179 | 90.0 | - |  |
| balanced_0 | ON | 19 | 25 | 66 | 66 | no | 0.591/0.791/0.871 | 0.0/0.0/4.97 | 0 | 2 | 4.55 | arrivals_no_empty_house@179 | 74.0 | - |  |
| balanced_1 | OFF | 35 | 54 | 27 | 54 | no | 0.843/0.473/0.885 | 27.05/1.85/0.4 | 3 | 1 | 18.52 | arrivals_no_empty_house@179 | 62.0 | - |  |
| balanced_1 | ON | 35 | 54 | 53 | 54 | no | 0.843/0.598/0.92 | 27.05/2.35/1.44 | 6 | 2 | 28.3 | arrivals_no_empty_house@179 | 72.0 | - |  |
| balanced_2 | OFF | 11 | 15 | 33 | 33 | no | 0.544/0.885/0.859 | 27.29/0.0/12.11 | 0 | 1 | 0.0 | arrivals_food_production_too_low@389 | 2153.0 | - |  |
| balanced_2 | ON | 11 | 9 | 10 | 22 | no | 0.648/0.753/0.742 | 28.57/55.2/84.17 | 0 | 1 | 0.0 | arrivals_food_production_too_low@389 | 2187.0 | - |  |
| balanced_3 | OFF | 32 | 40 | 32 | 43 | no | 1.004/0.443/0.847 | 2.22/1.65/0.28 | 1 | 1 | 0.0 | arrivals_no_empty_house@179 | 1757.0 | - |  |
| balanced_3 | ON | 32 | 39 | 15 | 40 | no | 1.009/0.582/0.485 | 2.44/1.78/0.0 | 3 | 2 | 60.0 | arrivals_no_empty_house@179 | 1810.0 | - |  |
| fertile_valley_0 | OFF | 13 | 17 | 19 | 23 | no | 0.776/0.905/0.698 | 0.2/0.0/0.0 | 1 | 1 | 21.05 | arrivals_no_empty_house@179 | 40.0 | - |  |
| fertile_valley_0 | ON | 13 | 13 | 19 | 23 | no | 0.776/0.765/0.845 | 0.2/0.0/0.0 | 3 | 2 | 0.0 | arrivals_no_empty_house@179 | 46.0 | - |  |
| fertile_valley_1 | OFF | 26 | 50 | 67 | 67 | no | 1.007/0.893/1.105 | 9.06/11.61/31.38 | 0 | 2 | 8.96 | arrivals_no_empty_house@659 | 40.0 | - |  |
| fertile_valley_1 | ON | 27 | 50 | 77 | 77 | no | 0.976/0.91/1.066 | 8.81/11.23/21.18 | 0 | 2 | 7.79 | arrivals_no_empty_house@1019 | 45.0 | - |  |
| fertile_valley_2 | OFF | 14 | 0 | 0 | 22 | no | 0.708/-/- | 0.0/-/- | - | - | 1900.0 | none | 1833.0 | - |  |
| fertile_valley_2 | ON | 21 | 25 | 5 | 25 | no | 0.725/0.636/0.815 | 1.5/21.21/49.0 | 0 | 0 | 0.0 | arrivals_food_shortage@1529 | 1735.0 | - |  |
| fertile_valley_3 | OFF | 13 | 0 | 0 | 22 | no | 1.095/-/- | 0.0/-/- | - | - | 1000.0 | arrivals_no_empty_house@179 | 2242.0 | - |  |
| fertile_valley_3 | ON | 18 | 46 | 70 | 70 | no | 1.354/0.452/0.862 | 2.14/1.12/5.31 | 0 | 2 | 14.29 | arrivals_no_empty_house@179 | 2164.0 | - |  |
| forested_0 | OFF | 21 | 25 | 29 | 29 | no | 0.843/0.897/0.661 | 0.0/9.14/24.22 | 0 | 1 | 0.0 | arrivals_food_shortage@809 | 34.0 | - |  |
| forested_0 | ON | 24 | 29 | 48 | 48 | no | 0.963/0.703/0.662 | 4.93/0.0/0.03 | 4 | 2 | 0.0 | arrivals_food_shortage@809 | 142.0 | - |  |
| forested_1 | OFF | 37 | 14 | 7 | 47 | no | 1.041/0.724/0.831 | 16.25/0.0/0.0 | 2 | 0 | 0.0 | arrivals_no_empty_house@179 | 34.0 | - |  |
| forested_1 | ON | 37 | 28 | 39 | 47 | no | 1.041/0.495/0.998 | 16.25/8.56/4.46 | 1 | 1 | 23.08 | arrivals_no_empty_house@179 | 33.0 | - |  |
| forested_2 | OFF | 42 | 58 | 54 | 58 | no | 0.88/0.846/1.02 | 9.04/12.91/13.26 | 0 | 1 | 14.81 | arrivals_food_shortage@1619 | 1879.0 | - |  |
| forested_2 | ON | 42 | 58 | 54 | 58 | no | 0.88/0.846/1.02 | 9.04/12.91/13.26 | 0 | 1 | 14.81 | arrivals_food_shortage@1619 | 1802.0 | - |  |
| forested_3 | OFF | 24 | 56 | 64 | 64 | no | 0.858/0.82/0.67 | 19.44/19.03/2.94 | 0 | 0 | 0.0 | arrivals_no_empty_house@179 | 1457.0 | - |  |
| forested_3 | ON | 24 | 56 | 64 | 64 | no | 0.858/0.82/0.67 | 19.44/19.03/2.94 | 0 | 0 | 0.0 | arrivals_no_empty_house@179 | 1380.0 | - |  |

### Medians and paired sign tests (new vs OFF; better = more people)

| arm | n pairs | med y2 | med y4 | med y6 | med peak | towns >=100 | towns >=500 | med food y6 | med tools/adult y6 | med by-hand y6 | towns toolmaker alive y6 | y6 b/w/t p | peak b/w/t p |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| OFF | 12 | 22.5 | 24.0 | 29.5 | 38.0 | 0 | 0 | 0.84 | 7.52 | 0.0 | 8/12 | - | - |
| ON | 12 | 24.0 | 34.0 | 50.5 | 51.0 | 0 | 0 | 0.85 | 4.71 | 0.0 | 10/12 | 7/2/3 p=0.18 | 5/2/5 p=0.453 |

### First binding limit (kind counts)

- OFF: {'arrivals_no_empty_house': 8, 'arrivals_food_production_too_low': 1, 'none': 1, 'arrivals_food_shortage': 2}
- ON: {'arrivals_no_empty_house': 8, 'arrivals_food_production_too_low': 1, 'arrivals_food_shortage': 3}

## Invariant / error lines: 12
- ((0, 'fertile_valley', 1), 'OFF', "SCRIPT ERROR: Invalid access to property or key 'type' on a base object of type 'Nil'.")
- ((0, 'fertile_valley', 1), 'ON', "SCRIPT ERROR: Invalid access to property or key 'type' on a base object of type 'Nil'.")
- ((0, 'forested', 2), 'OFF', "SCRIPT ERROR: Invalid access to property or key 'type' on a base object of type 'Nil'.")
- ((0, 'forested', 2), 'ON', "SCRIPT ERROR: Invalid access to property or key 'type' on a base object of type 'Nil'.")
- ((4, 'balanced', 1), 'ONTOOLS', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'fertile_valley', 1), 'OFF', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'fertile_valley', 1), 'ONTOOLS', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'fertile_valley', 1), 'ON', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'forested', 0), 'ONTOOLS', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'forested', 0), 'ON', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'forested', 2), 'OFF', 'TIMEOUT 3600s (run cut short; censored)')
- ((4, 'forested', 2), 'ONTOOLS', 'TIMEOUT 3600s (run cut short; censored)')
