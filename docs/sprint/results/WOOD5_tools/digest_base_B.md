# WOOD5 digest: base (off column) vs B (on column)


# BOOM (arrivals=4): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.1764 | 0.2130 | +21% | 0.6365 | 0.6716 |
| balanced_s1 | 0.0110 | 0.1046 | +851% | 0.0302 | 0.6367 |
| balanced_s2 | 0.2311 | 0.2747 | +19% | 0.5541 | 0.5909 |
| balanced_s3 | 0.1779 | 0.2178 | +22% | 0.4158 | 0.6244 |
| fertile_valley_s0 | 0.2061 | 0.1885 | -9% | 0.7742 | 0.7860 |
| fertile_valley_s1 | 0.1663 | 0.1774 | +7% | 0.6031 | 0.6285 |
| fertile_valley_s2 | 0.0963 | 0.0844 | -12% | 0.4136 | 0.3437 |
| fertile_valley_s3 | 0.1762 | 0.1615 | -8% | 0.5880 | 0.4818 |
| forested_s0 | 0.0946 | 0.1008 | +7% | 0.5018 | 0.5349 |
| forested_s1 | 0.1453 | 0.1346 | -7% | 0.4051 | 0.4117 |
| forested_s2 | 0.0936 | 0.0073 | -92% | 0.3922 | 0.0043 |
| forested_s3 | 0.2093 | 0.2329 | +11% | 0.4231 | 0.4771 |

Shortfall: on higher 7 / lower 5 / tied 0; median paired change 0.0087; median relative change +6.6%; sign p=0.774 (n=12). Median off 0.1712 on 0.1695 (ratio of medians -1.0%)
Cold family-days per family-day winters 2-6: on higher 9 / lower 3 / tied 0; median paired 0.0292; p=0.146; median off 0.462 on 0.563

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

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.757 (median -1.070, n=283 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.915 (median -1.160, n=354 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 445; months with work demand 292. All months: median price 0.180, recomputed-with-work 0.285, paying-only 0.176.
- Months with work demand: median price 0.170, with-work 0.235, paying-only 0.000; with-work above paying-only in 292 of 292.
- Short-store months (n=191): with-work above base in 9%, paying-only above base in 8%.

## 3. Plans that were real choices

- off: gap family-months 13065; two or more ways open 2367 (18.1%); of those not draw 681 (28.8%); of all gap months, not-draw-and-multi 5.2%.
  plans (all gap months): {'make': 662, 'buy': 30, 'work': 0, 'draw': 12373}; plans among the multi-open months: {'make': 662, 'buy': 19, 'work': 0, 'draw': 1686} (largest single way 71%); ways open (family-months): {'make': 2130, 'buy': 279, 'work': 0, 'draw': 13065}
- on: gap family-months 15364; two or more ways open 4597 (29.9%); of those not draw 1413 (30.7%); of all gap months, not-draw-and-multi 9.2%.
  plans (all gap months): {'make': 753, 'buy': 38, 'work': 701, 'draw': 13872}; plans among the multi-open months: {'make': 753, 'buy': 28, 'work': 632, 'draw': 3184} (largest single way 69%); ways open (family-months): {'make': 2985, 'buy': 254, 'work': 1686, 'draw': 15364}
  work open in the reckoning 1686 (11.0% of gap months); open but not planned as work 1079

## 4. Calibration, months 6-11 (on and off)

- off: promised 31495 received 35855 ratio 0.88
- on: promised 33656 received 37673 ratio 0.89

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 2.13 | 1.92 | 9.63 | 5.63 | 0 | 39 | 1753 | 1626 |
| balanced_s1 | 14.90 | 9.01 | 1.35 | 10.51 | 181 | 115 | 5331 | 4182 |
| balanced_s2 | 4.13 | 7.76 | 10.17 | 11.19 | 28 | 11 | 7936 | 5780 |
| balanced_s3 | 8.94 | 7.76 | 13.76 | 18.39 | 15 | 13 | 5875 | 6758 |
| fertile_valley_s0 | 1.16 | 0.57 | 3.25 | 4.09 | 39 | 32 | 1008 | 1864 |
| fertile_valley_s1 | 6.34 | 6.65 | 13.31 | 13.18 | 28 | 39 | 5247 | 5285 |
| fertile_valley_s2 | 8.27 | 13.20 | 0.73 | 0.64 | 304 | 377 | 6383 | 7703 |
| fertile_valley_s3 | 1.77 | 3.40 | 14.17 | 19.48 | 1 | 8 | 3916 | 6400 |
| forested_s0 | 17.95 | 18.16 | 7.35 | 4.78 | 286 | 299 | 8097 | 8011 |
| forested_s1 | 6.51 | 4.97 | 12.34 | 7.75 | 17 | 5 | 3345 | 3230 |
| forested_s2 | 3.87 | 7.35 | 7.78 | 9.46 | 105 | 163 | 4086 | 11024 |
| forested_s3 | 7.45 | 3.20 | 5.57 | 8.00 | 75 | 11 | 10468 | 3860 |

Food at winter's end (per person, winters 2-6): median paired relative change -4.2% (on higher 6 / lower 6 / tied 0, p=1.000; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 7 towns, lower 5, tied 0 (target not higher in more than 8 of 12), p=0.774; pooled off 8.28 on 9.42
People y6: sum 1079 -> 1112 (+3.1%; target no worse than -5%); towns extinct off 1 on 0; paired on higher/lower: (6, 6, 0), p=1.000
Towns >5% lower with on: [('balanced_s1', 181, 115), ('balanced_s2', 28, 11), ('balanced_s3', 15, 13), ('fertile_valley_s0', 39, 32), ('forested_s1', 17, 5), ('forested_s3', 75, 11)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 63445 -> 65724 (+3.6%; target no worse than -15%); median paired relative -0.2%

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
- off: day mean last 30 days: median 50 ms (n=12); day max in last 30 (the month day): median 781 ms; month-roll day at every monthly sample: median 719 ms, mean 1622 ms, p90 3136 ms (n=848)
- on: day mean last 30 days: median 40 ms (n=12); day max in last 30 (the month day): median 630 ms; month-roll day at every monthly sample: median 954 ms, mean 2723 ms, p90 6415 ms (n=864)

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
  - felling_distance_median: median 8.95 mean 8.22 (n=12)
  - fuel_short_days_all: median 558.50 mean 563.25 (n=12)
  - fuel_short_days_last_year: median 126.00 mean 128.92 (n=12)
  - timber_in_reach: median 13731.00 mean 28514.83 (n=12)
  - timber_on_map: median 34553.50 mean 58334.33 (n=12)
  - woodcutters: median 1.00 mean 1.33 (n=12)
  - wooded_tiles_in_reach: median 107.50 mean 221.50 (n=12)
