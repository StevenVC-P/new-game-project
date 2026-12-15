# WOOD4 S0 - could cutting on shares reach the cold families? (readings, no game code)

Readings only. The riskiest assumption of `docs/sprint/briefs/WOOD4_work_for_wood.md`: of the families with a wood gap
(especially the cold ones), how many have a holding with side time and a woodcutter's camp within reach, so that
work for wood could help them at all.

**Setup.** TM3's boom towns (`--arrivals=4`), balanced / forested / fertile_valley x starts 0-3, 6 years, 12 runs at
Parallel 2, arm = the WOOD3 fix's list (`upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review,hearths_warm_in_part`)
+ `wood_reckoning`, `--yearly --seasonal --targets=20,100,500`. Harness change only (`tests/sim/growth_pressure_check.gd`):
each monthly WOOD sample gains a `reach` row (`read_wood_reach`; reads only, `wood_readings` as before).
Tools: `WOOD4_S0_tools/batch.ps1` (WOOD3's, one arm), `digest.py`, full output `WOOD4_S0_tools/digest_output.txt`.
All 12 runs ok (no failed run). Logs: `test-logs/wood4s0/` (not committed).

Definitions. Gap family: `wood_gap > 0` at the monthly sample. Cold family: 10 or more cold days in the month just ended
(and a gap now). Side time: has a home, a holding and hands, and the holding does not itself cut wood (the family
`get_make` / `decide_time` would let gather). Camp: a producing woodcutter (any tier, `get_woodcutters`) with felling
factor > 0. Within reach: the straight distance from the family's home to the camp is 10 (or 20) tiles. Helper slots:
2 a camp (the brief's `WOOD_HANDS_PER_CAMP`). Family-months pooled over the 12 runs.

## Verdict: GO on reach, with capacity as the thing to watch

Reach is not the constraint; the cold families nearly all have side time and most have a camp near. What binds is how
many hands the camps can take.

| family-months, all 6 years | gap (13,105) | cold (4,685) |
|---|---|---|
| a woodcutter already (cuts at its own holding) | 0.3% | 0.4% |
| no home | 0.02% | 0.02% |
| no holding or no hands | 0.2% | 0.1% |
| **has side time to give** | **99.5%** | **99.5%** |
| of those: woods near home (gathering open) | 16% | 12% |
| of those: a camp within 10 tiles of home | 79% | 73% |
| of those: a camp within 20 tiles | 85% | 81% |
| of those: a camp at felling factor >= 0.5 (anywhere) | 70% | 68% |
| of those: no woods near home but a camp within 10 tiles (families work could newly help) | 64% | 64% |

So the owner's call 2 (families with no holding) matters little here: 0.1-0.2% of gap family-months have no holding or no
home. Almost every cold family has work of its own to give side time from.

By year (cold families with side time; camp within 10 tiles; camps; slots; cold-with-side-time families per month):

| year | woods near | camp <= 10 | camp factor >= .5 | live camps | slots | cold side-time families a month |
|---|---|---|---|---|---|---|
| 0 | 29% | 100% | 63% | 1.8 | 3.5 | 0.2 |
| 1 | 45% | 96% | 93% | 2.6 | 5.1 | 1.6 |
| 2 | 25% | 83% | 76% | 2.6 | 5.2 | 5.4 |
| 3 | 8% | 75% | 74% | 2.0 | 4.1 | 7.0 |
| 4 | 8% | 66% | 72% | 1.9 | 3.8 | 10.2 |
| 5 | 2% | 68% | 48% | 2.0 | 4.0 | 9.0 |

Gathering at home is gone by year 3 (8%, then 2%), as WOOD3 found. A camp within 10 tiles keeps 66-75% of cold families
in reach through years 3-5, though the camps' felling factor falls (the share of cold families with a camp at factor
>= 0.5 is 48% in year 5; a camp far from its trees brings less per hand).

## Camps and their capacity, against the cold families

- Producing camps: 2.1 a month on average (1.1 to 3.8 by town), 4.3 helper slots; 1.3 camps at felling factor >= 0.5.
- Cold families with side time: 5.5 a month overall, **13.4 a month in winter-ish months of years 2-5** (gap families
  with side time: 20.8) against 4.6 slots. Slots are fewer than cold side-time families in 23% of all months and
  **51% of winter-ish months in years 2-5**.
- By town: slots range 2.1 to 7.7; the towns with the fewest camps (forested_s1 1.1, fertile_valley_s0 1.1, _s3 1.4,
  forested_s2 1.4) are also where the share of cold families within 10 tiles of a camp is lowest (32-57%), except s0.

Reading: work for wood can reach almost every cold family on paper, but a cap of 2 hands a camp with 2 camps would take
about 4 of 13 in a cold winter. The mechanic will help some and not the most; whether the cap, or the number of
woodcutters (a player choice: back a family into woodcutting), is what the measure should vary is S2's question, not
S0's. The brief's risk "cutters grow rich on rent while hands stay cold" is also visible here as scarcity of camps.

## Caveats

- Straight-line distance, not route effort; a commute across fields and water costs more than the number says.
- "Cold" is 10+ cold days last month, whatever the reason (the store ran short for most).
- One arm (on); no pairing was needed for a reading. Same 12 towns as WOOD3's measure (the WOOD3 trace town is balanced_s2:
  1,362 gap family-months here; 2.6 camps, 5.2 slots, 680 cold family-months, camp <= 10 tiles for 72% of its cold ones).
- Cutters' own families with a gap (0.3%) are counted apart: they gather nothing and cut at their own holding.

## Decision for S1

Go to S1 (reach bugs). Go on to S2 only after S1; S0 does not stop the mechanic. Suggested for S2's measure: read helper
slots filled against cold families with side time (the cap is the likely limit), and report the result with
`WOOD_HANDS_PER_CAMP` as it is; do not tune it to chase the target.
