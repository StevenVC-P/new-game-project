# WOOD4M digest


# BOOM (arrivals=4): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.1764 | 0.2239 | +27% | 0.6365 | 0.6578 |
| balanced_s1 | 0.0110 | 0.1019 | +827% | 0.0302 | 0.6318 |
| balanced_s2 | 0.2311 | 0.2812 | +22% | 0.5541 | 0.6086 |
| balanced_s3 | 0.1779 | 0.2299 | +29% | 0.4158 | 0.6197 |
| fertile_valley_s0 | 0.2061 | 0.1925 | -7% | 0.7742 | 0.7863 |
| fertile_valley_s1 | 0.1663 | 0.1645 | -1% | 0.6031 | 0.5713 |
| fertile_valley_s2 | 0.0963 | 0.0847 | -12% | 0.4136 | 0.3454 |
| fertile_valley_s3 | 0.1762 | 0.1932 | +10% | 0.5880 | 0.5252 |
| forested_s0 | 0.0946 | 0.1015 | +7% | 0.5018 | 0.5367 |
| forested_s1 | 0.1453 | 0.1387 | -5% | 0.4051 | 0.4066 |
| forested_s2 | 0.0936 | 0.0073 | -92% | 0.3922 | 0.0043 |
| forested_s3 | 0.2093 | 0.2196 | +5% | 0.4231 | 0.4096 |

Shortfall: on higher 7 / lower 5 / tied 0; median paired change 0.0086; median relative change +6.1%; sign p=0.774 (n=12). Median off 0.1712 on 0.1785 (ratio of medians +4.2%)
Cold family-days per family-day winters 2-6: on higher 7 / lower 5 / tied 0; median paired 0.0068; p=0.774; median off 0.462 on 0.554

## 2. Price against a short store (store under 10 days of need)

