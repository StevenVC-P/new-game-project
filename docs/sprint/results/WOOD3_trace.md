# WOOD3 - why do 95% of gap families "draw" yet cold family-days rise? (trace, no game code change)

Trace only. One run: `wood_reckoning` on, boom (`--arrivals=4`), balanced site, start 2 (balanced_s2: the largest paired rise in WOOD2M, cold family-days 3,503 -> 15,980), same args as WOOD2M's A_on, 6 years, 319 s. Harness change only: `tests/sim/growth_pressure_check.gd` `--wood-trace=<file>` (monthly town row, one row per family with a gap, then its outcome a month later). It reads and gives the caches back; SEASON, YEAR and WOOD lines are byte-identical to the WOOD2M A_on log. Tools: `WOOD3_trace_tools/digest.py` (trace digest, output in `digest_balanced_s2_boom_on.txt`), `targets.py` (alternative targets on the WOOD2M logs). Raw trace: `test-logs/woodm/trace_A_on_a4_balanced_s2.jsonl` (not committed). One town, one run: the mechanism is shown, its size across towns is not.

## Verdict on the hypotheses

| | hypothesis | verdict |
|---|---|---|
| (a) | supply counts wood that never arrives in time | **Holds, and is the main inflation.** "Coming" is 87-97% of the supply in autumn and is a stream the hearths burn as it arrives |
| (b) | cover is per month, gap over the horizon | **Holds in part.** Supply is cut at year-end, gaps at the family's horizon (1/3/6/12 months), so the same town reads 17 wood of supply on day 1079 (Dec) and 984 on day 1109 (Jan) |
| (c) | the store is drained by routes the reckoning does not model | **Holds.** Workshops (`used`) and builders take 126-134 wood a month from the community in spring while the hearths' reserve is 3-4 wood (5 days of a summer need) |
| (d) | gap understated | **Refuted.** Gaps are 1.1x-1.6x the supply, not smaller. The founders' cold in spring of year 1 (day 29: 8 short days) happens before any plan and is the same in both arms |
| (e) | wrong reading in the harness | **Holds in part.** Cold family-days is an absolute count: this on-town grew to 140 people against 68 for the off-town. Per family-day the boom median is unchanged (0.241 -> 0.219, 7 up / 5 down, p=0.77) |

Two further findings that decide the answer (not on the list):

**1. "Draw" is not chosen; it is the only way open.** Over 1,039 family-months with a gap: gathering was out in 935 ("there are no woods within reach to gather"; the other 104 had it open and 26 chose it) and buying was out in 1,013 ("no food to spare to buy wood" 1,001; "no one offers wood at market" 12). Draw is "always open" in `reckon`, so the plans read: draw 1,006, make 26, buy 3 (97%). The draw term's penalty for an uncovered share (`-1.5 * uncovered`) has nothing to be compared with. WOOD2M's "95% draw" therefore says nothing about whether the family weighed draw as cheapest.

**2. Cold family-days is an all-or-nothing count.** Without `hearths_warm_in_part`, a day when the store can't cover the whole day's need sends every hearth that draws from it cold. Days 929-959 (autumn, year 3): the hearths needed about 14 x 30 = 420 wood from the store and got 286 (68%); 24 of the 30 days were cold for 24 of the 25 drawing families. A third short of wood is four fifths cold days. The reckoning can only move cold family-days by moving wood, never by smoothing the shortage.

## The mechanism, with numbers (balanced_s2, wood_reckoning on)

Year 3 autumn (days 929-1079; town 119 -> 113 people, 37-42 families):

| day | community store | held back | "coming" | supply as reckoned | drawers' gaps | hearths' need a day | burned from store last month | cold 1-month planners / rest |
|---|---|---|---|---|---|---|---|---|
| 899 | 201 | 0 | 1,292 | 1,493 | 1,350 | 0.8 | spring: tools used 126, built 6 | - |
| 929 | 50 | 15 | 1,364 | 1,399 | 1,537 | 13.0 | 330 | - |
| 959 | 45 | 14 | 1,155 | 1,186 | 1,717 | 14.0 | 286 | 24 cold days of 30 |
| 989 | 40 | 12 | 1,016 | 1,044 | 2,274 | 15.2 | 272 | 29 of 30 |
| 1049 | 26 | 8 | 159 | 177 | 1,807 | 28.8 | 390 | |

