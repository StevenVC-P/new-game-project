# WOOD5 digest: A (off column) vs B (on column)


# BOOM (arrivals=4): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.2239 | 0.2130 | -5% | 0.6578 | 0.6716 |
| balanced_s1 | 0.1019 | 0.1046 | +3% | 0.6318 | 0.6367 |
| balanced_s2 | 0.2812 | 0.2747 | -2% | 0.6086 | 0.5909 |
| balanced_s3 | 0.2299 | 0.2178 | -5% | 0.6197 | 0.6244 |
| fertile_valley_s0 | 0.1925 | 0.1885 | -2% | 0.7863 | 0.7860 |
| fertile_valley_s1 | 0.1645 | 0.1774 | +8% | 0.5713 | 0.6285 |
| fertile_valley_s2 | 0.0847 | 0.0844 | -0% | 0.3454 | 0.3437 |
| fertile_valley_s3 | 0.1932 | 0.1615 | -16% | 0.5252 | 0.4818 |
| forested_s0 | 0.1015 | 0.1008 | -1% | 0.5367 | 0.5349 |
| forested_s1 | 0.1387 | 0.1346 | -3% | 0.4066 | 0.4117 |
| forested_s2 | 0.0073 | 0.0073 | +0% | 0.0043 | 0.0043 |
| forested_s3 | 0.2196 | 0.2329 | +6% | 0.4096 | 0.4771 |

Shortfall: on higher 3 / lower 8 / tied 1; median paired change -0.0024; median relative change -1.4%; sign p=0.227 (n=12). Median off 0.1785 on 0.1695 (ratio of medians -5.1%)
Cold family-days per family-day winters 2-6: on higher 6 / lower 5 / tied 1; median paired 0.0024; p=1.000; median off 0.554 on 0.563

## 2. Price against a short store (store under 10 days of need)

