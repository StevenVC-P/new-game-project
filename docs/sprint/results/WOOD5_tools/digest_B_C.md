# WOOD5 digest: B (off column) vs C (on column)


# BOOM (arrivals=4): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.2130 | 0.1924 | -10% | 0.6716 | 0.6430 |
| balanced_s1 | 0.1046 | 0.1047 | +0% | 0.6367 | 0.6242 |
| balanced_s2 | 0.2747 | 0.2489 | -9% | 0.5909 | 0.5866 |
| balanced_s3 | 0.2178 | 0.1585 | -27% | 0.6244 | 0.4831 |
| fertile_valley_s0 | 0.1885 | 0.1359 | -28% | 0.7860 | 0.5552 |
| fertile_valley_s1 | 0.1774 | 0.1615 | -9% | 0.6285 | 0.5401 |
| fertile_valley_s2 | 0.0844 | 0.1032 | +22% | 0.3437 | 0.4389 |
| fertile_valley_s3 | 0.1615 | 0.2220 | +37% | 0.4818 | 0.6457 |
| forested_s0 | 0.1008 | 0.1030 | +2% | 0.5349 | 0.5501 |
| forested_s1 | 0.1346 | 0.1625 | +21% | 0.4117 | 0.5470 |
| forested_s2 | 0.0073 | 0.1258 | +1623% | 0.0043 | 0.4636 |
| forested_s3 | 0.2329 | 0.1081 | -54% | 0.4771 | 0.2219 |

Shortfall: on higher 6 / lower 6 / tied 0; median paired change -0.0079; median relative change -4.4%; sign p=1.000 (n=12). Median off 0.1695 on 0.1472 (ratio of medians -13.2%)
Cold family-days per family-day winters 2-6: on higher 5 / lower 7 / tied 0; median paired -0.0084; p=0.774; median off 0.563 on 0.549

## 2. Price against a short store (store under 10 days of need)

