# TM3 - Growth with the full stack of fixes and industries

Harness `tests/sim/growth_pressure_check.gd` at the sprint base `c59a359` (detached worktree `ngg-s-runs`), `--yearly --seasonal --targets=20,100,500`, 6 years, balanced / forested / fertile_valley x starts 0-3, growth stand-in player. 60 runs (36 boom `--arrivals=4`: FIX, WINTER, FULL; 24 natural `--arrivals=0`: FIX, FULL), no timeouts, no script errors, no invariant lines. Arms fixed before running:

- FIX: `upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review`
- WINTER: FIX + `tool_reserve,community_buys_wood,hearths_warm_in_part,fuel_reserve_ahead`
- FULL: WINTER + `ind1_needs,ind1_cloth,ind1_pottery`

Paired sign tests are per town (b/w/t = new higher / lower / tied; two-sided exact). n is 12 towns per comparison, so only large effects can show. Nothing was tuned or rerun. Runner, digest and raw logs: `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\tm3\` (`batch.ps1`, `digest.py`, `digest_out.md`, per-run `.log` / `.result.json`).

## Findings

**WINTER vs FIX (boom).** The winter switches do what they were built for and nothing else.
- Cold family-days over six years: median paired -1,382 per town, 10 of 12 towns lower (p=0.039). Summed 99,000 -> 81,000 (FIX -> WINTER) cold family-days; cold-cause departures 173 -> 63 people; cold deaths 121 -> 101 people (summed counts, not tested).
- People at y2/y4/y6, peak, towns reaching 100 (6 -> 7), food over 365 days, deaths: all noise (p >= 0.1). Median people at y6 25 -> 42.5, but the paired sign test is 6/5 (p=1.0), so not a result.
- Collapse LIMITs are 12 of 12 towns in both arms, dominant cause hunger in 12 of 12 (departure:hunger 10, death:hunger 2). Cold was never the dominant cause. cold_hearths bound in 4 FIX towns and 5 WINTER towns (not reduced as a binding event, though the days of cold fall).
- Winter tools made: median paired -8 per town (4/7, p=0.55), noise; farms worked by hand in winter unchanged (median 0). No sign that tool_reserve costs tools, none that it adds them.
- No town reached 500 people in any arm.

**FULL vs WINTER (boom).** Cloth runs and is used; growth is unchanged within noise.
- Cloth was on in 12 of 12 FULL towns. Weaver families 18, weaver workshops 17, hand looms 13 at end. The cloth chain is real in the towns that grow: forested_s2 (66 homes) 0.61 of homes clothed with 6 weavers; fertile_valley_s2 (81 homes) 0.11 with 6 weavers; forested_s0 (115 homes) 0.035. Median clothed share is 0.0 only because most towns end small or empty. The spread across towns is large, so the median hides it.
- People y2/y4/y6, peak, departures, deaths, food365: all within noise (best p=0.34). Sum of y6 people 982 vs 826 (FULL vs WINTER, +19%), median per-town ratio 1.0; four towns are below 0.95 (balanced_s1 127 -> 84, balanced_s3 49 -> 8, fertile_valley_s0 12 -> 9, forested_s1 42 -> 22) and others above (forested_s0 219 -> 271, fertile_valley_s2 192 -> 261, forested_s2 101 -> 219). By the assignment's "no worse than -5%" rule: pass on the sum and the median, but 4 of 12 towns are worse, so call it unproven rather than safe.
- Two towns (balanced_s0, fertile_valley_s3) are bit-identical between WINTER and FULL: the industries never engaged there.
- Departures by cause, summed: hunger 692 -> 601, cold 63 -> 70, crowding 12 -> 18. Deaths: hunger 478 -> 405, cold 101 -> 80. Collapses 12 -> 11 (forested_s0 no longer collapses). Direction favors FULL, not significant.
- Pottery: potters appear in only 2 of 24 FULL runs (one potter each, fertile_valley_s1 boom and natural). Pottery is effectively untested by this design (see Gaps).

**FULL vs FIX (boom, both stacks).** Departed people -12.5 per town, 11 of 12 towns lower (p=0.006): hunger departures 712 -> 601 and cold departures 173 -> 70. Growth and survival otherwise noise.

**FULL vs FIX (natural).** There is no WINTER arm in the natural design, so FULL bundles winter and industries and cannot be split.
- Cold family-days -810 per town, 11 of 12 lower (p=0.006): total 27,300 -> 12,900. Cold deaths 53 -> 19 people, departures 60 -> 27.
- Growth is worse in direction: people at y6 median paired -15.5 (4/7, p=0.55, noise), peak -10.5; sum of y6 people 560 vs 616 (0.909, worse than -5%), median ratio 0.596. Four FULL natural towns end extinct (balanced_s2, balanced_s3, fertile_valley_s0, forested_s2) against one in FIX (balanced_s3); in FIX the corresponding towns had 15, 16 and 18 people at y6. In every collapse the cause is hunger. None of this clears the 5% survival bar, though the sign test cannot separate it from noise. Towns reaching 100: 2 vs 2 (different towns).
- Cloth in natural FULL is on in 12 of 12 towns; weavers 7, sheds 8. Median clothed share is 0.088 against 0.734 for FIX natural, where the cloth chain is off: the older clothing path clothes more homes than the new one in the small natural towns. This is a cost of FULL, measured by the same reading on both sides.

## Per switch

| switch(es) | call | evidence |
|---|---|---|
| `tool_reserve`, `community_buys_wood`, `hearths_warm_in_part`, `fuel_reserve_ahead` (WINTER) | default on | Cold family-days -1,382 per town (10/12 towns, p=0.039) in boom; no measure worse beyond noise; winter tools made and hand-farmed winter farms unchanged. Does not touch the real wall (hunger is the dominant collapse cause in 12/12 towns both arms), so expect no growth gain. Cannot say which of the four does the work: they were never split. |
| `ind1_cloth` | needs more | Cloth chain runs (18 weaver families, up to 0.6 of homes clothed in big towns), no invariants, boom survival sum +19% vs WINTER. But natural-arm survival is -9% vs FIX (sum), 4 towns extinct vs 1, and clothing share falls from 0.73 to 0.09 against the old path in small towns. The natural arm confounds winter and cloth. Run natural WINTER and natural FULL-minus-pottery to split it before defaulting on. |
| `ind1_needs` | needs more | Never isolated: only present inside FULL. Whatever it did is in the FULL numbers above (noise in boom). |
| `ind1_pottery` | keep off | 2 potters in 24 FULL runs; no pottery, furnishing, kiln-wood or spoilage reading exists in this harness, so there is no evidence it does anything or costs anything. It cannot be defaulted on from this data. |

## Gaps and cautions

- The assignment's pottery measures (pottery made, furnished share, potters, wood burned in kilns, spoilage) are not in `growth_pressure_check.gd` at `c59a359`; only the cloth fields (`cloth` on END/YEAR/SEASON lines) and occupations exist. I did not edit game code. Reported what the harness gives (potter occupation count). A harness change would be needed to measure pottery.
- Natural design has no WINTER arm (as assigned), so natural FULL cannot be separated into winter and industries.
- 12 towns per comparison; most differences in people are inside the sign test's noise. Single-start towns that collapse early (day 149 to 179 with 10-14 people, hunger) are identical across arms and say nothing about the switches.
- Boom y6 medians are very unstable (25 / 42.5 / 29.5) because towns bust at different times; use sums and sign tests, not medians.
- `tools made (winter seasons)` and `farms by hand (winter)` are the SEASON line values for season index 3, summed over the six years.

---

# Appendix: full digest output (`digest.py`)

## Arrivals=4 (boom)

### Per town

| town | arm | y2 | y4 | y6 | peak | reach100 | reach500 | food365 y1..y6 | depart ppl (all yrs) | deaths ppl | collapse (day, cause) | cold_hearths day | cold fam-days (yr1-6) | tools made (winter seasons) | farms by hand (winter) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| balanced_s0 | FIX | 21 | 24 | 20 | 33 | no | no | 0.809/0.739/0.789/0.965/0.836/0.829 | 81 | 9 | 539 departure:hunger | 329 | 4178 | 1 | 5 |
| balanced_s0 | WINTER | 42 | 23 | 37 | 42 | no | no | 0.843/0.899/0.744/0.823/0.879/0.9 | 69 | 14 | 839 departure:hunger | 659 | 4283 | 13 | 3 |
| balanced_s0 | FULL | 42 | 23 | 37 | 42 | no | no | 0.843/0.899/0.744/0.823/0.879/0.9 | 69 | 14 | 839 departure:hunger | 659 | 4283 | 13 | 3 |
| balanced_s1 | FIX | 77 | 81 | 121 | 121 | d2069 | no | 0.915/0.954/0.836/0.882/0.772/1.035 | 64 | 30 | 1859 departure:hunger | - | 1582 | 242 | 18 |
| balanced_s1 | WINTER | 77 | 81 | 127 | 127 | d2069 | no | 0.915/0.954/0.836/0.882/0.772/1.037 | 64 | 30 | 1859 departure:hunger | - | 1492 | 230 | 11 |
| balanced_s1 | FULL | 55 | 149 | 84 | 149 | d1289 | no | 0.871/0.995/0.933/1.077/0.778/0.669 | 65 | 41 | 1949 death:hunger | - | 2747 | 196 | 21 |
| balanced_s2 | FIX | 57 | 4 | 0 | 57 | no | no | 0.696/0.805/0.381/0.62/-/- | 43 | 35 | 179 departure:hunger | - | 3503 | 84 | 1 |
| balanced_s2 | WINTER | 9 | 6 | 0 | 31 | no | no | 0.525/0.607/0.744/0.888/0.867/- | 70 | 11 | 179 departure:hunger | - | 1741 | 28 | 5 |
| balanced_s2 | FULL | 23 | 0 | 0 | 24 | no | no | 0.552/0.724/0.675/-/-/- | 37 | 9 | 179 departure:hunger | - | 630 | 0 | 5 |
| balanced_s3 | FIX | 140 | 39 | 4 | 140 | d599 | no | 1.04/1.193/0.405/0.698/0.54/0.559 | 95 | 63 | 149 departure:hunger | - | 11250 | 182 | 13 |
| balanced_s3 | WINTER | 120 | 37 | 49 | 120 | d629 | no | 0.894/1.091/0.592/0.589/0.901/0.762 | 78 | 50 | 1109 departure:hunger | - | 8957 | 14 | 12 |
| balanced_s3 | FULL | 117 | 32 | 8 | 117 | d629 | no | 0.894/1.078/0.513/0.56/0.629/1.084 | 82 | 51 | 1049 departure:hunger | - | 5365 | 14 | 10 |
| fertile_valley_s0 | FIX | 6 | 23 | 28 | 28 | no | no | 0.734/0.74/0.874/0.944/0.942/0.867 | 43 | 8 | 419 departure:hunger | 299 | 4510 | 4 | 0 |
| fertile_valley_s0 | WINTER | 8 | 19 | 12 | 24 | no | no | 0.683/0.82/0.94/0.866/0.843/0.798 | 59 | 7 | 389 departure:hunger | 329 | 2370 | 0 | 0 |
| fertile_valley_s0 | FULL | 8 | 11 | 9 | 16 | no | no | 0.683/0.82/0.939/0.844/0.9/0.786 | 38 | 10 | 389 departure:hunger | 329 | 1784 | 0 | 0 |
| fertile_valley_s1 | FIX | 109 | 207 | 72 | 211 | d689 | no | 0.833/1.079/1.121/0.726/0.603/0.685 | 91 | 126 | 149 departure:hunger | - | 31142 | 135 | 48 |
| fertile_valley_s1 | WINTER | 117 | 198 | 43 | 209 | d629 | no | 0.841/1.098/1.184/0.643/0.538/0.585 | 71 | 143 | 149 departure:hunger | - | 24998 | 210 | 50 |
| fertile_valley_s1 | FULL | 89 | 259 | 67 | 259 | d809 | no | 0.832/1.092/1.203/0.856/0.501/0.604 | 87 | 150 | 149 departure:hunger | - | 25066 | 277 | 53 |
| fertile_valley_s2 | FIX | 18 | 35 | 193 | 193 | d1889 | no | 0.812/0.704/0.819/0.852/1.082/1.2 | 47 | 12 | 179 departure:hunger | - | 1444 | 570 | 0 |
| fertile_valley_s2 | WINTER | 18 | 35 | 192 | 192 | d1889 | no | 0.812/0.704/0.819/0.852/1.082/1.226 | 44 | 12 | 179 departure:hunger | - | 25 | 711 | 0 |
| fertile_valley_s2 | FULL | 31 | 120 | 261 | 261 | d1349 | no | 0.781/0.886/1.007/0.972/1.107/0.821 | 32 | 19 | 179 departure:hunger | - | 6460 | 597 | 21 |
| fertile_valley_s3 | FIX | 80 | 34 | 0 | 80 | no | no | 0.785/0.897/0.491/0.643/0.643/- | 95 | 38 | 509 departure:hunger | 299 | 6865 | 0 | 14 |
| fertile_valley_s3 | WINTER | 30 | 6 | 4 | 47 | no | no | 0.719/0.709/0.759/0.564/0.737/0.791 | 74 | 19 | 449 departure:hunger | 299 | 2765 | 0 | 7 |
| fertile_valley_s3 | FULL | 30 | 6 | 4 | 47 | no | no | 0.719/0.709/0.759/0.564/0.737/0.791 | 74 | 19 | 449 departure:hunger | 299 | 2765 | 0 | 7 |
| forested_s0 | FIX | 106 | 178 | 153 | 192 | d719 | no | 0.915/1.118/1.096/0.66/0.775/0.892 | 78 | 85 | 1559 death:hunger | - | 14399 | 253 | 48 |
| forested_s0 | WINTER | 84 | 311 | 219 | 336 | d839 | no | 0.916/1.049/1.235/1.221/0.665/0.553 | 50 | 108 | 1979 death:hunger | 1409 | 16489 | 462 | 86 |
| forested_s0 | FULL | 84 | 299 | 271 | 403 | d899 | no | 0.916/1.049/1.172/1.182/0.871/0.465 | 51 | 102 | none | - | 15426 | 482 | 78 |
| forested_s1 | FIX | 88 | 15 | 2 | 88 | no | no | 0.695/0.968/0.518/0.615/0.738/0.699 | 83 | 23 | 179 departure:hunger | - | 3304 | 68 | 10 |
| forested_s1 | WINTER | 90 | 47 | 42 | 90 | no | no | 0.695/1.006/0.668/0.822/0.784/0.786 | 71 | 28 | 179 departure:hunger | - | 1959 | 32 | 14 |
| forested_s1 | FULL | 90 | 32 | 22 | 90 | no | no | 0.695/1.008/0.643/0.602/0.798/0.818 | 82 | 28 | 179 departure:hunger | - | 3458 | 30 | 10 |
| forested_s2 | FIX | 125 | 345 | 212 | 345 | d629 | no | 0.887/1.07/1.12/1.027/0.671/0.655 | 58 | 117 | 1979 death:hunger | - | 7492 | 624 | 44 |
| forested_s2 | WINTER | 113 | 281 | 101 | 281 | d629 | no | 0.896/0.987/1.169/0.931/0.517/0.592 | 67 | 133 | 1829 death:hunger | - | 6976 | 275 | 57 |
| forested_s2 | FULL | 45 | 107 | 219 | 219 | d1349 | no | 0.74/0.947/1.02/1.033/0.984/0.986 | 20 | 13 | 389 departure:hunger | - | 737 | 460 | 0 |
| forested_s3 | FIX | 71 | 50 | 22 | 71 | no | no | 0.879/0.885/0.668/1.035/0.762/0.774 | 130 | 31 | 899 departure:hunger | 329 | 9342 | 76 | 15 |
| forested_s3 | WINTER | 108 | 14 | 0 | 108 | d659 | no | 0.857/1.095/0.517/0.518/-/- | 59 | 41 | 1019 departure:hunger | 719 | 9165 | 62 | 13 |
| forested_s3 | FULL | 112 | 8 | 0 | 112 | d689 | no | 0.857/1.106/0.448/0.479/-/- | 59 | 49 | 989 departure:hunger | 719 | 6412 | 62 | 11 |

### Medians per arm

| arm | n | y2 | y4 | y6 | peak | towns>=100 | towns>=500 | collapses | cold_hearths towns | food365 y1 | y3 | y6 | depart ppl | deaths ppl | cold deaths ppl | cold fam-days | winter tools made | winter farms by hand |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FIX | 12 | 78.5 | 37.0 | 25.0 | 104.5 | 6 | 0 | 12 | 4 | 0.823 | 0.804 | 0.801 | 79.5 | 33.0 | 5.5 | 5687.5 | 109.5 | 13.5 |
| WINTER | 12 | 80.5 | 36.0 | 42.5 | 114.0 | 7 | 0 | 12 | 5 | 0.842 | 0.789 | 0.788 | 68.0 | 29.0 | 2.5 | 3524.0 | 47.0 | 11.5 |
| FULL | 12 | 50.0 | 32.0 | 29.5 | 114.5 | 7 | 0 | 11 | 4 | 0.806 | 0.846 | 0.804 | 62.0 | 23.5 | 2.5 | 3870.5 | 46.0 | 10.0 |

### Cold family-days by season (summed over all years, median over towns), and totals

- FIX: season0: median 815.0 / sum 18659, season1: median 0.0 / sum 6, season2: median 444.0 / sum 12805, season3: median 3954.0 / sum 67541
- WINTER: season0: median 334.0 / sum 16209, season1: median 0.0 / sum 23, season2: median 27.5 / sum 7263, season3: median 2665.5 / sum 57725
- FULL: season0: median 442.5 / sum 12301, season1: median 0.0 / sum 0, season2: median 13.5 / sum 7913, season3: median 2672.0 / sum 54919

### Reaching 100 / 500 (town: day)

- FIX >= 100: 6: balanced_s1 (seed 190248778) d2069; balanced_s3 (seed 2289068894) d599; fertile_valley_s1 (seed 1763305896) d689; fertile_valley_s2 (seed 1107006684) d1889; forested_s0 (seed 46146651) d719; forested_s2 (seed 2487541759) d629
- FIX >= 500: 0: 
- WINTER >= 100: 7: balanced_s1 (seed 190248778) d2069; balanced_s3 (seed 2289068894) d629; fertile_valley_s1 (seed 1763305896) d629; fertile_valley_s2 (seed 1107006684) d1889; forested_s0 (seed 46146651) d839; forested_s2 (seed 2487541759) d629; forested_s3 (seed 3757485890) d659
- WINTER >= 500: 0: 
- FULL >= 100: 7: balanced_s1 (seed 190248778) d1289; balanced_s3 (seed 2289068894) d629; fertile_valley_s1 (seed 1763305896) d809; fertile_valley_s2 (seed 1107006684) d1349; forested_s0 (seed 46146651) d899; forested_s2 (seed 2487541759) d1349; forested_s3 (seed 3757485890) d689
- FULL >= 500: 0: 

### Departures and deaths by cause (people, summed over towns and years)

- FIX: departures {'cold': 173, 'crowding': 12, 'hunger': 712, 'no_hardship': 11}; deaths {'cold': 121, 'hunger': 437, 'old_age': 19}
- WINTER: departures {'cold': 63, 'crowding': 12, 'hunger': 692, 'no_hardship': 9}; deaths {'cold': 101, 'hunger': 478, 'old_age': 17}
- FULL: departures {'cold': 70, 'crowding': 18, 'hunger': 601, 'no_hardship': 7}; deaths {'cold': 80, 'hunger': 405, 'old_age': 20}

### Collapse LIMITs (town, day, dominant cause, people at/peak)

- FIX: 12: balanced_s0 d539 departure:hunger 22/33; balanced_s1 d1859 departure:hunger 51/78; balanced_s2 d179 departure:hunger 12/22; balanced_s3 d149 departure:hunger 12/20; fertile_valley_s0 d419 departure:hunger 9/19; fertile_valley_s1 d149 departure:hunger 12/18; fertile_valley_s2 d179 departure:hunger 14/22; fertile_valley_s3 d509 departure:hunger 35/56; forested_s0 d1559 death:hunger 129/216; forested_s1 d179 departure:hunger 10/18; forested_s2 d1979 death:hunger 207/330; forested_s3 d899 departure:hunger 48/75
  - dominant cause tally: {'departure:hunger': 10, 'death:hunger': 2}
- WINTER: 12: balanced_s0 d839 departure:hunger 29/45; balanced_s1 d1859 departure:hunger 51/78; balanced_s2 d179 departure:hunger 12/22; balanced_s3 d1109 departure:hunger 75/120; fertile_valley_s0 d389 departure:hunger 12/19; fertile_valley_s1 d149 departure:hunger 12/18; fertile_valley_s2 d179 departure:hunger 14/22; fertile_valley_s3 d449 departure:hunger 33/50; forested_s0 d1979 death:hunger 238/363; forested_s1 d179 departure:hunger 10/18; forested_s2 d1829 death:hunger 185/281; forested_s3 d1019 departure:hunger 71/108
  - dominant cause tally: {'departure:hunger': 10, 'death:hunger': 2}
- FULL: 11: balanced_s0 d839 departure:hunger 29/45; balanced_s1 d1949 death:hunger 94/146; balanced_s2 d179 departure:hunger 12/22; balanced_s3 d1049 departure:hunger 76/117; fertile_valley_s0 d389 departure:hunger 12/19; fertile_valley_s1 d149 departure:hunger 12/18; fertile_valley_s2 d179 departure:hunger 14/22; fertile_valley_s3 d449 departure:hunger 33/50; forested_s1 d179 departure:hunger 10/18; forested_s2 d389 departure:hunger 15/26; forested_s3 d989 departure:hunger 69/112
  - dominant cause tally: {'departure:hunger': 10, 'death:hunger': 1}

### Other first limits (towns where it bound, tally)

- FIX: {'arrivals_food_shortage': 1, 'arrivals_no_empty_house': 1, 'arrivals_no_families_in_region': 1, 'cold_hearths': 4, 'collapse': 12}
- WINTER: {'arrivals_food_shortage': 2, 'arrivals_no_empty_house': 1, 'cold_hearths': 5, 'collapse': 12}
- FULL: {'arrivals_food_shortage': 2, 'arrivals_no_empty_house': 2, 'cold_hearths': 4, 'collapse': 11}

### Paired: WINTER vs FIX (b/w/t = WINTER higher / lower / tied)

| measure | median paired change | b/w/t p |
|---|---|---|
| people y2 | 0.0 | 5/5/2 p=1.000 |
| people y4 | -1.5 | 3/7/2 p=0.344 |
| people y6 | 2.0 | 6/5/1 p=1.000 |
| peak | -1.5 | 5/7/0 p=0.774 |
| food365 y3 | 0.065 | 8/2/2 p=0.109 |
| food365 y6 | 0.002 | 5/4/0 p=1.000 |
| departed people (lower better: b=more) | -12.0 | 3/8/1 p=0.227 |
| deaths people (lower better: b=more) | 2.5 | 6/4/2 p=0.754 |
| cold family-days (lower better: b=more) | -1382.0 | 2/10/0 p=0.039 |
| winter tools made | -8.0 | 4/7/1 p=0.549 |
| winter farms by hand (lower better) | 0.0 | 5/5/2 p=1.000 |
| collapsed (1/0; b=more collapsed) | 0.0 | 0/0/12 p=1 |

### Paired: FULL vs WINTER (b/w/t = FULL higher / lower / tied)

| measure | median paired change | b/w/t p |
|---|---|---|
| people y2 | 0.0 | 3/4/5 p=1.000 |
| people y4 | -5.5 | 3/7/2 p=0.344 |
| people y6 | 0.0 | 4/4/4 p=1.000 |
| peak | 0.0 | 5/4/3 p=1.000 |
| food365 y3 | -0.013 | 3/7/2 p=0.344 |
| food365 y6 | 0.0 | 4/4/2 p=1.000 |
| departed people (lower better: b=more) | 0.0 | 5/4/3 p=1.000 |
| deaths people (lower better: b=more) | 0.5 | 6/3/3 p=0.508 |
| cold family-days (lower better: b=more) | -293.0 | 4/6/2 p=0.754 |
| winter tools made | 0.0 | 3/4/5 p=1.000 |
| winter farms by hand (lower better) | 0.0 | 3/5/4 p=0.727 |
| collapsed (1/0; b=more collapsed) | 0.0 | 0/1/11 p=1.000 |

### Paired: FULL vs FIX (b/w/t = FULL higher / lower / tied)

| measure | median paired change | b/w/t p |
|---|---|---|
| people y2 | -21.0 | 5/7/0 p=0.774 |
| people y4 | -2.5 | 5/7/0 p=0.774 |
| people y6 | 4.0 | 7/4/1 p=0.549 |
| peak | 5.5 | 7/5/0 p=0.774 |
| food365 y3 | 0.089 | 9/3/0 p=0.146 |
| food365 y6 | -0.081 | 4/5/0 p=1.000 |
| departed people (lower better: b=more) | -12.5 | 1/11/0 p=0.006 |
| deaths people (lower better: b=more) | 5.0 | 8/4/0 p=0.388 |
| cold family-days (lower better: b=more) | -2799.5 | 5/7/0 p=0.774 |
| winter tools made | -9.0 | 4/7/1 p=0.549 |
| winter farms by hand (lower better) | 0.0 | 5/5/2 p=1.000 |
| collapsed (1/0; b=more collapsed) | 0.0 | 0/1/11 p=1.000 |

## Arrivals=0 (natural)

### Per town

| town | arm | y2 | y4 | y6 | peak | reach100 | reach500 | food365 y1..y6 | depart ppl (all yrs) | deaths ppl | collapse (day, cause) | cold_hearths day | cold fam-days (yr1-6) | tools made (winter seasons) | farms by hand (winter) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| balanced_s0 | FIX | 19 | 25 | 67 | 67 | no | no | 0.955/0.908/0.8/1.235/1.083/1.105 | 5 | 3 | none | - | 1837 | 59 | 3 |
| balanced_s0 | FULL | 14 | 18 | 27 | 27 | no | no | 0.814/0.917/0.999/1.336/1.083/0.712 | 20 | 1 | 479 departure:hunger | - | 1168 | 0 | 3 |
| balanced_s1 | FIX | 35 | 96 | 71 | 100 | d1469 | no | 1.123/1.288/1.128/1.103/0.66/0.747 | 29 | 21 | 1889 departure:hunger | - | 4527 | 272 | 29 |
| balanced_s1 | FULL | 35 | 96 | 111 | 117 | d1469 | no | 1.122/1.287/1.059/1.251/1.13/0.721 | 28 | 11 | none | - | 2518 | 491 | 30 |
| balanced_s2 | FIX | 22 | 29 | 15 | 30 | no | no | 0.673/0.881/0.89/1.196/1.02/0.549 | 42 | 25 | 119 departure:hunger | 89 | 3152 | 218 | 1 |
| balanced_s2 | FULL | 11 | 0 | 0 | 22 | no | no | 0.683/0.744/0.919/-/-/- | 29 | 4 | 119 departure:hunger | 59 | 204 | 49 | 0 |
| balanced_s3 | FIX | 32 | 43 | 0 | 43 | no | no | 1.077/1.425/0.927/0.849/0.805/0.711 | 45 | 14 | 1769 departure:cold | - | 3799 | 106 | 5 |
| balanced_s3 | FULL | 0 | 0 | 0 | 20 | no | no | 0.725/-/-/-/-/- | 3 | 1 | 419 departure:hunger | - | 439 | 0 | 2 |
| fertile_valley_s0 | FIX | 13 | 13 | 16 | 23 | no | no | 0.782/0.832/0.946/1.018/1.005/1.045 | 10 | 2 | 449 departure:hunger | - | 1698 | 0 | 1 |
| fertile_valley_s0 | FULL | 22 | 8 | 0 | 23 | no | no | 0.826/0.945/0.94/0.82/-/- | 18 | 1 | 1169 departure:hunger | - | 1317 | 0 | 0 |
| fertile_valley_s1 | FIX | 27 | 56 | 95 | 95 | no | no | 0.992/1.044/1.085/1.035/1.1/1.048 | 20 | 3 | 179 departure:hunger | - | 588 | 337 | 0 |
| fertile_valley_s1 | FULL | 26 | 45 | 75 | 75 | no | no | 1.017/1.22/1.146/0.933/1.004/1.039 | 17 | 3 | 179 departure:hunger | - | 270 | 349 | 0 |
| fertile_valley_s2 | FIX | 25 | 49 | 76 | 76 | no | no | 0.782/0.893/1.045/0.966/1.053/0.967 | 25 | 11 | 179 departure:hunger | - | 1043 | 440 | 0 |
| fertile_valley_s2 | FULL | 31 | 46 | 44 | 46 | no | no | 0.757/0.945/1.111/0.86/0.803/1.051 | 32 | 17 | 179 departure:hunger | - | 91 | 339 | 0 |
| fertile_valley_s3 | FIX | 18 | 53 | 94 | 94 | no | no | 0.899/1.029/1.506/0.977/1.035/0.905 | 6 | 18 | none | - | 4929 | 25 | 4 |
| fertile_valley_s3 | FULL | 30 | 62 | 56 | 81 | no | no | 0.945/1.618/1.505/0.896/0.882/0.635 | 21 | 21 | none | - | 5263 | 16 | 19 |
| forested_s0 | FIX | 30 | 51 | 79 | 79 | no | no | 1.107/1.054/0.989/1.168/0.959/1.14 | 10 | 0 | none | 719 | 199 | 199 | 0 |
| forested_s0 | FULL | 28 | 53 | 81 | 81 | no | no | 1.115/0.996/1.032/1.127/0.977/1.187 | 4 | 0 | none | 719 | 143 | 574 | 0 |
| forested_s1 | FIX | 37 | 42 | 62 | 64 | no | no | 1.002/1.265/0.994/0.628/1.096/0.847 | 34 | 6 | 1439 departure:hunger | - | 162 | 556 | 3 |
| forested_s1 | FULL | 37 | 73 | 124 | 124 | d1859 | no | 0.992/1.229/1.089/1.183/1.134/1.022 | 24 | 4 | none | - | 0 | 857 | 0 |
| forested_s2 | FIX | 49 | 102 | 18 | 102 | d1439 | no | 0.953/1.282/1.109/1.009/0.524/0.618 | 52 | 41 | 1769 departure:hunger | - | 2574 | 289 | 12 |
| forested_s2 | FULL | 21 | 15 | 0 | 25 | no | no | 0.787/1.033/0.896/0.817/0.691/- | 38 | 7 | 449 departure:hunger | - | 0 | 147 | 0 |
| forested_s3 | FIX | 24 | 60 | 23 | 60 | no | no | 0.843/0.959/1.239/1.107/0.84/0.769 | 43 | 18 | 1889 death:old_age | - | 2801 | 356 | 0 |
| forested_s3 | FULL | 24 | 60 | 42 | 61 | no | no | 0.843/0.959/1.239/1.029/0.851/0.949 | 28 | 18 | 2099 departure:hunger | - | 1533 | 327 | 0 |

### Medians per arm

| arm | n | y2 | y4 | y6 | peak | towns>=100 | towns>=500 | collapses | cold_hearths towns | food365 y1 | y3 | y6 | depart ppl | deaths ppl | cold deaths ppl | cold fam-days | winter tools made | winter farms by hand |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FIX | 12 | 26.0 | 50.0 | 64.5 | 71.5 | 2 | 0 | 9 | 2 | 0.954 | 1.019 | 0.876 | 27.0 | 12.5 | 2.5 | 2205.5 | 245.0 | 2.0 |
| FULL | 12 | 25.0 | 45.5 | 43.0 | 53.5 | 2 | 0 | 8 | 2 | 0.835 | 1.059 | 0.986 | 22.5 | 4.0 | 0.0 | 354.5 | 237.0 | 0.0 |

### Cold family-days by season (summed over all years, median over towns), and totals

- FIX: season0: median 24.5 / sum 3799, season1: median 0.0 / sum 0, season2: median 28.5 / sum 2493, season3: median 1579.0 / sum 21017
- FULL: season0: median 3.0 / sum 2200, season1: median 0.0 / sum 0, season2: median 0.0 / sum 696, season3: median 264.5 / sum 10050

### Reaching 100 / 500 (town: day)

- FIX >= 100: 2: balanced_s1 (seed 190248778) d1469; forested_s2 (seed 2487541759) d1439
- FIX >= 500: 0: 
- FULL >= 100: 2: balanced_s1 (seed 190248778) d1469; forested_s1 (seed 1546917950) d1859
- FULL >= 500: 0: 

### Departures and deaths by cause (people, summed over towns and years)

- FIX: departures {'cold': 60, 'crowding': 18, 'hunger': 241, 'no_hardship': 2}; deaths {'cold': 53, 'hunger': 63, 'old_age': 46}
- FULL: departures {'cold': 27, 'crowding': 54, 'hunger': 181}; deaths {'cold': 19, 'hunger': 29, 'old_age': 40}

### Collapse LIMITs (town, day, dominant cause, people at/peak)

- FIX: 9: balanced_s1 d1889 departure:hunger 69/106; balanced_s2 d119 departure:hunger 14/22; balanced_s3 d1769 departure:cold 27/43; fertile_valley_s0 d449 departure:hunger 15/23; fertile_valley_s1 d179 departure:hunger 10/18; fertile_valley_s2 d179 departure:hunger 13/22; forested_s1 d1439 departure:hunger 42/65; forested_s2 d1769 departure:hunger 68/102; forested_s3 d1889 death:old_age 44/69
  - dominant cause tally: {'departure:hunger': 7, 'departure:cold': 1, 'death:old_age': 1}
- FULL: 8: balanced_s0 d479 departure:hunger 9/19; balanced_s2 d119 departure:hunger 14/22; balanced_s3 d419 departure:hunger 13/22; fertile_valley_s0 d1169 departure:hunger 15/26; fertile_valley_s1 d179 departure:hunger 10/18; fertile_valley_s2 d179 departure:hunger 13/22; forested_s2 d449 departure:hunger 12/22; forested_s3 d2099 departure:hunger 41/63
  - dominant cause tally: {'departure:hunger': 8}

### Other first limits (towns where it bound, tally)

- FIX: {'arrivals_no_empty_house': 8, 'cold_hearths': 2, 'collapse': 9}
- FULL: {'arrivals_no_empty_house': 7, 'cold_hearths': 2, 'collapse': 8}

### Paired: FULL vs FIX (b/w/t = FULL higher / lower / tied)

| measure | median paired change | b/w/t p |
|---|---|---|
| people y2 | -0.5 | 3/6/3 p=0.508 |
| people y4 | -4.0 | 3/7/2 p=0.344 |
| people y6 | -15.5 | 4/7/1 p=0.549 |
| peak | -10.5 | 4/7/1 p=0.549 |
| food365 y3 | 0.029 | 6/4/1 p=0.754 |
| food365 y6 | 0.019 | 4/4/0 p=1.000 |
| departed people (lower better: b=more) | -4.5 | 4/8/0 p=0.388 |
| deaths people (lower better: b=more) | -1.5 | 2/7/3 p=0.180 |
| cold family-days (lower better: b=more) | -810.5 | 1/11/0 p=0.006 |
| winter tools made | -19.0 | 4/7/1 p=0.549 |
| winter farms by hand (lower better) | 0.0 | 2/5/5 p=0.453 |
| collapsed (1/0; b=more collapsed) | 0.0 | 1/2/9 p=1.000 |

## FULL: clothing and pottery (END readings; boom then natural)

- a4 WINTER: cloth on in 0/12; median clothed_homes_share 0.0, clothed_people_share 0.0; weaver families total 0, sheds 0, hand looms 0
- a4 FULL: cloth on in 12/12; median clothed_homes_share 0.0, clothed_people_share 0.0; weaver families total 18, sheds 17, hand looms 13
  - balanced_s0 homes 14 people 37 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 0/0 occ {}
  - balanced_s1 homes 37 people 84 cloth_made {'hand_loom': 267, 'side_work': 40, 'weaver': 302} clothed_homes 0.324 weavers 1 sheds 1 looms 4 wool made/used 630/609 occ {'weaver': 1}
  - balanced_s2 homes 0 people 0 cloth_made {'side_work': 6} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 30/6 occ {}
  - balanced_s3 homes 4 people 8 cloth_made {'hand_loom': 153, 'side_work': 1, 'weaver': 40} clothed_homes 0.0 weavers 0 sheds 1 looms 2 wool made/used 194/194 occ {}
  - fertile_valley_s0 homes 5 people 9 cloth_made {'side_work': 10} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 14/10 occ {}
  - fertile_valley_s1 homes 43 people 67 cloth_made {'hand_loom': 4, 'side_work': 9, 'weaver': 39} clothed_homes 0.023 weavers 0 sheds 1 looms 0 wool made/used 68/52 occ {'potter': 1}
  - fertile_valley_s2 homes 81 people 261 cloth_made {'hand_loom': 27, 'side_work': 66, 'weaver': 455} clothed_homes 0.111 weavers 6 sheds 5 looms 1 wool made/used 615/548 occ {'weaver': 6}
  - fertile_valley_s3 homes 2 people 4 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 0/0 occ {}
  - forested_s0 homes 115 people 271 cloth_made {'hand_loom': 11, 'side_work': 59, 'weaver': 245} clothed_homes 0.035 weavers 5 sheds 4 looms 1 wool made/used 422/315 occ {'weaver': 5}
  - forested_s1 homes 10 people 22 cloth_made {'hand_loom': 29} clothed_homes 0.0 weavers 0 sheds 0 looms 3 wool made/used 32/29 occ {}
  - forested_s2 homes 66 people 219 cloth_made {'hand_loom': 50, 'side_work': 81, 'weaver': 1002} clothed_homes 0.606 weavers 6 sheds 5 looms 1 wool made/used 1444/1133 occ {'weaver': 6}
  - forested_s3 homes 0 people 0 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 1 wool made/used 0/0 occ {}
- a0 FIX: cloth on in 0/12; median clothed_homes_share 0.734, clothed_people_share 0.749; weaver families total 0, sheds 0, hand looms 0
- a0 FULL: cloth on in 12/12; median clothed_homes_share 0.088, clothed_people_share 0.086; weaver families total 7, sheds 8, hand looms 1
  - balanced_s0 homes 8 people 27 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 0/0 occ {}
  - balanced_s1 homes 34 people 111 cloth_made {'side_work': 34, 'weaver': 410} clothed_homes 0.176 weavers 1 sheds 1 looms 0 wool made/used 562/444 occ {'weaver': 1}
  - balanced_s2 homes 0 people 0 cloth_made {'hand_loom': 46, 'side_work': 5, 'weaver': 22} clothed_homes 0.0 weavers 0 sheds 1 looms 1 wool made/used 135/73 occ {}
  - balanced_s3 homes 0 people 0 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 0/0 occ {}
  - fertile_valley_s0 homes 0 people 0 cloth_made {} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 176/0 occ {}
  - fertile_valley_s1 homes 23 people 75 cloth_made {'hand_loom': 5, 'side_work': 2, 'weaver': 53} clothed_homes 0.304 weavers 1 sheds 1 looms 0 wool made/used 98/60 occ {'potter': 1, 'weaver': 1}
  - fertile_valley_s2 homes 14 people 44 cloth_made {'hand_loom': 4, 'side_work': 63, 'weaver': 99} clothed_homes 0.571 weavers 1 sheds 1 looms 0 wool made/used 207/166 occ {'weaver': 1}
  - fertile_valley_s3 homes 19 people 56 cloth_made {'side_work': 25} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 51/25 occ {}
  - forested_s0 homes 24 people 81 cloth_made {'hand_loom': 3, 'side_work': 101, 'weaver': 443} clothed_homes 0.375 weavers 1 sheds 1 looms 0 wool made/used 564/547 occ {'weaver': 1}
  - forested_s1 homes 32 people 124 cloth_made {'hand_loom': 2, 'side_work': 60, 'weaver': 246} clothed_homes 0.188 weavers 2 sheds 2 looms 0 wool made/used 325/308 occ {'weaver': 2}
  - forested_s2 homes 0 people 0 cloth_made {'side_work': 124} clothed_homes 0.0 weavers 0 sheds 0 looms 0 wool made/used 217/124 occ {}
  - forested_s3 homes 14 people 42 cloth_made {'hand_loom': 3, 'side_work': 75, 'weaver': 234} clothed_homes 0.786 weavers 1 sheds 1 looms 0 wool made/used 337/312 occ {'weaver': 1}

### Pottery/kiln/spoilage/furnished keys found in END lines

- FIX occupations.lime_kiln: n=1 median=1 sum=1
- FULL occupations.potter: n=2 median=1.0 sum=2

### END occupations summed over all runs per arm

- FIX: {'brickworks': 1, 'carver': 3, 'farm': 296, 'fisher': 26, 'herder': 34, 'hunter': 56, 'lime_kiln': 1, 'mason_yard': 1, 'none': 3, 'quarry': 11, 'sculptor': 7, 'stonecutter': 2, 'tileworks': 1, 'toolmaker': 32, 'watch_post': 6, 'woodcutter': 40}
- FULL: {'brickworks': 1, 'carver': 6, 'farm': 306, 'fisher': 28, 'herder': 25, 'hunter': 65, 'none': 3, 'potter': 2, 'quarry': 7, 'sculptor': 7, 'stonecutter': 7, 'toolmaker': 26, 'watch_post': 4, 'weaver': 25, 'woodcutter': 33}
- WINTER: {'carver': 1, 'farm': 226, 'fisher': 22, 'herder': 15, 'hunter': 48, 'none': 3, 'quarry': 7, 'sculptor': 6, 'tileworks': 1, 'toolmaker': 12, 'watch_post': 2, 'woodcutter': 13}

- Survival a4, FULL vs WINTER: median per-town ratio of y6 people 1.0; sum of y6 people 982 vs 826 (1.189); towns below 0.95: [('balanced_s1', 127, 84, 0.661), ('balanced_s3', 49, 8, 0.163), ('fertile_valley_s0', 12, 9, 0.75), ('forested_s1', 42, 22, 0.524)]

- Survival a0, FULL vs FIX: median per-town ratio of y6 people 0.596; sum of y6 people 560 vs 616 (0.909); towns below 0.95: [('balanced_s0', 67, 27, 0.403), ('balanced_s2', 15, 0, 0.0), ('fertile_valley_s0', 16, 0, 0.0), ('fertile_valley_s1', 95, 75, 0.789), ('fertile_valley_s2', 76, 44, 0.579), ('fertile_valley_s3', 94, 56, 0.596), ('forested_s2', 18, 0, 0.0)]

## Invariant / error lines: 0

Runs read: 60