| town | arm | months | above base | share | mean gap to base |
|---|---|---|---|---|---|
| balanced_s0 | off | 33 | 8 | 24% | -0.188 |
| balanced_s1 | off | 13 | 3 | 23% | -0.912 |
| balanced_s2 | off | 48 | 0 | 0% | -1.159 |
| balanced_s3 | off | 41 | 0 | 0% | -1.067 |
| fertile_valley_s0 | off | 36 | 0 | 0% | -0.773 |
| fertile_valley_s1 | off | 23 | 0 | 0% | -1.217 |
| fertile_valley_s2 | off | 9 | 0 | 0% | -1.403 |
| fertile_valley_s3 | off | 33 | 1 | 3% | -1.232 |
| forested_s0 | off | 15 | 0 | 0% | -1.374 |
| forested_s1 | off | 26 | 0 | 0% | -1.230 |
| forested_s2 | off | 4 | 0 | 0% | -1.388 |
| forested_s3 | off | 50 | 0 | 0% | -1.112 |
| balanced_s0 | on | 48 | 1 | 2% | -0.863 |
| balanced_s1 | on | 13 | 0 | 0% | -1.033 |
| balanced_s2 | on | 47 | 16 | 34% | -0.730 |
| balanced_s3 | on | 41 | 0 | 0% | -1.161 |
| fertile_valley_s0 | on | 35 | 7 | 20% | -0.499 |
| fertile_valley_s1 | on | 25 | 0 | 0% | -1.202 |
| fertile_valley_s2 | on | 9 | 0 | 0% | -1.390 |
| fertile_valley_s3 | on | 33 | 1 | 3% | -1.209 |
| forested_s0 | on | 15 | 0 | 0% | -1.383 |
| forested_s1 | on | 28 | 0 | 0% | -1.168 |
| forested_s2 | on | 4 | 0 | 0% | -1.388 |
| forested_s3 | on | 56 | 14 | 25% | -0.501 |

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -1.028 (median -1.240, n=331 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.915 (median -1.160, n=354 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 445; months with work demand 292. All months: median price 0.180, recomputed-with-work 0.285, paying-only 0.176.
- Months with work demand: median price 0.170, with-work 0.235, paying-only 0.000; with-work above paying-only in 292 of 292.
- Short-store months (n=191): with-work above base in 9%, paying-only above base in 8%.

## 3. Plans that were real choices

- off: gap family-months 15365; two or more ways open 4398 (28.6%); of those not draw 1347 (30.6%); of all gap months, not-draw-and-multi 8.8%.
  plans (all gap months): {'make': 867, 'buy': 54, 'work': 477, 'draw': 13967}; plans among the multi-open months: {'make': 867, 'buy': 43, 'work': 437, 'draw': 3051} (largest single way 69%); ways open (family-months): {'make': 3276, 'buy': 275, 'work': 1060, 'draw': 15365}
- on: gap family-months 15364; two or more ways open 4597 (29.9%); of those not draw 1413 (30.7%); of all gap months, not-draw-and-multi 9.2%.
  plans (all gap months): {'make': 753, 'buy': 38, 'work': 701, 'draw': 13872}; plans among the multi-open months: {'make': 753, 'buy': 28, 'work': 632, 'draw': 3184} (largest single way 69%); ways open (family-months): {'make': 2985, 'buy': 254, 'work': 1686, 'draw': 15364}
  work open in the reckoning 1686 (11.0% of gap months); open but not planned as work 1079

## 4. Calibration, months 6-11 (on and off)

- off: promised 34359 received 38394 ratio 0.89
- on: promised 33656 received 37673 ratio 0.89

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 6.17 | 1.92 | 6.45 | 5.63 | 15 | 39 | 1618 | 1626 |
| balanced_s1 | 10.41 | 9.01 | 8.64 | 10.51 | 138 | 115 | 5273 | 4182 |
| balanced_s2 | 4.12 | 7.76 | 11.41 | 11.19 | 0 | 11 | 5469 | 5780 |
| balanced_s3 | 17.07 | 7.76 | 18.60 | 18.39 | 2 | 13 | 6322 | 6758 |
| fertile_valley_s0 | 0.76 | 0.57 | 4.63 | 4.09 | 42 | 32 | 1756 | 1864 |
| fertile_valley_s1 | 6.70 | 6.65 | 12.36 | 13.18 | 34 | 39 | 5639 | 5285 |
| fertile_valley_s2 | 10.21 | 13.20 | 0.66 | 0.64 | 361 | 377 | 7666 | 7703 |
| fertile_valley_s3 | 4.28 | 3.40 | 17.53 | 19.48 | 15 | 8 | 6682 | 6400 |
| forested_s0 | 18.17 | 18.16 | 4.59 | 4.78 | 312 | 299 | 8017 | 8011 |
| forested_s1 | 5.36 | 4.97 | 7.89 | 7.75 | 20 | 5 | 3520 | 3230 |
| forested_s2 | 7.35 | 7.35 | 9.46 | 9.46 | 163 | 163 | 11024 | 11024 |
| forested_s3 | 3.60 | 3.20 | 8.12 | 8.00 | 9 | 11 | 4821 | 3860 |

Food at winter's end (per person, winters 2-6): median paired relative change -9.2% (on higher 2 / lower 9 / tied 1, p=0.065; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 4 towns, lower 7, tied 1 (target not higher in more than 8 of 12), p=0.549; pooled off 9.19 on 9.42
People y6: sum 1111 -> 1112 (+0.1%; target no worse than -5%); towns extinct off 1 on 0; paired on higher/lower: (6, 5, 1), p=1.000
Towns >5% lower with on: [('balanced_s1', 138, 115), ('fertile_valley_s0', 42, 32), ('fertile_valley_s3', 15, 8), ('forested_s1', 20, 5)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 67806 -> 65724 (-3.1%; target no worse than -15%); median paired relative -0.0%

## 6. Work readings (on arm)

- contracts: new 384, changed camp 96, lapsed (family still here) 364, family gone 10 (family-months in contract: 639)
- refusals by cause (work way out for gap family-months; a family with several camps asked counts each camp's reason): {'own_work_worth': 25996, 'no_camp': 2701, 'clash': 364, 'insular': 335, 'coin_minded': 297, 'cutter': 49, 'no_route': 36, 'no_holding': 27, 'no_home': 2}
- hand's share: median 0.69, quartiles 0.53-0.83, min 0.48 max 1.00 (n=639 contract-months); share under 0.2: 0%
- community food spent buying wood (WinterOptions food_for_bought, summed): 0
- winter-ish months, years 2-5 (n=192 town-months): mean contracts 1.16, mean live camps 2.24, mean slots 4.49, mean cold side-time families 19.11, mean gap side-time families 28.05; months with every slot taken 8; months with more cold side-time families than contracts 143
- fill: contracts / slots in those months: 26%; contracts / cold side-time families: 6%
- all months: contracts / slots 18%; contracts / cold side-time families 12%

Autumn plans by value held (on arm, family-months with a gap, plan counts):

| key | make | buy | work | draw | work share |
|---|---|---|---|---|---|
| common_stores:held | 2 | 0 | 4 | 373 | 1% |
| common_stores:not | 206 | 40 | 171 | 3565 | 4% |
| hands_on:held | 57 | 9 | 43 | 619 | 6% |
| hands_on:not | 151 | 31 | 132 | 3319 | 4% |
| self_reliant:held | 35 | 3 | 28 | 611 | 4% |
| self_reliant:not | 173 | 37 | 147 | 3327 | 4% |
| stance:hoards | 20 | 40 | 16 | 865 | 2% |
| stance:ordinary | 144 | 0 | 134 | 2716 | 4% |
| stance:proud | 44 | 0 | 25 | 357 | 6% |

Cost (END line, cost_ms; wall-clock, differs run to run; machine is shared):
- off: day mean last 30 days: median 38 ms (n=12); day max in last 30 (the month day): median 704 ms; month-roll day at every monthly sample: median 750 ms, mean 2228 ms, p90 5589 ms (n=864)
- on: day mean last 30 days: median 40 ms (n=12); day max in last 30 (the month day): median 630 ms; month-roll day at every monthly sample: median 954 ms, mean 2723 ms, p90 6415 ms (n=864)

Standing timber and camps at the end (END.woods) per arm:
- off: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 3.65 mean 6.12 (n=12)
  - fuel_short_days_all: median 485.50 mean 532.00 (n=12)
  - fuel_short_days_last_year: median 128.00 mean 128.83 (n=12)
  - timber_in_reach: median 13654.00 mean 28396.42 (n=12)
  - timber_on_map: median 34388.50 mean 58184.17 (n=12)
  - woodcutters: median 0.50 mean 1.17 (n=12)
  - wooded_tiles_in_reach: median 107.00 mean 220.33 (n=12)
- on: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 8.95 mean 8.22 (n=12)
  - fuel_short_days_all: median 558.50 mean 563.25 (n=12)
  - fuel_short_days_last_year: median 126.00 mean 128.92 (n=12)
  - timber_in_reach: median 13731.00 mean 28514.83 (n=12)
  - timber_on_map: median 34553.50 mean 58334.33 (n=12)
  - woodcutters: median 1.00 mean 1.33 (n=12)
  - wooded_tiles_in_reach: median 107.50 mean 221.50 (n=12)
