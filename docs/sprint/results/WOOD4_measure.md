# WOOD4M - work for wood (`work_for_wood`), matched measure

Worktree `ngg-s-woodm` at the sprint base `fa3964a` (WOOD4 S2-S3 merged, WOOD3 fix in the code). Harness `tests/sim/growth_pressure_check.gd`, run size and targets exactly as set in `docs/sprint/briefs/WOOD4_work_for_wood.md` ("Measurement"). Nothing committed. Tools: `WOOD4M_tools/` (`batch.ps1`, `digest.py`, full digest `digest_output.md`). Raw logs `ngg-s-woodm/test-logs/wood4m/` (not committed).

## Design (fixed before running)

- Sites and starts: balanced / forested / fertile_valley x starts 0-3, 6 years, `--yearly --seasonal --targets=20,100,500`, growth stand-in. Boom (`--arrivals=4`) and natural (`--arrivals=0`), 12 towns each, one run each. 48 runs, Parallel 2.
- Base arm (`W4_off`): FIX list `upkeep_tools_reach, vacant_not_producer, arrivals_read_hunger, land_failing_review, hearths_warm_in_part` + `wood_reckoning` (the WOOD3 fix is in the code). On arm (`W4_on`): + `work_for_wood`. `hearths_warm_in_part` is set the same in both arms.
- Paired per town, two-sided exact sign tests, b/w/t = on higher / lower / tied.
- Checks before analysis: all 48 runs exit 0, every log has its WOOD and END lines, every `.err` file is empty, no SCRIPT ERROR anywhere.
- Determinism check that came for free: the boom base arm reproduces WOOD3's "on" arm exactly (year-6 people 1,079, calibration promised 31,495, real choices 5.2%, shortfall median 0.171).
- **Harness changes (tests/sim/growth_pressure_check.gd, readings only, no game code):** a per-month `work` row (contract holders, new/changed/lapsed contracts, hands' shares, hands per camp, wood demand with and without the work-planners' wants, price recomputed both ways, the community's food spent on bought wood, expected community intake), refusal reasons for the work way, ways open by kind, plan kinds among the multi-open months, and the month-roll day's cost. The `--wood-readings` samples gain these fields; nothing is changed in the town.

## Targets (boom first, as the brief sets them)

| # | Target | Boom result | Met? |
|---|---|---|---|
| 1 | Hearth shortfall per family-day, winters 2-6, lower in at least 9 of 12 towns and median down 10% | lower in 5, higher 7, median change **+6.1%**, sign p = 0.77 (median off 0.171, on 0.179). Cold family-days per family-day: 0.462 -> 0.554 (higher 7 / lower 5, p = 0.77) | **No** |
| 1 natural | median change not above 0 | lower 8, higher 3, tied 1; median paired -0.0043 (relative -8.1%); p = 0.23. Cold family-days 0.142 -> 0.112 (p = 0.55). But median of the levels 0.059 -> 0.074 | Yes on the stated test, not significant |
| 2 | Price above base in at least half of short-store months (store under 10 days), in 8 of 12 towns | **0 of 12** towns (off: 0 of 12). Months above base, on: 12 of 331 (3.6%); mean gap to base -1.03 (off -0.76) | **No** |
| 3a | Two or more ways open in at least 40% of gap family-months | **28.6%** (4,398 of 15,365; base 18.1%) | **No** |
| 3b | Not draw in at least 25% of those | 30.6% (1,347 of 4,398; base 28.8%) | Yes |
| 3c | No single way above 80% | draw 69% of the multi-open months | Yes |
| 5 | Food at winter's end, median paired change no worse than -10% | +3.4% (higher 7 / lower 5, p = 0.77) | Yes |
| 5 | Hunger deaths per 100 person-years not higher in more than 8 of 12 | higher in 7, lower 5 (pooled 8.28 -> 9.19) | Yes (narrowly) |
| 5 | Year-6 people sum no worse than -5%, no extra towns extinct | 1,079 -> 1,111 (+3.0%; higher 8 / lower 4, p = 0.39); extinct 1 -> 1 | Yes |
| 5 | Community wood intake no worse than -15% | +6.9% (expected-intake reading, see Caveats) | Yes |

Natural arm, other targets: price above base in 0 of 12 towns; two or more ways open 21.7% (base 19.5%), not draw among those 25.0%, largest way (draw) 75%; safety holds: food +0.3%, hunger higher in 6 / lower 2 / tied 4, people 677 -> 657 (-3.0%, inside -5%), extinct 1 -> 0, intake +5.8%.

**Reading: the effect targets (1, 2, 3a) are missed in boom; every safety target holds. The mechanic is safe and, at these numbers, inert.** Per-town shortfall swings are large in both directions (forested_s2 -92%, balanced_s1 +827%, with cold family-days 0.03 -> 0.63) and are divergence of single runs: work is rarely used in those towns (see below), so a small early change shifts the whole town. They are noise, not an effect in either direction (p = 0.77).

## Why it does nothing: the family's own-work rule closes the way, not capacity

- **Camp places filled against cold families (S0 predicted capacity binds; it does not):** in winter-ish months of years 2-5 (192 town-months) there are 19.4 cold side-time families a month, 2.2 live camps, 4.4 places, and **0.71 contracts**. Contracts fill 16% of places (12% over all months) and cover 4% of cold side-time families (9% over all months). Every place was taken in 3 of 192 town-months; there were more cold side-time families than contracts in 138. Natural: 0.14 contracts a month against 3.6 places.
- **What closes the way** (refusal reasons, counted per camp asked, for gap family-months; boom): "its time is worth more at its own work" 28,215 (89.9% of reasons), no woodcutter in the town 2,617 (8.3%), values clash 191, insular cutter 169, coin-minded cutter 134, already a cutter 35, no holding 28, no home 2. **Culture refusals total 494 (1.6%).** The work way is open in 1,060 of 15,365 gap family-months (6.9%; natural 4.7%). 632 of those were open in the reckoning but not planned as work (capacity at the camps, or another way scored higher; the reading cannot tell which).
- The rule that bites is the family's least share: its side time at its own work, in wood at today's price, over the haul. Wood's price in these towns is 0.1-0.4 food against base 1.5, so the family's time at home is worth more than all the wood it could cut. This is the brief's own rule, and the cheap price is the WOOD3 finding (broke families are not demand). Work for wood is shut by the same price signal that hides the shortage.
- Contracts that do form: 254 new, 71 changed camp, 241 lapsed in 453 contract-months (a contract lasts under two months on average). Hands' share median 0.60 (quartiles 0.50-0.77, 0% under 0.2), so no cutter-exploitation loop shows; it is also too little used to matter.
- Culture and work plans (autumn plans): work is 1-4% of plans whatever the value; proud 4% (natural), ordinary stance 3%, hoarders 1%. The brief's expected tilt toward proud, self-reliant and hands-on families is not visible at these counts (hands_on held 4%, not 2%; self_reliant held 2% vs 3% not held).

## Price (the paying-only reading, review finding 6)

- Wood's price when the store holds under 10 days: on arm 331 town-months, median gap to base -1.24, above base in 12 of them (3.6%). Off: 283 months, median gap -1.07, 3 above base. Not above base in at least half the months in a single town of either arm.
- Price alongside a paying-only price (on arm, recomputed at the monthly sample from the same offers and wants: supply, total wants, and wants less the work-planners' wants). All months with wood on offer and wanted (418): median real price 0.160, recomputed with work wants 0.287, paying-only 0.211. In the 250 months with work demand: real 0.135, with work 0.225, **paying-only 0.000** (no paying demand at all: the only wants are work wants, so without them the market would not clear and the price floors). The with-work price is above the paying-only price in all 250. So work demand does move the price up where it counts for anything, but from 0 to about 0.2, nowhere near base 1.5. In the short-store months with-work is above base in 7% (paying-only 5%).
- Community food spent on wood: **0** in every run. The harness's town never turns the community-buys-wood option on (it is a Winter option); finding 6 as a loop (work demand inflating the community's purchase price) cannot show here. Recommendation: test it where the option is on if the owner wants it checked.

## Calibration (reported, the WOOD3 fix's target)

Months 6-11, reckoned cover against wood received: boom off 0.88, on 0.89; natural 0.80 and 0.79. Unchanged by work.

## Safety and costs, plainly

- Worse in boom: shortfall median +6.1% (not significant), cold family-days up (0.462 -> 0.554, not significant), hunger deaths per 100 person-years pooled 8.28 -> 9.19 and higher in 7 of 12 towns, year-6 people lower in 4 towns by more than 5% (balanced_s1 181 -> 138, balanced_s2 28 -> 0, balanced_s3 15 -> 2, forested_s3 75 -> 9) while higher in others (the sum +3%). Natural: five towns more than 5% lower (forested_s3 68 -> 23, forested_s1 93 -> 53, fertile_valley_s2 95 -> 72). None significant; 12 towns cannot resolve effects under about a third.
- Reading at year 6: standing timber and wooded tiles in reach about equal (timber in reach median 13,654 on, 14,366 off); camps' median felling distance 3.65 on against 7.65 off (a different mix of camps at the end; woodcutter families 0.5 vs 1.0 median). No sign that hands strip the woods faster.
- Cost, wall clock, shared machine (other measures running; sizes differ between arms): the month-roll day (every monthly sample) boom: off median 719 ms, mean 1,622, p90 3,136; on median 750, mean 2,228 (+37%), p90 5,589. Natural: off median 177, mean 282; on 225, mean 298. The END line's day mean over the last 30 days is 50 ms off, 38 ms on (noise). The boom mean and p90 are dominated by a few big late-game towns and the on-arm towns being larger at the end; I would not call 37% a measured cost, but the brief's "route search per family and camp on a cold cache" note is the likely source and PERF is flagged.

## Surprises

1. Capacity is not what binds; the least-share rule is (90% of refusals). S0's capacity warning was about families that would have wanted a place; they never ask because the way is closed at their own price check.
2. Culture is almost irrelevant at these counts (1.6% of refusals).
3. The paying-only price is 0.000 whenever anyone plans to work: work-planners are the only wood demand in those months.
4. Contracts churn (241 lapsed per 254 made).
5. `balanced_s2` natural is bit-identical in both arms (work never fires); several other towns differ by early divergence with only a handful of contracts.

## Caveats

- 12 towns, one run per arm per town: only large effects show; shortfall per-town changes of +827% and -92% in towns with a few contracts are divergence, not mechanism.
- "Ways open" is read from a fresh reckoning (no turned-away list), so a family the camps would turn away on capacity still counts work as open; this overstates 3a slightly. Even so 3a is 28.6%.
- Community wood intake is the game's expected-intake reading (working woodcutting output x compact rate x season yield, monthly), not a ledger of wood delivered; it is the figure the supply uses. A ledger reading would need new game code.
- The paying-only price is recomputed at the monthly sample (after market day), not at clearing.
- Cost readings are wall clock on a loaded machine.

## Recommendation

Keep `work_for_wood` off by default. The mechanic is safe (every safety target holds, boom and natural) but does not move warmth, price or choice; the effect targets 1, 2 and 3a are missed in boom, and the shortfall direction is slightly worse, not significantly. Do not tune `WOOD_HANDS_PER_CAMP`: capacity is not the limit here.

The decision for the director and owner is the least-share rule. It is honest (a family should not work for wood it values below its own time) and it is what keeps work closed while wood's price is 0.1-0.4: the way opens only if the price rises, and the price rises only when broke families count as demand, which is what work demand was meant to add and cannot while no one works. Options, the most informative first:
1. A measure that keeps the rule and lets the price reflect the shortage by another route (the community buying wood, `community_buys_wood`, with the food-for-wood reading on), so finding 6 can be seen. This also shows whether the loop starts when work demand is present.
2. A least-share that reads the family's need (a family that is cold values wood at more than the market's cheap price): a design change to the brief's bargain, not a number tuned to the target. Needs the owner's call because it changes what a family will pay in work.
3. S6 (the community as employer) pays store wood for work; it does not depend on the family's price check and would put real hands at the camps. Owner call 1.
Next measure if option 2 or 3 is built: the same 24 boom runs, read first the work way's open share (6.9% now), then the shortfall.

Files: this doc; `WOOD4M_tools/batch.ps1`, `WOOD4M_tools/digest.py`, `WOOD4M_tools/digest_output.md`. Harness change in `ngg-s-woodm/tests/sim/growth_pressure_check.gd` (uncommitted).
