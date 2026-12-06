# WOOD5 - wood valued at the family's own need (`wood_need_value`), matched measure

Worktree `ngg-s-woodm`, branch `sprint/2026-11-27/wood5`, code commit `11f1bc4` on the sprint base `349b158`. Tools and digests: `WOOD5_tools/` (`batch.ps1`, `digest.py`, `digest_base_B.md`, `digest_base_C.md`, `digest_A_B.md`, `digest_B_C.md`). Raw logs `test-logs/wood5/` (not committed).

## Change
Meta `wood_need_value` (needs `work_for_wood`; off is byte-identical, pinned by the existing reference fingerprint test). In the work bargain's least share only, a family counts wood at `max(market price, base x (1 - cover share over its own planning horizon))`, `FamilyWood.get_family_worth`. The market price, the cutter's haggle weight and the cutter's rent still read the market price. The daily side-work cost term uses the same worth. The deal's `per_wood` (food per wood received) moves only through the share. Unit test `test_need_value`: a cold family at price 0.02 has no deal off and a deal on; a covered family's least and share are unchanged; the market price is untouched; the meta alone does nothing.

## Design (set before running)
Boom only (`--arrivals=4`), balanced / forested / fertile_valley x starts 0-3, 6 years, same harness and FIX list as WOOD4M (`upkeep_tools_reach, vacant_not_producer, arrivals_read_hunger, land_failing_review, hearths_warm_in_part` + `wood_reckoning`). Base = WOOD4M's W4_off, A = WOOD4M's W4_on (harness unchanged, logs reused; the digest reproduces WOOD4M's +6.1%). B = A + `wood_need_value`. C = B + `community_buys_wood`. 24 new runs, all exit 0, no error lines. One run per arm per town, paired exact sign tests.

## Targets for B against base
| Target | Result | Met? |
|---|---|---|
| Shortfall per family-day, winters 2-6, lower in at least 9 of 12 | lower in 5, higher 7; median paired relative +6.6%; p = 0.77 (ratio of medians -1.0%). Cold family-days 0.462 -> 0.563 (higher 9 / lower 3, p = 0.15) | No |
| Real choices (2+ ways open) at least 40% | 29.9% (A 28.6%, base 18.1%) | No |
| Hunger deaths higher in no more than 8 of 12 | higher in 7 (pooled 8.28 -> 9.42) | Yes |
| Year-6 people within -5% | 1,079 -> 1,112 (+3.1%); extinct 1 -> 0 | Yes |
Also: food at winter's end -4.2% (inside -10%); community wood intake +3.6%.

## Readings
- **The change is small.** B against A: shortfall lower in 8, higher 3 (median -1.4%, p = 0.23), food at winter's end -9.2% (lower in 9, p = 0.065, close to the -10% line), hunger higher in 4 / lower 7, people +0.1%.
- **Refusals** (B): its time is worth more at its own work 25,996 (A 28,215; about 84% of reasons against 90%), no woodcutter 2,701, values clash 364, insular 335, coin-minded 297. The need-worth moved the work-open share from 6.9% to 11.0% of gap family-months, but the own-work refusal still dominates. I did not measure why: the likely cause is that cover share is high in many months (the store and the compact's flow cover the hearths on paper), so the uncovered share, and with it the worth, stays small. Not verified.
- **Contracts:** new 384 (A 254), changed camp 96, lapsed 364: churn about the same (lapses nearly equal new). Contract-months 639 (A 453). Winter-ish months years 2-5: 1.16 contracts a month (A 0.71), filling 26% of places and covering 6% of cold side-time families; every place taken in 8 of 192 town-months.
- **Shares hands got (exploitation watch):** median 0.69, quartiles 0.53-0.83, minimum 0.48, none under 0.2. No loop shows.
- **Price:** above base in at least half of short-store months in 0 of 12 towns (as base and A). Work demand months: 292 of 445; real price 0.17, with-work 0.235, paying-only 0.000. The paying-only price is still 0 whenever work wants are the only wants.
- Calibration (months 6-11): 0.89, as A.
- Cost: month-roll day median 954 ms, mean 2.7 s, p90 6.4 s against base 719 / 1.6 s / 3.1 s (a shared, loaded machine; larger towns at the end); not a clean cost reading.

## Arm C (B + community_buys_wood), against base
- Community food spent on bought wood: **13,375** (0 in A and B; the option was never on before).
- Shortfall: lower in 4, higher 8 against base; median paired +8.3%, but ratio of medians -14.1% (0.1712 -> 0.1472); B to C lower in 6 / higher 6. Cold family-days 0.462 -> 0.549.
- Two or more ways open 32.1%; work open in 21.8% of gap family-months; contracts 794 new, 1,325 contract-months, 30% of places filled (41% in winter).
- Price: median 0.43, with-work 0.89, paying-only 0.000; above base in 33% of short-store months by the with-work reading, and still in 0 of 12 towns for at least half of short-store months by the real price (mean gap -0.77).
- Safety: year-6 people 1,079 -> 1,336 (+23.8%), extinct 2 towns (base 1); hunger higher in 7 of 12 (pooled 10.09); food at winter's end +32%; wood intake +21.9%. People rise because the community's purchase brings food/wood in, but two towns went extinct. Shares of hands median 0.66, none under 0.2. Refusal "own work worth" 33,538.
- No target set for C; hunger and extinction readings vary by run, p-values all above 0.14.

## Surprises
1. The family-worth rule barely moved the refusal: 90% -> 84%. Wood was never the only barrier, and the horizon cover share is probably high in most months.
2. B is safe but no better than base on warmth: the shortfall effect target is missed again, and cold family-days are slightly worse (not significant).
3. The price stays low even when work demand is large: broke families' wants remain the only demand, paying-only 0.
4. C is the only arm that moves the price signal (with-work reading above base in a third of short-store months) and the supply, at the cost of food (13,375).

## Caveats
12 towns, one run per arm each; only large effects show, and single towns diverge (balanced_s1 etc.). Wall-clock readings on a loaded machine. Base and A are WOOD4M's runs (the harness and the code with the meta off are unchanged).

## Recommendation
Merge the code (meta off, byte-identical, tests and gate pass: 95 of 95) but keep `wood_need_value` off by default. B misses both effect targets (shortfall, real choices) and moves food at winter's end close to its safety line; it makes the bargain more honest to the owner's rule but not measurably warmer. Next step worth measuring is C as a player option (community buys wood), which is where the movement is, and a check of the cover share in refusals (log the uncovered share per refusal) before any further change to the bargain.
