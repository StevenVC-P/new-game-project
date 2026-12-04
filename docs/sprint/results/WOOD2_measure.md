# WOOD2M - the family wood reckoning (`wood_reckoning`), matched measure

Harness `tests/sim/growth_pressure_check.gd` (commit 89bc8a4 adds the readings: a `[GROW] WOOD` line and `--wood-readings=off`), branch `sprint/2026-11-27/woodm` from the sprint base `cc57122`. TM3's sites and starts: balanced / forested / fertile_valley x starts 0-3, 6 years, `--yearly --seasonal --targets=20,100,500`, growth stand-in player. 72 runs, all finished (no timeouts, no script errors). Design fixed before running (brief `WOOD2_scarcity_value.md`, "Measurement"); nothing tuned or rerun to chase results.

## Design

- FIX = `upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review`.
- Arm A (48 runs): FIX vs FIX + `wood_reckoning`, boom (`--arrivals=4`, 12 towns) and natural (`--arrivals=0`, 12 towns).
- Arm B (24 runs): FIX + `community_buys_wood,fuel_reserve_ahead` vs the same + `wood_reckoning`, boom only.
- `hearths_warm_by_stance` and `hearths_warm_in_part` off. Paired sign tests per town, two-sided exact; b/w/t = new higher / lower / tied.
- Readings added to the harness only (no game code). Check that they change nothing: forested site 0, boom, 2 years, played with readings on and off, with the meta off and with it on: every GROW line (cost aside) identical in both pairs.
- Autumn = months 7-9 (samples at the end of days 209, 239, 269; the day-269 sample is the plans going into the first winter). Wood price is base 1.5 food.
- Runner `docs/sprint/results/WOOD2_measure_tools/batch.ps1`, digest `.../digest.py`; raw logs in the worktree's `test-logs/woodm/` (on the C: junction, not committed). The machine's session restarted mid-batch and killed 6 runs partway; their partial logs were deleted and they were rerun from scratch (a run is deterministic, so nothing mixed). The batch ran at 3 then 2 Godot processes.

## Findings

Reading the plans, the reckoning does not change what families do much: in the autumn months, among family-months with a wood gap, families plan **draw** about 94-95% of the time, **make** (gather) 3-5% and **buy** under 1% (boom: make 124, buy 26, draw 3,194; natural: 39 / 32 / 1,261; B: 188 / 28 / 3,837).

