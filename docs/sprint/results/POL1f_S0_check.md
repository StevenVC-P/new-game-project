# POL1f S0 check: fit distributions under open and selective (no behaviour change)

Engineer (sonnet), 2026-12-04. Commit f7186d0 on `sprint/2026-11-27/pol1f` (base 087b050). Brief: `docs/sprint/briefs/POL1f_cohesion_friction.md`, sections 2a, 4, 6 (S0, S0 check).

## What ran

- **Identity check.** One town (balanced, ordinary, policy_open, start 1), 6 years, `--compact=shared --every-year`, meta `pol1a_policies` against `pol1a_policies,pol1f_cohesion`. All 6 TOWN lines are identical once the `pol1f_cohesion` block and the timing and memory fields are removed (labels `S0id_off`, `S0id_on`). S0 changes no play.
- **Batch** (`S0check`, 10 runs, `run_divergence.ps1 -Parallel 1`): 5 sites (rocky_highland, fertile_valley, forested, marginal, balanced), ordinary, start 1, 12 years, `policy_open` and `policy_selective`, `--compact=shared --meta=pol1a_policies,pol1f_cohesion --every-year`. Logs: `test-logs/div/S0check`. All 10 finished, no failures.
- Constants as provisional: FIT_PIVOT 0.30, FIT_SPAN 0.20. A newcomer is a household that came in by arrival; natives are founders and the town's own children.
- Sample: 5 towns per stance and one start. Only surviving towns have households: open lost 2 towns by year 12 (fertile_valley, rocky_highland; year 6 rocky_highland had 1 household), selective lost 1 (balanced). Treat everything as indicative, not tested.

## Fit distribution (household-weighted over surviving towns; fit = shared / held; belonging at the provisional constants)

| Stance | Year | All (n, fit, belonging) | Natives | Newcomers | Strangers / between / of the town's ways |
|---|---|---|---|---|---|
| open | 1 | 30, 0.324, -0.01 | 29, 0.326 | 1, 0.273 | 7 / 17 / 6 |
| open | 6 | 60, 0.301, -0.23 | 32, 0.363 | 28, 0.229 | 29 / 19 / 12 |
| open | 12 | 72, 0.176, -0.67 | 27, 0.231 | 45, 0.143 | 61 / 8 / 3 |
| selective | 1 | 29, 0.314, -0.05 | 29, 0.314 | none | 8 / 16 / 5 |
| selective | 6 | 37, 0.466, +0.38 | 24, 0.454 | 13, 0.490 | 5 / 10 / 22 |
| selective | 12 | 34, 0.364, +0.05 | 10, 0.251 | 24, 0.411 | 11 / 9 / 14 |

