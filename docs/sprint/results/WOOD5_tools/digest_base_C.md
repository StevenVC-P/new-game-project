# WOOD5 digest: base (off column) vs C (on column)


# BOOM (arrivals=4): 12 towns paired

Missing/failed runs: none
Runs with error lines in .err: none

## 1. Hearth shortfall per family-day, winters 2-6

| town | off | on | rel | off cold/fd | on cold/fd |
|---|---|---|---|---|---|
| balanced_s0 | 0.1764 | 0.1924 | +9% | 0.6365 | 0.6430 |
| balanced_s1 | 0.0110 | 0.1047 | +852% | 0.0302 | 0.6242 |
| balanced_s2 | 0.2311 | 0.2489 | +8% | 0.5541 | 0.5866 |
| balanced_s3 | 0.1779 | 0.1585 | -11% | 0.4158 | 0.4831 |
| fertile_valley_s0 | 0.2061 | 0.1359 | -34% | 0.7742 | 0.5552 |
| fertile_valley_s1 | 0.1663 | 0.1615 | -3% | 0.6031 | 0.5401 |
| fertile_valley_s2 | 0.0963 | 0.1032 | +7% | 0.4136 | 0.4389 |
| fertile_valley_s3 | 0.1762 | 0.2220 | +26% | 0.5880 | 0.6457 |
| forested_s0 | 0.0946 | 0.1030 | +9% | 0.5018 | 0.5501 |
| forested_s1 | 0.1453 | 0.1625 | +12% | 0.4051 | 0.5470 |
| forested_s2 | 0.0936 | 0.1258 | +34% | 0.3922 | 0.4636 |
| forested_s3 | 0.2093 | 0.1081 | -48% | 0.4231 | 0.2219 |

Shortfall: on higher 8 / lower 4 / tied 0; median paired change 0.0122; median relative change +8.3%; sign p=0.388 (n=12). Median off 0.1712 on 0.1472 (ratio of medians -14.1%)
Cold family-days per family-day winters 2-6: on higher 9 / lower 3 / tied 0; median paired 0.0404; p=0.146; median off 0.462 on 0.549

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

off: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.757 (median -1.070, n=283 months)

on: towns with a short-store month 12; above base in at least half of those months in 0 towns; pooled mean gap -0.769 (median -0.920, n=305 months)

Price reading, on arm, all town-months with wood on offer and wanted (real price / market-day-demand price recomputed with work wants / paying-only):
- months 412; months with work demand 321. All months: median price 0.430, recomputed-with-work 0.793, paying-only 0.000.
- Months with work demand: median price 0.480, with-work 0.891, paying-only 0.000; with-work above paying-only in 321 of 321.
- Short-store months (n=132): with-work above base in 33%, paying-only above base in 16%.

## 3. Plans that were real choices

- off: gap family-months 13065; two or more ways open 2367 (18.1%); of those not draw 681 (28.8%); of all gap months, not-draw-and-multi 5.2%.
  plans (all gap months): {'make': 662, 'buy': 30, 'work': 0, 'draw': 12373}; plans among the multi-open months: {'make': 662, 'buy': 19, 'work': 0, 'draw': 1686} (largest single way 71%); ways open (family-months): {'make': 2130, 'buy': 279, 'work': 0, 'draw': 13065}
- on: gap family-months 19757; two or more ways open 6334 (32.1%); of those not draw 2046 (32.3%); of all gap months, not-draw-and-multi 10.4%.
  plans (all gap months): {'make': 615, 'buy': 34, 'work': 1506, 'draw': 17602}; plans among the multi-open months: {'make': 615, 'buy': 20, 'work': 1411, 'draw': 4288} (largest single way 68%); ways open (family-months): {'make': 2489, 'buy': 267, 'work': 4310, 'draw': 19757}
  work open in the reckoning 4310 (21.8% of gap months); open but not planned as work 2928

## 4. Calibration, months 6-11 (on and off)

- off: promised 31495 received 35855 ratio 0.88
- on: promised 43330 received 48232 ratio 0.90

## 5. Safety

| town | food/person off | on | hunger/100py off | on | people y6 off | on | intake off | on |
|---|---|---|---|---|---|---|---|---|
| balanced_s0 | 2.13 | 6.61 | 9.63 | 13.08 | 0 | 21 | 1753 | 4298 |
| balanced_s1 | 14.90 | 20.72 | 1.35 | 13.03 | 181 | 154 | 5331 | 7306 |
| balanced_s2 | 4.13 | 2.20 | 10.17 | 13.59 | 28 | 6 | 7936 | 7776 |
| balanced_s3 | 8.94 | 7.67 | 13.76 | 22.46 | 15 | 0 | 5875 | 5176 |
| fertile_valley_s0 | 1.16 | 2.67 | 3.25 | 3.28 | 39 | 9 | 1008 | 1283 |
| fertile_valley_s1 | 6.34 | 9.64 | 13.31 | 9.48 | 28 | 83 | 5247 | 7953 |
| fertile_valley_s2 | 8.27 | 9.09 | 0.73 | 0.64 | 304 | 369 | 6383 | 6634 |
| fertile_valley_s3 | 1.77 | 6.13 | 14.17 | 14.39 | 1 | 18 | 3916 | 6973 |
| forested_s0 | 17.95 | 22.48 | 7.35 | 5.73 | 286 | 302 | 8097 | 7747 |
| forested_s1 | 6.51 | 3.29 | 12.34 | 11.08 | 17 | 0 | 3345 | 3207 |
| forested_s2 | 3.87 | 11.88 | 7.78 | 7.50 | 105 | 255 | 4086 | 9311 |
| forested_s3 | 7.45 | 8.92 | 5.57 | 6.88 | 75 | 119 | 10468 | 9701 |

Food at winter's end (per person, winters 2-6): median paired relative change +32.1% (on higher 9 / lower 3 / tied 0, p=0.146; target no worse than -10%)
Hunger deaths per 100 person-years: on higher in 7 towns, lower 5, tied 0 (target not higher in more than 8 of 12), p=0.774; pooled off 8.28 on 10.09
People y6: sum 1079 -> 1336 (+23.8%; target no worse than -5%); towns extinct off 1 on 2; paired on higher/lower: (7, 5, 0), p=0.774
Towns >5% lower with on: [('balanced_s1', 181, 154), ('balanced_s2', 28, 6), ('balanced_s3', 15, 0), ('fertile_valley_s0', 39, 9), ('forested_s1', 17, 0)]
Community wood intake (game's own reading: working woodcutting output x compact rate x season yield, summed over months): sum 63445 -> 77365 (+21.9%; target no worse than -15%); median paired relative +15.6%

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
- off: day mean last 30 days: median 50 ms (n=12); day max in last 30 (the month day): median 781 ms; month-roll day at every monthly sample: median 719 ms, mean 1622 ms, p90 3136 ms (n=848)
- on: day mean last 30 days: median 126 ms (n=12); day max in last 30 (the month day): median 1872 ms; month-roll day at every monthly sample: median 1301 ms, mean 4015 ms, p90 10864 ms (n=864)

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
  - felling_distance_median: median 0.00 mean 5.91 (n=12)
  - fuel_short_days_all: median 531.50 mean 517.58 (n=12)
  - fuel_short_days_last_year: median 99.00 mean 145.00 (n=12)
  - timber_in_reach: median 11106.50 mean 26690.83 (n=12)
  - timber_on_map: median 31725.00 mean 56446.58 (n=12)
  - woodcutters: median 0.00 mean 1.67 (n=12)
  - wooded_tiles_in_reach: median 87.50 mean 206.92 (n=12)