**Arm A boom (12 towns)**
- People y6 sum 827 -> 1,024 (+24%); median paired +7, 7 up / 4 down / 1 tied, p=0.55: noise. y2 -3.5 (p=0.77), y4 -3 (p=1.0). Four towns end lower by more than 5% (balanced_s0 20 -> 0, fertile_valley_s0 28 -> 0, fertile_valley_s1 72 -> 45, forested_s2 212 -> 116); others rise (forested_s0 153 -> 314, fertile_valley_s2 193 -> 298, balanced_s1 121 -> 186).
- Cold family-days over 6 years: sum 99,011 -> 126,331, median paired +2,246, 7 up / 5 down, p=0.77. Direction is worse, not better; fertile_valley_s2 1,444 -> 10,683 and balanced_s2 3,503 -> 15,980 drive it.
- First cold day: later in 2 towns, earlier in 2, identical in 8 (p=1.0). Every town has a cold day in both arms. In most towns the first cold day is in the first spring (day 15-32: the founders start in the cold), so this reading mostly cannot move (see Targets).
- Post hoc, not a target: cold family-days in the first winter only: 2,267 -> 679 (0 up / 4 down / 8 tied, p=0.125). The reckoning may help the first winter, but it is not shown.
- Wood traded: median -57.5 per town, 2 up / 9 down, p=0.065 (families who have planned for the horizon trade less). Wood cut (woodcutters' output, cumulative) +2,548 median, 9 up / 3 down, p=0.15. Winter tools made +17 (7/4, p=0.55). Food at winter's end +87 (7/5, p=0.77).
- Wood price: in every town (12/12, p<0.001) the maximum is 1.5 (the base) with the reckoning on, against 3.0 (exactly 2x base, the old cap) with it off. The price never rose with the reckoning on, so "months above 2x base" is 0 in both arms (the off arm sits at the cap, not above it). With almost no buy plans there is no autumn demand to raise it.
- Gatherer family-months in autumn: median 1 vs 6.5 (3 up / 3 down / 6 tied, p=1.0). Woodcutter families at day 269 of year 1: median 2 vs 2 (1 up / 0 down / 11 tied). The reckoning did not make more families take up woodcutting before the first winter.
- Buy plans (all months) 58; 12 (21%) could not pay their whole gap from the food they had to spare, 7 (12%) had none to spare. (Read after the month's market day, so it understates the food they had when they planned.)

**Arm A natural (12 towns)**
- People y6 sum 616 -> 621 (+0.8%); median paired +9.5, 8 up / 4 down, p=0.39. y2 -2 (1/7/4, p=0.07), y4 -1 (p=0.29). Four towns end lower, three of them extinct (balanced_s0 67 -> 0, fertile_valley_s3 94 -> 0, and forested_s0 79 -> 58, balanced_s1 71 -> 67); balanced_s3 0 -> 59, balanced_s2 15 -> 32 and others rise.
- Cold family-days sum 27,309 -> 24,855, median +194, 8 up / 4 down, p=0.39 (sum lower, median higher: noise). First cold day later 4, earlier 4, tied 4.
- Wood traded median -76, 1 up / 11 down, p=0.006: the one significant result, and a decline in trade, not a gain in warmth.
- Wood price max 3.0 -> 1.5 again, 12/12.

**Arm B boom (12 towns, W2 + W4 stand-ins on)**
- People y6 sum 707 -> 747 (+5.7%); median 0, 5 up / 4 down / 3 tied, p=1.0; y2 +7, y4 +25.5 (8/3/1, p=0.23).
- Cold family-days median +1,937 (8 up / 4 down, p=0.39); first cold day later 2, earlier 3, tied 7.
- Food at winter's end +43 (9/3, p=0.15); wood traded +530 (9/3, p=0.15); winter tools -21 (4/7, p=0.55).
- Plans: make 188, buy 28, draw 3,837 in autumn family-months. Of 85 buy plans, 29 (34%) could not pay their whole gap, 17 (20%) had no food to spare: the dead-market risk shows more with the community buying wood at the same time.
- Wood price max 1.5 vs 3.0 in all 12 towns.

## Targets

| target (boom, Arm A) | result | called |
|---|---|---|
| First cold month later, or never, in at least 7 of 12 towns | later 2, earlier 2, same 8; none went cold-free | not met |
| Cold family-days lower at p < 0.1 | median +2,246 (higher), 7 up / 5 down, p=0.77 | not met, direction wrong |
| People y6 no worse than -5% | sum +24%, median paired +7 (p=0.55), but 4 of 12 towns below -5% | passes on the sum, unproven (4 towns worse, 2 of them extinct) |

Same targets read on the other arms: Arm B boom: first cold later 2 of 12 (not met), cold family-days p=0.39 and higher (not met), people y6 sum +5.7% (passes on the sum; towns below 0.95: balanced_s3 16 -> 11, forested_s2 106 -> 44, forested_s3 1 -> 0). Arm A natural: first cold later 4 of 12, cold family-days p=0.39, people y6 sum +0.8% with 3 towns lost to extinction.

## Culture check

Pooled autumn family-months with a gap, split by the family's values and draw stance (not independent observations: the same families repeat each month and towns differ in size, so read direction, not p).

| split | boom A | natural A | boom B |
|---|---|---|---|
| make share, self_reliant held / not | 5.5% / 3.4% | 4.6% / 2.5% | 8.2% / 4.0% |
| make share, hands_on held / not | 9.7% / 2.4% | 7.1% / 1.9% | 7.8% / 3.9% |
| draw share, common_stores held / not | 99.3% / 95.1% | 98.8% / 94.4% | 98.5% / 94.2% |
| make share, proud stance / ordinary | 11.1% / 3.9% | 11.1% / 2.9% | 16.3% / 4.5% |

Direction as designed in all three arms: self-reliant and hands-on families make more often, common-stores families draw more often (n of "held" is small: 302, 79 and 405 family-months for common_stores). The effect is real in direction but small in absolute terms, because 94-95% of everyone draws. Proud-stance families make more (their draw penalty works) and hoarders buy (21 of 811 boom family-months) but rarely make.

## Risks read

- **Gathering pulls time from food work.** Food at winter's end is not lower: +87 (boom A), +45 (natural A), +43 (boom B), all inside noise. Gathering is too rare (3-5% of gap family-months) to show a cost.
- **Dead markets keep "buy" scored out.** Confirmed in a milder form: buy plans are under 1% of gap family-months, and of those that exist 21% (A boom), 15% (A natural) and 34% (B boom) cannot pay their whole gap. The market never gets the autumn demand the brief expected to raise the price.
- **Price.** No price caps in the reckoning arm: the wood price never rose above its base, so the "months above 2x base" reading is 0 and tells nothing. Trade in wood fell (p=0.065 boom, p=0.006 natural).

## Noise and what wasn't run

- 12 towns per comparison, one seed per town; only large effects can show. Boom y6 medians are unstable because towns bust at different times (as in TM3), so sums and sign tests are the honest reading. Single-start towns that collapse early (day 149-179) are identical in both arms and say nothing.
- The first cold day is dominated by a cold start in the first spring, so the target reading barely moves; the first-winter cold family-days (post hoc, above) is the finer reading.
- Not run: the reckoning with `hearths_warm_by_stance` / `hearths_warm_in_part` (WIN1M measures those), natural with W2 + W4, a split of what in the reckoning does the work (horizon, price, culture terms), any repeat of a run.
- Buy-plan readings are taken after the month's market day, so the food budget is what is left, not what the family planned with.

## Recommendation

Keep `wood_reckoning` off. None of the three targets is met; cold family-days move the wrong way (not significant) and the only significant effects are less wood traded. The reckoning's plans are almost all "draw": the community's store costs no food, so for nearly every family it is the cheapest way, and the make and buy paths are rarely chosen. The fix is a change to the design, not a default-on: if draw is to cost something, the family's reckoning of the commons' cover (the uncertainty term, the draw weights) needs to bite when the store is short, so that make and buy are used when they should be; then measure again. The first-winter cold reading (-70%, 0/4/8) is a reason to look at that variant, not evidence for this one.

## Appendix: full digest (digest.py)

Runs missing or failed: none

## A boom: A_off vs A_on (b/w/t = new higher / lower / tied)

| measure | base median | new median | median paired change | b/w/t | p |
|---|---|---|---|---|---|
| people y2 | 78.5 | 76 | -3.5 | 5/7/0 | 0.774 |
| people y4 | 37 | 61.5 | -3 | 6/6/0 | 1.000 |
| people y6 | 25 | 22.5 | 7 | 7/4/1 | 0.549 |
| cold family-days (6y) | 5687.5 | 9761 | 2245.5 | 7/5/0 | 0.774 |
| first cold day (99999 = never) | 26.5 | 26.5 | 0 | 2/2/8 | 1.000 |
| food at winter's end (mean of years) | 427.167 | 432.833 | 87.05 | 7/5/0 | 0.774 |
| winter tools made | 109.5 | 170 | 17 | 7/4/1 | 0.549 |
| wood price max | 3 | 1.5 | -1.5 | 0/12/0 | 0.000 |
| months price > 2x base | 0 | 0 | 0 | 0/0/12 | 1.000 |
| wood traded | 116 | 49.5 | -57.5 | 2/9/1 | 0.065 |
| wood made (cut), cumulative | 6303.5 | 8241.5 | 2547.5 | 9/3/0 | 0.146 |
| gatherer family-months, autumn | 6.5 | 1 | 0 | 3/3/6 | 1.000 |
| woodcutter families, day 269 of year 1 | 2 | 2 | 0 | 1/0/11 | 1.000 |

People y6 sum 827 -> 1024 (ratio 1.238); median per-town ratio (towns with base>0) 1.473; towns below 0.95: [('balanced_s0', 20, 0), ('forested_s2', 212, 116), ('fertile_valley_s0', 28, 0), ('fertile_valley_s1', 72, 45)]
First cold month later or never: later 2, both never 0, earlier 2, same day 8 (of 12). Towns with a cold day: 12 -> 12
Autumn family-months by plan (on arm, summed): {'make': 124, 'buy': 26, 'draw': 3194, 'have': 1814}. Buy plans (all months) 58; could not pay the whole gap 12 (21%); had no food to spare 7 (12%)

## A natural: A_off vs A_on (b/w/t = new higher / lower / tied)

| measure | base median | new median | median paired change | b/w/t | p |
|---|---|---|---|---|---|
| people y2 | 26 | 23 | -2 | 1/7/4 | 0.070 |
| people y4 | 50 | 44.5 | -1 | 2/6/4 | 0.289 |
| people y6 | 64.5 | 58.5 | 9.5 | 8/4/0 | 0.388 |
| cold family-days (6y) | 2205.5 | 1346.5 | 193.5 | 8/4/0 | 0.388 |
| first cold day (99999 = never) | 292.5 | 304.5 | 0 | 4/4/4 | 1.000 |
| food at winter's end (mean of years) | 988.083 | 1248.75 | 44.9167 | 7/5/0 | 0.774 |
| winter tools made | 245 | 289 | -1 | 5/6/1 | 1.000 |
| wood price max | 3 | 1.5 | -1.5 | 0/12/0 | 0.000 |
| months price > 2x base | 0 | 0 | 0 | 0/0/12 | 1.000 |
| wood traded | 148.5 | 58.5 | -76 | 1/11/0 | 0.006 |
| wood made (cut), cumulative | 7089 | 6542 | 254.5 | 7/5/0 | 0.774 |
| gatherer family-months, autumn | 0 | 0 | 0 | 1/4/7 | 0.375 |
| woodcutter families, day 269 of year 1 | 1 | 1 | 0 | 1/1/10 | 1.000 |

People y6 sum 616 -> 621 (ratio 1.008); median per-town ratio (towns with base>0) 1.158; towns below 0.95: [('balanced_s0', 67, 0), ('balanced_s1', 71, 67), ('forested_s0', 79, 58), ('fertile_valley_s3', 94, 0)]
First cold month later or never: later 4, both never 0, earlier 4, same day 4 (of 12). Towns with a cold day: 12 -> 12
Autumn family-months by plan (on arm, summed): {'make': 39, 'buy': 32, 'draw': 1261, 'have': 833}. Buy plans (all months) 79; could not pay the whole gap 12 (15%); had no food to spare 6 (8%)

## B boom: B_off vs B_on (b/w/t = new higher / lower / tied)

| measure | base median | new median | median paired change | b/w/t | p |
|---|---|---|---|---|---|
| people y2 | 71 | 76 | 7 | 7/5/0 | 0.774 |
| people y4 | 36 | 65 | 25.5 | 8/3/1 | 0.227 |
| people y6 | 11.5 | 12.5 | 0 | 5/4/3 | 1.000 |
| cold family-days (6y) | 4218 | 8497.5 | 1937 | 8/4/0 | 0.388 |
| first cold day (99999 = never) | 26.5 | 26.5 | 0 | 2/3/7 | 1.000 |
| food at winter's end (mean of years) | 360.4 | 482.117 | 42.6 | 9/3/0 | 0.146 |
| winter tools made | 193.5 | 258 | -21.5 | 4/7/1 | 0.549 |
| wood price max | 3 | 1.5 | -1.5 | 0/12/0 | 0.000 |
| months price > 2x base | 0 | 0 | 0 | 0/0/12 | 1.000 |
| wood traded | 666 | 1705.5 | 530.5 | 9/3/0 | 0.146 |
| wood made (cut), cumulative | 6646 | 8120.5 | 443 | 6/6/0 | 1.000 |
| gatherer family-months, autumn | 4 | 9 | 0 | 3/3/6 | 1.000 |
| woodcutter families, day 269 of year 1 | 2 | 2 | 0 | 1/3/8 | 0.625 |

People y6 sum 707 -> 747 (ratio 1.057); median per-town ratio (towns with base>0) 0.991; towns below 0.95: [('balanced_s3', 16, 11), ('forested_s2', 106, 44), ('forested_s3', 1, 0)]
First cold month later or never: later 2, both never 0, earlier 3, same day 7 (of 12). Towns with a cold day: 12 -> 12
Autumn family-months by plan (on arm, summed): {'make': 188, 'buy': 28, 'draw': 3837, 'have': 1515}. Buy plans (all months) 85; could not pay the whole gap 29 (34%); had no food to spare 17 (20%)

## Culture check: A_on arrivals=0 (autumn family-months with a gap, pooled over towns; not independent)

| split | make | buy | draw | share make | share draw |
|---|---|---|---|---|---|
| common_stores:held | 1 | 0 | 79 | 0.013 | 0.988 |
| common_stores:not | 38 | 32 | 1182 | 0.030 | 0.944 |
| hands_on:held | 19 | 5 | 244 | 0.071 | 0.910 |
| hands_on:not | 20 | 27 | 1017 | 0.019 | 0.956 |
| self_reliant:held | 12 | 7 | 244 | 0.046 | 0.928 |
| self_reliant:not | 27 | 25 | 1017 | 0.025 | 0.951 |
| stance:hoards | 2 | 21 | 339 | 0.006 | 0.936 |
| stance:ordinary | 25 | 7 | 830 | 0.029 | 0.963 |
| stance:proud | 12 | 4 | 92 | 0.111 | 0.852 |

## Culture check: A_on arrivals=4 (autumn family-months with a gap, pooled over towns; not independent)

| split | make | buy | draw | share make | share draw |
|---|---|---|---|---|---|
| common_stores:held | 2 | 0 | 302 | 0.007 | 0.993 |
| common_stores:not | 122 | 26 | 2892 | 0.040 | 0.951 |
| hands_on:held | 57 | 5 | 523 | 0.097 | 0.894 |
| hands_on:not | 67 | 21 | 2671 | 0.024 | 0.968 |
| self_reliant:held | 25 | 4 | 422 | 0.055 | 0.936 |
| self_reliant:not | 99 | 22 | 2772 | 0.034 | 0.958 |
| stance:hoards | 10 | 21 | 780 | 0.012 | 0.962 |
| stance:ordinary | 89 | 5 | 2214 | 0.039 | 0.959 |
| stance:proud | 25 | 0 | 200 | 0.111 | 0.889 |

## Culture check: B_on arrivals=4 (autumn family-months with a gap, pooled over towns; not independent)

| split | make | buy | draw | share make | share draw |
|---|---|---|---|---|---|
| common_stores:held | 6 | 0 | 405 | 0.015 | 0.985 |
| common_stores:not | 182 | 28 | 3432 | 0.050 | 0.942 |
| hands_on:held | 57 | 6 | 668 | 0.078 | 0.914 |
| hands_on:not | 131 | 22 | 3169 | 0.039 | 0.954 |
| self_reliant:held | 49 | 1 | 544 | 0.082 | 0.916 |
| self_reliant:not | 139 | 27 | 3293 | 0.040 | 0.952 |
| stance:hoards | 11 | 17 | 926 | 0.012 | 0.971 |
| stance:ordinary | 127 | 10 | 2655 | 0.045 | 0.951 |
| stance:proud | 50 | 1 | 256 | 0.163 | 0.834 |

## Per town (people y6, cold family-days, first cold day)

| town | arrivals | off y6 | on y6 | off cold-fd | on cold-fd | off 1st cold | on 1st cold |
|---|---|---|---|---|---|---|---|
| balanced_s0 | 4 | 20 | 0 | 4178 | 3948 | 28 | 28 |
| balanced_s1 | 4 | 121 | 186 | 1582 | 856 | 2101 | 1759 |
| balanced_s2 | 4 | 0 | 0 | 3503 | 15980 | 15 | 15 |
| balanced_s3 | 4 | 4 | 12 | 11250 | 4688 | 15 | 15 |
| fertile_valley_s0 | 4 | 28 | 0 | 4510 | 649 | 32 | 32 |
| fertile_valley_s1 | 4 | 72 | 45 | 31142 | 22534 | 25 | 25 |
| fertile_valley_s2 | 4 | 193 | 298 | 1444 | 10683 | 2113 | 1353 |
| fertile_valley_s3 | 4 | 0 | 14 | 6865 | 11179 | 15 | 15 |
| forested_s0 | 4 | 153 | 314 | 14399 | 22946 | 991 | 995 |
| forested_s1 | 4 | 2 | 8 | 3304 | 8839 | 25 | 25 |
| forested_s2 | 4 | 212 | 116 | 7492 | 7669 | 632 | 1038 |
| forested_s3 | 4 | 22 | 31 | 9342 | 16360 | 15 | 15 |
| balanced_s0 | 0 | 67 | 0 | 1837 | 994 | 298 | 290 |
| balanced_s1 | 0 | 71 | 67 | 4527 | 4704 | 1359 | 1011 |
| balanced_s2 | 0 | 15 | 32 | 3152 | 350 | 16 | 16 |
| balanced_s3 | 0 | 0 | 59 | 3799 | 7094 | 22 | 22 |
| fertile_valley_s0 | 0 | 16 | 23 | 1698 | 1905 | 253 | 259 |
| fertile_valley_s1 | 0 | 95 | 98 | 588 | 1433 | 271 | 319 |
| fertile_valley_s2 | 0 | 76 | 88 | 1043 | 1260 | 2070 | 2070 |
| fertile_valley_s3 | 0 | 94 | 0 | 4929 | 663 | 51 | 51 |
| forested_s0 | 0 | 79 | 58 | 199 | 446 | 684 | 630 |
| forested_s1 | 0 | 62 | 93 | 162 | 25 | 287 | 64 |
| forested_s2 | 0 | 18 | 35 | 2574 | 2754 | 1069 | 1397 |
| forested_s3 | 0 | 23 | 68 | 2801 | 3227 | 1513 | 1819 |