Year 1 is the same founders in both (small differences are the first year's play). Per-town means and medians are in the TOWN lines (`pol1f_cohesion`: `all`, `native`, `newcomer`, `bands`, `arrivals`).

## What it shows

- **Open against selective: fit separates them, in the intended direction.** Mean fit at year 6 is 0.30 against 0.47, and at year 12 0.18 against 0.36. Open's newcomers sit well below its natives (0.23 against 0.36 at year 6; 0.14 against 0.23 at year 12), so open towns do fill with strangers. By year 12, 61 of 72 open households read "a stranger here" at the provisional constants.
- **Newcomers against natives splits by stance.** In open they are clearly lower. In selective they are *higher* than natives (0.49 against 0.45 at year 6; 0.41 against 0.25 at year 12): the stand-in only admits families holding 2 of the town's 3 commonest values, and as admitted families become the majority, the old founders become the odd ones (the relative-fit effect of brief 2c). So "newcomer" does not mean "stranger" in a selective town; that is as designed, but a player may find a stranger who is a founder.
- **Riskiest assumption: holds, with caveats.** The separation is large against the small samples (5 towns), but it comes with survivorship (open's weakest towns died) and it is one start. The 0.1-0.2 gap in belonging inside a stance is bigger than between-site noise at years 6 and 12, but I can't give a sign test on 5 pairs.
- **Founders alone span the bands** at year 1 (7 strangers, 17 between, 6 of the town's ways in open): the pivot at 0.30 sits near the founders' median fit (0.35), so a fresh camp already reads partly "stranger", before the 5-household small-town rule matters (all 6 founders have 5 others, so it is active from day one).
- **The clash term dominates the "stranger" band.** Nearly every family clashes with something: 85 of 102 open arrivals and all 50 selective arrivals seen held at least one clashing value. Three clashes alone cost -0.3 of belonging. So "at least one clashing value" is not a discriminating test (see below).

## Collision rate (counted at arrival, the day the family is first seen in town)

Brings a needed trade = `TownPetitions.get_brings` non-empty (family trade; a newcomer has no workplace yet). Collides = brings and at least one clashing value. Strict = brings and (belonging <= -0.33 or 2+ clashes), the brief's reading.

| Stance | Arrivals seen (of `arrived_households`) | Bring a needed trade | Any clash | Collide (any clash) | Collide (strict) |
|---|---|---|---|---|---|
| open | 102 (104) | 42 (41%) | 85 (83%) | 33 (32%) | 34 (33%) |
| selective | 50 (143) | 27 (54%) | 50 (100%) | 27 (54%) | 26 (52%) |

By arrival year (open: seen / collide): y2 7/3, y3 8/4, y4 14/2, y5 3/0, y6 8/0, y7 9/0, y8 16/2, y10 5/4, y11 11/4, y12 17/12 (late arrivals read as strangers against an older, more settled town). Selective: y8 11/7, y9 8/4, y10 4/3, y11 4/2, y12 5/4.

- **Open's rate (about a third) is inside the brief's 10-50% window.** Selective's (about a half) is at its top edge and is not trustworthy: **the selective count is a biased sample.** Only 50 of 143 arrivals were visible at the day-end check: the rest are gone (turned away) before the harness looks, so it misses most of the turned-away newcomers, which is exactly the group a card would show. Arrivals counted for open are 102 of 104. To count selective's collision rate properly the harness needs a hook at `TownPetitions.on_arrival` or at the card (a game-code change, outside S0's "read-only"), or the S3 batch can count from the petition. I did not add it.
- **"At least one clashing value" separates nothing** (83% to 100% of arrivals have one), so S3 should count the strict reading, or a threshold on belonging.

## Recommendation for FIT_PIVOT and FIT_SPAN (the director sets them)

The aim is that "a stranger here" and "of the town's ways" both occur in both stances, and not just in one town kind. At 0.30 / 0.20, "of the town's ways" needs a fit of 0.50, which an open town reaches almost never after year 6 (3 of 72 at year 12), while "stranger" (fit 0.10 or below, or clashes pulling belonging under -0.33) swallows open at year 12 (61 of 72). That is every family a stranger, which tells the player nothing.

- **Recommend FIT_PIVOT 0.25, FIT_SPAN 0.15.** A fit of 0.40 reads fully "of the town's ways" and 0.10 fully "a stranger here". With selective's year-6 mean of 0.47 most families would read "of", with open's year-6 mean of 0.30 mostly "between", and strangers would be the low tail in both. This is a recommendation from five towns; it will not fix open at year 12 (mean fit 0.18, where most fall to strangers whatever the pivot, because the town's "widely held" values thin out as origins mix).
- **Consider** halving the clash penalty (CLASH_STEP 0.10 to 0.05, cap 0.3 to 0.15), since clashes are near universal and push belonging down by 0.2-0.3 for almost every family. If you keep it, expect "between ways" to be rare.
- Also worth deciding before S1: whether "widely held" should keep its one-third bar in towns past about 20 households, where fit falls toward 0.1-0.2 for natives too (marginal and forested open at year 12: native fit 0.12 and 0.21).

## Notes

- `get_ways` is pure with no cache; it reuses `TownPetitions.get_value_fit` (and so `CultureValues.get_fit`), so the card and the measure share one definition. Tests: `tests/pol1f_fit_validation.gd` passes, and `tests/town_petitions_validation.gd` passes.
- TOWN-line field: `pol1f_cohesion` (bands are keyed by name and sorted, so the order in the JSON is stranger, between, of).
