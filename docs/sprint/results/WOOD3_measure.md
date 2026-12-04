# WOOD3 fix - the wood reckoning's draw as a flow over the family's horizon (`wood_reckoning`), matched measure

Branch `sprint/2026-11-27/wood3-fix` from the sprint base `71d5f89`. Code: `scripts/domain/family_wood.gd` (under the existing meta `wood_reckoning`; nothing else changed in game code). Harness readings: `tests/sim/growth_pressure_check.gd` (read-only; proved to change nothing, see Checks). Runner and digest: `WOOD3_measure_tools/`. Raw logs: `test-logs/wood3/` (not committed).

## The change

- `get_supply_over(city, days)`: the store the release makes available now plus the compact's share of the woodcutters' intake over those days (season by season), replacing the store plus the rest of the calendar year (`get_supply`, removed).
- The drawing hearths' burn over the same days is the pool's need (`get_pool_need`: each drawer's need less its own wood and cutting, over the same horizon). A drawer's cover share is `min(1, supply_over(its horizon) / pool burn over that horizon)` (`get_cover_share`); the draw cover is gap x share, doubted by a cautious family as before. `advance_month`'s passes now share a pool of the families who drew in the pass before, not a gap sum.
- `count_unclosed` reads the same share per drawer (unclosed = gap x (1 - share)), so the draw cover, the unclosed count, waiting risk and woodcutting desire read one figure.
- Not counted: what tools and builders take from the store (126-134 a month in WOOD3's spring). The flow is in a private, cumulative, unsaved ledger a family cannot read, and the fuel reserve already holds workshops back in the hearths' months; counting it would need a new town-level reading. A candidate if the calibration shows it matters.
- No "work for wood" (WOOD4).

## Checks

- `tests/wood_reckoning_validation.gd`: passes. New cases: a town shaped like day 929 (cold site, autumn, store 50, one woodcutter, six drawers, hearths burning it, `hearths_warm_in_part`): playing 90 days, the drawers' hearths took 224 wood from the store and the reckoned cover summed to 214 (-5%, limit 20%); the old read (store + coming to year end) promised 386, 72% over. Horizon length changes the flow (30/90/360 days read rising supply and burn). Same state plans the same. Unclosed: empty store leaves every drawer's gap unclosed, a covering store none, half the burn about half.
- Readings change nothing: forested s0, boom, 2 years, meta on, `--wood-readings=off` against on: every SEASON, YEAR, SNAP, END line identical but `cost_ms`.
- Meta off: the gate passed 92 of 92, which includes the pinned reference md5 tests (TOOLR, FUEL1, winter wood, community wood). `FamilyWood.is_on` guards every reader, so with the meta off no changed code runs.
- Runner note: the batch marked every run FAILED (exit 0): Godot's stderr carries a parse error from a stale global class cache (`ToolOutlook` in `tests/sim/open1_trace.gd`), printed at startup, harmless; every run reached its LIMIT line and printed all readings. The digest counts a run when it has that line.

## Design of the measure (fixed before running)

TM3's sites and starts: balanced / forested / fertile_valley x s0-3, 6 years, `--arrivals=4`, `--yearly --seasonal --targets=20,100,500`, growth stand-in. FIX = `upkeep_tools_reach, vacant_not_producer, arrivals_read_hunger, land_failing_review`, plus `hearths_warm_in_part`, in both arms. OFF = FIX; ON = FIX + `wood_reckoning`. 24 runs, all finished. Two-sided exact sign tests on 12 towns.

Targets, as set: (1) hearth wood shortfall per family-day in winters 2-6 lower with ON, sign test; (2) reckoned cover within 20% of wood received in months 6-11 (ON); (3) share of plans that were real choices; (4) people at year 6 and towns lost, as safety; wood's price when the store holds under 10 days, as a reading.

Readings: shortfall = sum over hearths and days of (need - burned from own and store wood) / family-days, winters 2-6 (month of year 9-11, after day 400). Calibration: each month, each gap family's cover / horizon in months (its month's share of the cover) against what its hearth burned the next month. Real choice: a gap family-month with more than one way open (make, buy, draw) and a saved plan that is not draw.

## Results

**1. Hearth wood shortfall per family-day, winters 2-6: not met.** Median off 0.123, on 0.171. ON higher in 6 towns, lower in 6, p=1.00 (median paired change -0.005). Reference: cold family-days per family-day in winters 2-6, off 0.369, on 0.462, ON higher 7 / lower 5, p=0.77. Direction is not better. ON helps balanced_s0 (0.258 -> 0.176) and balanced_s1 (0.033 -> 0.011) and worsens fertile_valley_s0 (0.066 -> 0.206), fertile_valley_s2 (0.028 -> 0.096), balanced_s2 (0.121 -> 0.231). Noise-sized and mixed.

**2. Calibration, months 6-11 (ON): met in total, not month by month.** Pooled, reckoned cover promised 31,495 against 35,855 received (ratio 0.88, inside 20%, under- rather than over-promising). 10 of 12 towns are within 20% (0.76 to 1.00; outside: fertile_valley_s3 0.76, balanced_s1 0.80 at the edge). By month it is not: July 1.43 and August 1.54 (over-promising, 3,529 vs 2,461 and 3,899 vs 2,524), September 0.72, October 0.79, November 0.75 (under, the wood arrives that the autumn reckoning did not credit), December 1.09. WOOD3's trace had autumn at about 2x over; July-August still over-promise by about half and the late autumn now under-promises. The pooled figure hides offsetting months; this is the honest reading. Likely remaining causes: the compact intake is read at today's pace for the whole horizon, and tools and builders (not counted) take store wood in the summer months.

**3. Plans that were real choices: 5.2%.** 13,065 family-months with a gap. More than one way open in 2,367 (18.1%). More than one open and the plan not draw: 681 (5.2%). Plans: draw 12,373 (94.7%), make 662, buy 30. This is the same wall as WOOD3's trace (make out for want of woods, buy out for want of food): the fix makes the cover honest but the plan stays draw. Expected; it is what WOOD4 is for.

**4. Safety.** People at year 6: sum 978 -> 1,079 (+10%), median paired +11.5, ON higher 6 / lower 6, p=1.00. Towns lost (0 people at year 6): off 0, on 1 (balanced_s0, 31 -> 0). Towns more than 5% lower with ON: balanced_s0 31 -> 0, balanced_s3 30 -> 15, fertile_valley_s1 84 -> 28, fertile_valley_s3 19 -> 1, forested_s1 20 -> 17, forested_s2 286 -> 105; higher: balanced_s1 121 -> 181, fertile_valley_s2 196 -> 304, forested_s0 150 -> 286, forested_s3 37 -> 75, fertile_valley_s0 2 -> 39, balanced_s2 2 -> 28. A wash on the sum, with large swings both ways and one more town lost.

**Reading, wood's price with the store under 10 days of the hearths' need.** OFF: 331 town-months, price median 3.00 (the old cap, 2x base), 90% above base 1.5. ON: 283 town-months, median 0.43, mean 0.74, max 1.87, 1% above base. With the cap removed, scarcity still does not show in the price: it sits far below base, as in WOOD3's trace (broke families are priced out, so they never count as demand). Not a target; WOOD4 is expected to move it.

## Honest read

The fix does what it claims at the reckoning level: the cover is within 20% of what the hearths draw in the unit test, pooled calibration is 0.88 (against about 2x over in the trace), and `count_unclosed` and the waiting risk now read a figure that tracks arrivals. It does not move the outcome: hearth shortfall per family-day is no better (p=1.0, median higher), people at year 6 is a wash, one more town lost, and 95% of plans are still draw because make and buy are closed. The calibration is uneven across months (over in July-August, under in September-November).

## Recommendation

Keep `wood_reckoning` off by default; the honest draw is a better reading but, alone, buys no warmth. Keep this fix (it is the right cover figure and WOOD4 reads it). The next step is WOOD4 (work for wood): until a broke family has a way besides draw, the reckoning can tell it how short it is and nothing more. Optional, smaller: credit the intake by season rather than at today's pace, and count tools/builders' draw, to flatten the July-August over-promise. Twelve towns per arm cannot resolve effects below roughly a third; none of the differences above is significant.

## Digest

Full digest output: `test-logs/wood3/digest.md` (tables per town for targets 1, 2, 4), reproduced by `python WOOD3_measure_tools/digest.py test-logs/wood3`.