| town | arm | months | above base | share | mean gap to base |
|---|---|---|---|---|---|
| balanced_s0 | off | 48 | 1 | 2% | -0.863 |
| balanced_s1 | off | 13 | 0 | 0% | -1.033 |
| balanced_s2 | off | 47 | 16 | 34% | -0.730 |
| balanced_s3 | off | 41 | 0 | 0% | -1.161 |
| fertile_valley_s0 | off | 35 | 7 | 20% | -0.499 |
| fertile_valley_s1 | off | 25 | 0 | 0% | -1.202 |
| fertile_valley_s2 | off | 9 | 0 | 0% | -1.390 |
| fertile_valley_s3 | off | 33 | 1 | 3% | -1.209 |
| forested_s0 | off | 15 | 0 | 0% | -1.383 |
| forested_s1 | off | 28 | 0 | 0% | -1.168 |
| forested_s2 | off | 4 | 0 | 0% | -1.388 |
| forested_s3 | off | 56 | 14 | 25% | -0.501 |
| balanced_s0 | on | 33 | 0 | 0% | -0.780 |
| balanced_s1 | on | 11 | 1 | 9% | -0.627 |
| balanced_s2 | on | 45 | 2 | 4% | -0.808 |
| balanced_s3 | on | 38 | 1 | 3% | -0.896 |
| fertile_valley_s0 | on | 32 | 0 | 0% | -0.917 |
| fertile_valley_s1 | on | 17 | 0 | 0% | -0.979 |
| fertile_valley_s2 | on | 8 | 0 | 0% | -0.971 |
| fertile_valley_s3 | on | 33 | 1 | 3% | -0.942 |
| forested_s0 | on | 9 | 0 | 0% | -0.763 |
| forested_s1 | on | 31 | 2 | 6% | -0.702 |
| forested_s2 | on | 10 | 0 | 0% | -0.775 |
| forested_s3 | on | 38 | 8 | 21% | -0.269 |

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.915 (median -1.160, n=354 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.769 (median -0.920, n=305 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 412; months with work demand 321. All months: median price 0.430, recomputed-with-work 0.793, paying-only 0.000.
- Months with work demand: median price 0.480, with-work 0.891, paying-only 0.000; with-work above paying-only in 321 of 321.
- Short-store months (n=132): with-work above base in 33%, paying-only above base in 16%.

## 3. Plans that were real choices

- off: gap family-months 15364; two or more ways open 4597 (29.9%); of those not draw 1413 (30.7%); of all gap months, not-draw-and-multi 9.2%.
  plans (all gap months): {'make': 753, 'buy': 38, 'work': 701, 'draw': 13872}; plans among the multi-open months: {'make': 753, 'buy': 28, 'work': 632, 'draw': 3184} (largest single way 69%); ways open (family-months): {'make': 2985, 'buy': 254, 'work': 1686, 'draw': 15364}
- on: gap family-months 19757; two or more ways open 6334 (32.1%); of those not draw 2046 (32.3%); of all gap months, not-draw-and-multi 10.4%.
  plans (all gap months): {'make': 615, 'buy': 34, 'work': 1506, 'draw': 17602}; plans among the multi-open months: {'make': 615, 'buy': 20, 'work': 1411, 'draw': 4288} (largest single way 68%); ways open (family-months): {'make': 2489, 'buy': 267, 'work': 4310, 'draw': 19757}
  work open in the reckoning 4310 (21.8% of gap months); open but not planned as work 2928

## 4. Calibration, months 6-11 (on and off)

- off: promised 33656 received 37673 ratio 0.89
- on: promised 43330 received 48232 ratio 0.90

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 1.92 | 6.61 | 5.63 | 13.08 | 39 | 21 | 1626 | 4298 |
| balanced_s1 | 9.01 | 20.72 | 10.51 | 13.03 | 115 | 154 | 4182 | 7306 |
| balanced_s2 | 7.76 | 2.20 | 11.19 | 13.59 | 11 | 6 | 5780 | 7776 |
| balanced_s3 | 7.76 | 7.67 | 18.39 | 22.46 | 13 | 0 | 6758 | 5176 |
| fertile_valley_s0 | 0.57 | 2.67 | 4.09 | 3.28 | 32 | 9 | 1864 | 1283 |
| fertile_valley_s1 | 6.65 | 9.64 | 13.18 | 9.48 | 39 | 83 | 5285 | 7953 |
| fertile_valley_s2 | 13.20 | 9.09 | 0.64 | 0.64 | 377 | 369 | 7703 | 6634 |
| fertile_valley_s3 | 3.40 | 6.13 | 19.48 | 14.39 | 8 | 18 | 6400 | 6973 |
| forested_s0 | 18.16 | 22.48 | 4.78 | 5.73 | 299 | 302 | 8011 | 7747 |
| forested_s1 | 4.97 | 3.29 | 7.75 | 11.08 | 5 | 0 | 3230 | 3207 |
| forested_s2 | 7.35 | 11.88 | 9.46 | 7.50 | 163 | 255 | 11024 | 9311 |
| forested_s3 | 3.20 | 8.92 | 8.00 | 6.88 | 11 | 119 | 3860 | 9701 |

Food at winter's end (per person, winters 2-6): median paired relative change +53.3% (on higher 8 / lower 4 / tied 0, p=0.388; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 6 towns, lower 6, tied 0 (target not higher in more than 8 of 12), p=1.000; pooled off 9.42 on 10.09
People y6: sum 1112 -> 1336 (+20.1%; target no worse than -5%); towns extinct off 0 on 2; paired on higher/lower: (6, 6, 0), p=1.000
Towns >5% lower with on: [('balanced_s0', 39, 21), ('balanced_s2', 11, 6), ('balanced_s3', 13, 0), ('fertile_valley_s0', 32, 9), ('forested_s1', 5, 0)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 65724 -> 77365 (+17.7%; target no worse than -15%); median paired relative +4.1%

## 6. Work readings (on arm)

- contracts: new 794, changed camp 194, lapsed (family still here) 761, family gone 11 (family-months in contract: 1325)
- refusals by cause (work way out for gap family-months; a family with several camps asked counts each camp's reason): {'own_work_worth': 33538, 'no_camp': 2341, 'clash': 879, 'insular': 300, 'coin_minded': 290, 'cutter': 51, 'no_holding': 44, 'low_score': 13, 'no_home': 2}
- hand's share: median 0.66, quartiles 0.53-0.81, min 0.36 max 1.00 (n=1325 contract-months); share under 0.2: 0%
- community food spent buying wood (WinterOptions food_for_bought, summed): 13375
- winter-ish months, years 2-5 (n=192 town-months): mean contracts 2.37, mean live camps 2.87, mean slots 5.74, mean cold side-time families 27.84, mean gap side-time families 37.28; months with every slot taken 28; months with more cold side-time families than contracts 135
- fill: contracts / slots in those months: 41%; contracts / cold side-time families: 9%
- all months: contracts / slots 30%; contracts / cold side-time families 18%

Autumn plans by value held (on arm, family-months with a gap, plan counts):

| key | make | buy | work | draw | work share |
|---|---|---|---|---|---|
| common_stores:held | 5 | 0 | 26 | 539 | 5% |
| common_stores:not | 173 | 49 | 391 | 4466 | 8% |
| hands_on:held | 56 | 6 | 118 | 808 | 12% |
| hands_on:not | 122 | 43 | 299 | 4197 | 6% |
| self_reliant:held | 31 | 4 | 72 | 795 | 8% |
| self_reliant:not | 147 | 45 | 345 | 4210 | 7% |
| stance:hoards | 6 | 40 | 43 | 1128 | 4% |
| stance:ordinary | 139 | 9 | 319 | 3465 | 8% |
| stance:proud | 33 | 0 | 55 | 412 | 11% |

Cost (END line, cost_ms; wall-clock, differs run to run; machine is shared):
- off: day mean last 30 days: median 40 ms (n=12); day max in last 30 (the month day): median 630 ms; month-roll day at every monthly sample: median 954 ms, mean 2723 ms, p90 6415 ms (n=864)
- on: day mean last 30 days: median 126 ms (n=12); day max in last 30 (the month day): median 1872 ms; month-roll day at every monthly sample: median 1301 ms, mean 4015 ms, p90 10864 ms (n=864)

Standing timber and camps at the end (END.woods) per arm:
- off: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 8.95 mean 8.22 (n=12)
  - fuel_short_days_all: median 558.50 mean 563.25 (n=12)
  - fuel_short_days_last_year: median 126.00 mean 128.92 (n=12)
  - timber_in_reach: median 13731.00 mean 28514.83 (n=12)
  - timber_on_map: median 34553.50 mean 58334.33 (n=12)
  - woodcutters: median 1.00 mean 1.33 (n=12)
  - wooded_tiles_in_reach: median 107.50 mean 221.50 (n=12)
- on: keys ['felling_distance_median', 'fuel_short_days_all', 'fuel_short_days_last_year', 'timber_in_reach', 'timber_on_map', 'woodcutters', 'wooded_tiles_in_reach']
  - felling_distance_median: median 0.00 mean 5.91 (n=12)
  - fuel_short_days_all: median 531.50 mean 517.58 (n=12)
  - fuel_short_days_last_year: median 99.00 mean 145.00 (n=12)
  - timber_in_reach: median 11106.50 mean 26690.83 (n=12)
  - timber_on_map: median 31725.00 mean 56446.58 (n=12)
  - woodcutters: median 0.00 mean 1.67 (n=12)
  - wooded_tiles_in_reach: median 87.50 mean 206.92 (n=12)