| town | arm | months | above base | share | mean gap to base |
|---|---|---|---|---|---|
| balanced_s0 | off | 33 | 0 | 0% | -0.546 |
| balanced_s1 | off | 3 | 0 | 0% | -1.257 |
| balanced_s2 | off | 35 | 0 | 0% | -1.072 |
| balanced_s3 | off | 40 | 0 | 0% | -0.997 |
| fertile_valley_s0 | off | 26 | 3 | 12% | +0.043 |
| fertile_valley_s1 | off | 25 | 0 | 0% | -1.146 |
| fertile_valley_s2 | off | 9 | 0 | 0% | -1.348 |
| fertile_valley_s3 | off | 31 | 0 | 0% | -1.145 |
| forested_s0 | off | 15 | 0 | 0% | -1.389 |
| forested_s1 | off | 27 | 0 | 0% | +0.000 |
| forested_s2 | off | 12 | 0 | 0% | +0.000 |
| forested_s3 | off | 27 | 0 | 0% | -0.701 |
| balanced_s0 | on | 33 | 8 | 24% | -0.188 |
| balanced_s1 | on | 13 | 3 | 23% | -0.912 |
| balanced_s2 | on | 48 | 0 | 0% | -1.159 |
| balanced_s3 | on | 41 | 0 | 0% | -1.067 |
| fertile_valley_s0 | on | 36 | 0 | 0% | -0.773 |
| fertile_valley_s1 | on | 23 | 0 | 0% | -1.217 |
| fertile_valley_s2 | on | 9 | 0 | 0% | -1.403 |
| fertile_valley_s3 | on | 33 | 1 | 3% | -1.232 |
| forested_s0 | on | 15 | 0 | 0% | -1.374 |
| forested_s1 | on | 26 | 0 | 0% | -1.230 |
| forested_s2 | on | 4 | 0 | 0% | -1.388 |
| forested_s3 | on | 50 | 0 | 0% | -1.112 |

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.757 (median -1.070, n=283 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -1.028 (median -1.240, n=331 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 418; months with work demand 250. All months: median price 0.160, recomputed-with-work 0.287, paying-only 0.211.
- Months with work demand: median price 0.135, with-work 0.225, paying-only 0.000; with-work above paying-only in 250 of 250.
- Short-store months (n=165): with-work above base in 7%, paying-only above base in 5%.

## 3. Plans that were real choices

- off: gap family-months 13065; two or more ways open 2367 (18.1%); of those not draw 681 (28.8%); of all gap months, not-draw-and-multi 5.2%.
  plans (all gap months): {'make': 662, 'buy': 30, 'work': 0, 'draw': 12373}; plans among the multi-open months: {'make': 662, 'buy': 19, 'work': 0, 'draw': 1686} (largest single way 71%); ways open (family-months): {'make': 2130, 'buy': 279, 'work': 0, 'draw': 13065}
- on: gap family-months 15365; two or more ways open 4398 (28.6%); of those not draw 1347 (30.6%); of all gap months, not-draw-and-multi 8.8%.
  plans (all gap months): {'make': 867, 'buy': 54, 'work': 477, 'draw': 13967}; plans among the multi-open months: {'make': 867, 'buy': 43, 'work': 437, 'draw': 3051} (largest single way 69%); ways open (family-months): {'make': 3276, 'buy': 275, 'work': 1060, 'draw': 15365}
  work open in the reckoning 1060 (6.9% of gap months); open but not planned as work 632

## 4. Calibration, months 6-11 (on and off)

- off: promised 31495 received 35855 ratio 0.88
- on: promised 34359 received 38394 ratio 0.89

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 2.13 | 6.17 | 9.63 | 6.45 | 0 | 15 | 1753 | 1618 |
| balanced_s1 | 14.90 | 10.41 | 1.35 | 8.64 | 181 | 138 | 5331 | 5273 |
| balanced_s2 | 4.13 | 4.12 | 10.17 | 11.41 | 28 | 0 | 7936 | 5469 |
| balanced_s3 | 8.94 | 17.07 | 13.76 | 18.60 | 15 | 2 | 5875 | 6322 |
| fertile_valley_s0 | 1.16 | 0.76 | 3.25 | 4.63 | 39 | 42 | 1008 | 1756 |
| fertile_valley_s1 | 6.34 | 6.70 | 13.31 | 12.36 | 28 | 34 | 5247 | 5639 |
| fertile_valley_s2 | 8.27 | 10.21 | 0.73 | 0.66 | 304 | 361 | 6383 | 7666 |
| fertile_valley_s3 | 1.77 | 4.28 | 14.17 | 17.53 | 1 | 15 | 3916 | 6682 |
| forested_s0 | 17.95 | 18.17 | 7.35 | 4.59 | 286 | 312 | 8097 | 8017 |
| forested_s1 | 6.51 | 5.36 | 12.34 | 7.89 | 17 | 20 | 3345 | 3520 |
| forested_s2 | 3.87 | 7.35 | 7.78 | 9.46 | 105 | 163 | 4086 | 11024 |
| forested_s3 | 7.45 | 3.60 | 5.57 | 8.12 | 75 | 9 | 10468 | 4821 |

Food at winter's end (per person, winters 2-6): median paired relative change +3.4% (on higher 7 / lower 5 / tied 0, p=0.774; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 7 towns, lower 5, tied 0 (target not higher in more than 8 of 12), p=0.774; pooled off 8.28 on 9.19
People y6: sum 1079 -> 1111 (+3.0%; target no worse than -5%); towns extinct off 1 on 1; paired on higher/lower: (8, 4, 0), p=0.388
Towns >5% lower with on: [('balanced_s1', 181, 138), ('balanced_s2', 28, 0), ('balanced_s3', 15, 2), ('forested_s3', 75, 9)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 63445 -> 67806 (+6.9%; target no worse than -15%); median paired relative +6.4%

## 6. Work readings (on arm)

- contracts: new 254, changed camp 71, lapsed (family still here) 241, family gone 4 (family-months in contract: 453)
- refusals by cause (work way out for gap family-months; a family with several camps asked counts each camp's reason): {'own_work_worth': 28215, 'no_camp': 2617, 'clash': 191, 'insular': 169, 'coin_minded': 134, 'cutter': 35, 'no_holding': 28, 'no_home': 2}
- hand's share: median 0.60, quartiles 0.50-0.77, min 0.39 max 0.99 (n=453 contract-months); share under 0.2: 0%
- community food spent buying wood (WinterOptions food_for_bought, summed): 0
- winter-ish months, years 2-5 (n=192 town-months): mean contracts 0.71, mean live camps 2.22, mean slots 4.44, mean cold side-time families 19.39, mean gap side-time families 28.10; months with every slot taken 3; months with more cold side-time families than contracts 138
- fill: contracts / slots in those months: 16%; contracts / cold side-time families: 4%
- all months: contracts / slots 12%; contracts / cold side-time families 9%

Autumn plans by value held (on arm, family-months with a gap, plan counts):

| key | make | buy | work | draw | work share |
|---|---|---|---|---|---|
| common_stores:held | 4 | 0 | 4 | 379 | 1% |
| common_stores:not | 230 | 46 | 110 | 3599 | 3% |
| hands_on:held | 62 | 13 | 28 | 663 | 4% |
| hands_on:not | 172 | 33 | 86 | 3315 | 2% |
| self_reliant:held | 48 | 7 | 16 | 617 | 2% |
| self_reliant:not | 186 | 39 | 98 | 3361 | 3% |
| stance:hoards | 19 | 43 | 8 | 902 | 1% |
| stance:ordinary | 175 | 3 | 98 | 2729 | 3% |
| stance:proud | 40 | 0 | 8 | 347 | 2% |

Cost (END line, cost_ms; wall-clock, differs run to run; machine is shared):
- off: day mean last 30 days: median 50 ms (n=12); day max in last 30 (the month day): median 781 ms; month-roll day at every monthly sample: median 719 ms, mean 1622 ms, p90 3136 ms (n=848)
- on: day mean last 30 days: median 38 ms (n=12); day max in last 30 (the month day): median 704 ms; month-roll day at every monthly sample: median 750 ms, mean 2228 ms, p90 5589 ms (n=864)

Standing timber and camps at the end (END.woods) per arm:
- off: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 7.65 mean 8.68 (n=12)
  - fuel_short_days_all: median 511.00 mean 457.17 (n=12)
  - fuel_short_days_last_year: median 89.50 mean 102.17 (n=12)
  - timber_in_reach: median 14365.50 mean 28739.17 (n=12)
  - timber_on_map: median 35229.00 mean 58643.50 (n=12)
  - woodcutters: median 1.00 mean 1.75 (n=12)
  - wooded_tiles_in_reach: median 111.50 mean 222.75 (n=12)
- on: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 3.65 mean 6.12 (n=12)
  - fuel_short_days_all: median 485.50 mean 532.00 (n=12)
  - fuel_short_days_last_year: median 128.00 mean 128.83 (n=12)
  - timber_in_reach: median 13654.00 mean 28396.42 (n=12)
  - timber_on_map: median 34388.50 mean 58184.17 (n=12)
  - woodcutters: median 0.50 mean 1.17 (n=12)
  - wooded_tiles_in_reach: median 107.00 mean 220.33 (n=12)

# NATURAL (arrivals=0): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.2187 | 0.2585 | +18% | 0.7046 | 0.7309 |
| balanced_s1 | 0.0791 | 0.0748 | -5% | 0.3909 | 0.3819 |
| balanced_s2 | 0.0245 | 0.0245 | +0% | 0.0000 | 0.0000 |
| balanced_s3 | 0.2416 | 0.0870 | -64% | 0.3551 | 0.1059 |
| fertile_valley_s0 | 0.1809 | 0.1167 | -35% | 0.6870 | 0.4338 |
| fertile_valley_s1 | 0.0409 | 0.0364 | -11% | 0.0737 | 0.0659 |
| fertile_valley_s2 | 0.0259 | 0.0128 | -51% | 0.1038 | 0.0358 |
| fertile_valley_s3 | 0.0189 | 0.0912 | +383% | 0.0000 | 0.1183 |
| forested_s0 | 0.0127 | 0.0072 | -43% | 0.0762 | 0.0354 |
| forested_s1 | 0.0168 | 0.1024 | +508% | 0.0000 | 0.2044 |
| forested_s2 | 0.0766 | 0.0726 | -5% | 0.2842 | 0.2935 |
| forested_s3 | 0.1540 | 0.0636 | -59% | 0.1804 | 0.0960 |

Shortfall: on higher 3 / lower 8 / tied 1; median paired change -0.0043; median relative change -8.1%; sign p=0.227 (n=12). Median off 0.0587 on 0.0737 (ratio of medians +25.5%)
Cold family-days per family-day winters 2-6: on higher 4 / lower 7 / tied 1; median paired -0.0084; p=0.549; median off 0.142 on 0.112

## 2. Price against a short store (store under 10 days of need)

| town | arm | months | above base | share | mean gap to base |
|---|---|---|---|---|---|
| balanced_s0 | off | 42 | 0 | 0% | -0.702 |
| balanced_s1 | off | 9 | 0 | 0% | -1.373 |
| balanced_s2 | off | 19 | 0 | 0% | -0.623 |
| balanced_s3 | off | 29 | 0 | 0% | +0.000 |
| fertile_valley_s0 | off | 36 | 0 | 0% | -0.542 |
| fertile_valley_s1 | off | 17 | 4 | 24% | -0.696 |
| fertile_valley_s2 | off | 3 | 0 | 0% | -1.260 |
| fertile_valley_s3 | off | 9 | 0 | 0% | +0.000 |
| forested_s0 | off | 7 | 0 | 0% | -1.050 |
| forested_s1 | off | 4 | 0 | 0% | +0.000 |
| forested_s2 | off | 7 | 0 | 0% | -0.796 |
| forested_s3 | off | 10 | 0 | 0% | -0.735 |
| balanced_s0 | on | 48 | 0 | 0% | -0.949 |
| balanced_s1 | on | 9 | 0 | 0% | -1.353 |
| balanced_s2 | on | 19 | 0 | 0% | -0.657 |
| balanced_s3 | on | 27 | 1 | 4% | -1.207 |
| fertile_valley_s0 | on | 27 | 0 | 0% | -0.878 |
| fertile_valley_s1 | on | 16 | 0 | 0% | -1.084 |
| fertile_valley_s2 | on | 8 | 0 | 0% | -1.080 |
| fertile_valley_s3 | on | 29 | 0 | 0% | -1.011 |
| forested_s0 | on | 5 | 0 | 0% | -1.164 |
| forested_s1 | on | 16 | 0 | 0% | -0.988 |
| forested_s2 | on | 7 | 0 | 0% | -1.090 |
| forested_s3 | on | 11 | 0 | 0% | -1.127 |

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.568 (median -0.540, n=192 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -1.007 (median -1.170, n=222 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 245; months with work demand 68. All months: median price 0.250, recomputed-with-work 0.266, paying-only 0.193.
- Months with work demand: median price 0.180, with-work 0.261, paying-only 0.000; with-work above paying-only in 68 of 68.
- Short-store months (n=63): with-work above base in 2%, paying-only above base in 0%.

## 3. Plans that were real choices

- off: gap family-months 4799; two or more ways open 936 (19.5%); of those not draw 186 (19.9%); of all gap months, not-draw-and-multi 3.9%.
  plans (all gap months): {'make': 158, 'buy': 31, 'work': 0, 'draw': 4610}; plans among the multi-open months: {'make': 158, 'buy': 28, 'work': 0, 'draw': 750} (largest single way 80%); ways open (family-months): {'make': 620, 'buy': 370, 'work': 0, 'draw': 4799}
- on: gap family-months 5227; two or more ways open 1134 (21.7%); of those not draw 284 (25.0%); of all gap months, not-draw-and-multi 5.4%.
  plans (all gap months): {'make': 154, 'buy': 39, 'work': 106, 'draw': 4928}; plans among the multi-open months: {'make': 154, 'buy': 32, 'work': 98, 'draw': 850} (largest single way 75%); ways open (family-months): {'make': 690, 'buy': 292, 'work': 244, 'draw': 5227}
  work open in the reckoning 244 (4.7% of gap months); open but not planned as work 154

## 4. Calibration, months 6-11 (on and off)

- off: promised 20574 received 25656 ratio 0.80
- on: promised 22683 received 28702 ratio 0.79

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 26.79 | 35.41 | 1.20 | 2.74 | 16 | 15 | 956 | 706 |
| balanced_s1 | 29.87 | 30.02 | 3.81 | 3.08 | 61 | 59 | 4903 | 4901 |
| balanced_s2 | 10.72 | 10.72 | 1.74 | 1.74 | 33 | 33 | 4554 | 4554 |
| balanced_s3 | 90.75 | 34.60 | 0.00 | 0.39 | 86 | 83 | 9955 | 9014 |
| fertile_valley_s0 | 3.14 | 5.56 | 5.41 | 7.45 | 0 | 4 | 756 | 1385 |
| fertile_valley_s1 | 43.82 | 55.98 | 0.00 | 0.00 | 101 | 102 | 6570 | 6785 |
| fertile_valley_s2 | 13.31 | 20.14 | 0.68 | 2.01 | 95 | 72 | 3851 | 4410 |
| fertile_valley_s3 | 12.97 | 91.63 | 1.18 | 0.00 | 26 | 109 | 3990 | 8430 |
| forested_s0 | 34.85 | 34.31 | 0.00 | 0.00 | 58 | 67 | 3610 | 4556 |
| forested_s1 | 40.59 | 22.87 | 0.00 | 0.00 | 93 | 53 | 7967 | 7316 |
| forested_s2 | 33.17 | 32.52 | 6.79 | 7.03 | 40 | 37 | 3781 | 3930 |
| forested_s3 | 31.28 | 21.73 | 0.39 | 1.41 | 68 | 23 | 8193 | 6508 |

Food at winter's end (per person, winters 2-6): median paired relative change +0.3% (on higher 6 / lower 5 / tied 1, p=1.000; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 6 towns, lower 2, tied 4 (target not higher in more than 8 of 12), p=0.289; pooled off 1.77 on 2.15
People y6: sum 677 -> 657 (-3.0%; target no worse than -5%); towns extinct off 1 on 0; paired on higher/lower: (4, 7, 1), p=0.549
Towns >5% lower with on: [('balanced_s0', 16, 15), ('fertile_valley_s2', 95, 72), ('forested_s1', 93, 53), ('forested_s2', 40, 37), ('forested_s3', 68, 23)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 59087 -> 62495 (+5.8%; target no worse than -15%); median paired relative +1.6%

## 6. Work readings (on arm)

- contracts: new 57, changed camp 9, lapsed (family still here) 52, family gone 0 (family-months in contract: 100)
- refusals by cause (work way out for gap family-months; a family with several camps asked counts each camp's reason): {'own_work_worth': 8753, 'no_camp': 446, 'clash': 61, 'coin_minded': 48, 'no_holding': 36, 'insular': 29, 'no_home': 14, 'cutter': 3, 'low_score': 1}
- hand's share: median 0.65, quartiles 0.50-0.87, min 0.46 max 1.00 (n=100 contract-months); share under 0.2: 0%
- community food spent buying wood (WinterOptions food_for_bought, summed): 0
- winter-ish months, years 2-5 (n=192 town-months): mean contracts 0.14, mean live camps 1.81, mean slots 3.61, mean cold side-time families 2.51, mean gap side-time families 9.06; months with every slot taken 2; months with more cold side-time families than contracts 56
- fill: contracts / slots in those months: 4%; contracts / cold side-time families: 6%
- all months: contracts / slots 4%; contracts / cold side-time families 17%

Autumn plans by value held (on arm, family-months with a gap, plan counts):

| key | make | buy | work | draw | work share |
|---|---|---|---|---|---|
| common_stores:held | 1 | 1 | 0 | 75 | 0% |
| common_stores:not | 38 | 44 | 19 | 1351 | 1% |
| hands_on:held | 22 | 1 | 5 | 237 | 2% |
| hands_on:not | 17 | 44 | 14 | 1189 | 1% |
| self_reliant:held | 15 | 15 | 5 | 400 | 1% |
| self_reliant:not | 24 | 30 | 14 | 1026 | 1% |
| stance:hoards | 1 | 22 | 0 | 399 | 0% |
| stance:ordinary | 26 | 10 | 12 | 877 | 1% |
| stance:proud | 12 | 13 | 7 | 150 | 4% |

Cost (END line, cost_ms; wall-clock, differs run to run; machine is shared):
- off: day mean last 30 days: median 40 ms (n=12); day max in last 30 (the month day): median 537 ms; month-roll day at every monthly sample: median 177 ms, mean 282 ms, p90 689 ms (n=862)
- on: day mean last 30 days: median 42 ms (n=12); day max in last 30 (the month day): median 596 ms; month-roll day at every monthly sample: median 225 ms, mean 298 ms, p90 697 ms (n=864)

Standing timber and camps at the end (END.woods) per arm:
- off: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 11.35 mean 10.30 (n=12)
  - fuel_short_days_all: median 154.50 mean 214.67 (n=12)
  - fuel_short_days_last_year: median 72.50 mean 82.25 (n=12)
  - timber_in_reach: median 13806.50 mean 29708.75 (n=12)
  - timber_on_map: median 34803.50 mean 59746.83 (n=12)
  - woodcutters: median 1.50 mean 1.50 (n=12)
  - wooded_tiles_in_reach: median 111.50 mean 232.25 (n=12)
- on: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 11.25 mean 10.19 (n=12)
  - fuel_short_days_all: median 183.00 mean 199.08 (n=12)
  - fuel_short_days_last_year: median 54.00 mean 56.83 (n=12)
  - timber_in_reach: median 13239.00 mean 29151.92 (n=12)
  - timber_on_map: median 34212.00 mean 59084.00 (n=12)
  - woodcutters: median 2.00 mean 1.75 (n=12)
  - wooded_tiles_in_reach: median 105.50 mean 227.42 (n=12)