- The store went 201 -> 50 between days 899 and 929: spring's `used` (tools, 126-134 a month through days 839-899, reserve 3-4) and then the first autumn hearths (330). Plans made on day 929 count 50 in store and 1,364 coming.
- What came: the whole town's "made" is 229-301 a month, the hearths' burn 286-454 a month; every wood that arrives is burned the same month. The 1,364 "coming" is five months of intake that cannot be drawn before it is cut.
- **Family 35** (12-month horizon, no woods in reach, no food to spare): day 929 gap 163, its cover 163 (100%: supply 1,399 / draws 1,537 = 0.91, divided by a daring family's temperament 0.9, then capped at the gap); it then received 2.6 wood and was cold 24 days. By day 1019 the same family reckoned a cover of 50 of 163 and was cold 29 days. **Family 2** (6 months, gap 122, cover 74 on day 929, 17.7 on day 1019; received 2.6 and 0.9; cold 24 and 29 days). **Family 1** (1 month, gap 10, cover 10 of 10 on day 929: received 6.1, cold 24 days).
- Calibration over the town's gap families, days > 800, months 6-11 of the year: wood a month the families' covers promised (cover / horizon) against what they received (store + own): month 6: 353 vs 157; 7: 297 vs 111; 8: 254 vs 126; 9: 152 vs 78; 10: 49 vs 114; 11: 4 vs 34. Autumn's reckoned cover is twice what arrives; by winter it is honestly near zero (so the family does know, then) and still plans draw, because nothing else is open.
- 1-month planners in heating months: gap 3,659, expected cover 1,780 (49%), received 1,423 (39%), 253 of 371 family-months cold for 10+ days.
- 494 family-months with 10+ cold days (day > 800): only 66 (13%) had a reckoned cover of 90% or more. The family mostly *knew* it was short and could not act.
- Price: with the cap removed, wood's price in this town sat at 0.11-0.42 (base 1.5) through the cold years (day 719-1079) with 20-40 cold families. The wants that raise it are those with food to pay; the broke families are priced out and never count, so scarcity shows in no price. 12 plans out of 1,039 could find an offer at all: woodcutters hold their horizon's wood (families' wood 430-536, of it 190-280 in cutters' hands) and the rest hold none.
- The wood is in the town and out of reach of those who are cold: that is BOOM1's wall again, under a reckoning that tells the family how short it is but gives it no way to act.

## Which hypotheses hold, ranked

1. Plans are forced, not chosen (finding 1). The cover can be perfectly honest and the plan the same.
2. (a) coming wood treated as bankable.
3. (c) spring/summer drains on the store not read (the hearths' reserve of 5 days).
4. (b) supply window (calendar year-end) not the family's horizon.
5. (e) absolute counts scale with population; cold days are threshold-counted.
6. (d) refuted.

## Proposed fix (smallest; in `family_wood.gd` only)

Make the supply a flow over the family's own horizon, not a stock plus the rest of the calendar year. Same data, same helpers; no new constants.

- Replace `get_supply(city)` by `get_supply_over(city, days)`: the store the release makes available plus the community's intake over the next `days` (today's working output x `WOOD_SEASON_YIELD` for those days via `get_season_days` x the compact rate; the part of `TownFuel.get_coming_wood`'s sum that falls in the window), **less the hearths' burn of the families who draw, over the same days** (their need, seasonally, which `get_need` already computes per family). Cover for a family: its gap x min(1, supply_over(its horizon) / the drawers' need over that horizon), one ratio per horizon length. Then the 100% cover of family 35 on day 929 becomes (50-15 + intake over 12 months) / (drawers' 12-month need) rather than a year-end sum against a horizon gap.
- Use the same figure in `count_unclosed` (`drawing - supply`). Today it reads 1,537 - 1,399 = 138 unclosed on day 929 against a town about to go cold; read honestly it is several hundred, which `get_waiting_risk` turns into woodcutting desire and "the town is short of wood" (what the brief says it fixes).
- What this does not do: it makes the draw honest, but where make is out for want of woods and buy is out for want of food (935 and 1,013 of 1,039 here), the plan stays draw. The gain is in the readers (unclosed gap, waiting risk, taking up cutting, W2's want), not in this town's plans. The two real constraints are the economy: few cutters (3-4) for 100+ people, no woods in reach for most homes, wood held by the cutters while the cold have nothing to pay with.
- A follow-up that stays in the owner's direction (each family reckons its own supply and needs, no caps, no town-wide modifier): let a family offer its work, not food, for wood (a day of its time for wood, priced by what its own work is worth, as `get_make` does for itself), so "buy" is not closed to the broke. That is a design change, not a reckoning change; a separate brief.
- Test before a measure: replay this trace's day 929, 989 and 1019 with the new cover (a unit test of `get_draw_cover` on a saved state); calibration (reckoned vs received wood by month) within 20% in autumn. Then re-run the matched pair.

## Were the WOODM targets well chosen?

No. All three were weak, for reasons visible here.

- **First cold month later or never**: fixed by the first spring. Day 15-32 cold in 8 of 12 boom towns in both arms (founders start cold; the first plan comes after day 29). It cannot move; discard it.
- **Cold family-days lower (6 years, absolute)**: scales with the number of families, and the arm that does better on people (+24% in WOOD2M) is penalised. Threshold effect on top: any shortfall of wood costs most of the days, so it is nearly blind to the size of a shortfall.
- **People y6 no worse than -5%**: fine as a safety measure, not a measure of the feature.

Computed on the WOOD2M logs (`targets.py`; households at each season's end x 90 as family-days, approximate):

| reading (arm A) | boom, off -> on, median | boom sign test | natural, off -> on | natural sign test |
|---|---|---|---|---|
| cold family-days, absolute | 6,865 -> 10,683 | 7 up / 5 down, p=0.77 | 2,574 -> 1,433 | 8 up / 4 down, p=0.39 |
| cold per family-day, all years | 0.241 -> 0.219 | 7/5, p=0.77 | 0.117 -> 0.122 | 9/3, p=0.15 |
| cold, winters 2-6, absolute | 3,672 -> 6,064 | 7/5, p=0.77 | 1,459 -> 1,376 | 7/5, p=0.77 |
| cold per family-day, winters 2-6 | 0.582 -> 0.559 | 6/6, p=1.0 | 0.318 -> 0.225 | 7/5, p=0.77 |

Per family-day and in winters 2-6 the boom result is no worse and no better: noise, not the "wrong direction" that the absolute count showed. Winters 2-6 in the boom towns are cold on 56-58% of family-days in both arms: the wall, not the reckoning.

Better targets for the next measure of any wood change (all readable from the existing harness, plus one trace field):
1. **Hearth wood shortfall, winters 2-6**: wood the hearths needed minus wood burned (own + store), per family-day. Continuous; it does not flip on a threshold. (`warmth_own_month`, `warmth_store_month` and `TownFuel.get_household_need`.) Alongside it, cold family-days per family-day in winters 2-6, with `hearths_warm_in_part` set the same in both arms.
2. **Calibration**: reckoned monthly cover (cover / horizon) against wood received, in months 6-11, per family-month; within 20%, and the sign of the error (over-promising is the defect found). Measures the honesty directly.
3. **Price responds when the store is short**: months in which the community store < 10 days of the hearths' need and wood's price is above its base (now: price 0.11-0.42 with 30 cold families, i.e. never). Count the months and the gap between price and base; "months above 2x base" was always going to be 0 in a town where the broke don't count as demand.
4. **Plans that were choices**: the share of family-months with a gap where more than one way was open and the plan was not draw; reported next to the open-way counts (make 10%, buy 2% here). A rise in "make" says nothing where make is out.
5. People y6 and the towns lost, as a safety reading only, as before.

Size: 12 towns per arm remain the limit; judge by the paired per-family-day readings and sign tests, not by medians of absolutes.
