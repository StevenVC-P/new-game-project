# POL1dM measured: closed and selective towns over 12 years

Sim-scientist, 2026-12-03. Targets are those of `docs/sprint/briefs/POL1d_closed_towns.md` section 6, fixed before running.

## Design

- **Commit** cf9d6f3 on `sprint/2026-11-27/pol1d` (base 021d602: turned-away families are no longer counted as old-age deaths). It adds the `policy_selective` stand-in to `tests/sim/divergence_check.gd`. No game code changed.
- **Stand-in.** Welcome a newcomer only if (a) the community's food holds 30 days and (b) the family holds at least 2 of the town's 3 most common values (`CultureValues.count_values` over the households already here, ties by id; checked with `CultureValues.has_value`). Otherwise turn away. Settlers' homes refused, relief and the rest as `policy_closed`, no newcomer by-law at Village (it stays by hand at every size).
  - **Departure from the brief.** The brief names `get_defining_values` (a family's three *least* shared values). That reads how odd a family is, not how much it shares the town's ways, so I used the town's commonest values instead. This is my reading of "shares the town's values".
- **Batch.** 5 sites x 3 starts (as POLM2), 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year --attention-log`. Players: none, policy_open, policy_closed, policy_selective (60 towns, 15 each). TOWN lines at every year end.
- **Runs.** The first runner (POL1dM) died to a usage limit after 15 of 20 logs. I reran only the missing five: `policy_closed` balanced and marginal (POL1dM_b), `policy_selective` all five sites (POL1dM_c). Same commit and arguments. The first runner's partial `marginal_policy_closed` log (4 years) was overridden by the rerun. All 20 logs have 36 TOWN lines and a y12 SUM; no `.err` content. POL1dM_b and POL1dM_c `run.txt` say finished; the original POL1dM `run.txt` has no finished line (runner died).
- **Logs:** `ngg-s-pol1d/test-logs/div/POL1dM`, `POL1dM_b`, `POL1dM_c`; attention logs `test-logs/att/POL1dM*`.
- **Check on determinism.** The none, open and closed numbers at year 6 equal POL1b's (216 people closed, 840 open, 637 none), so the new commit reproduces the earlier batch there. There were no `--repeat` runs.
- **Counting.** People, households, deaths, departures, turned away and arrivals are cumulative TOWN-line values summed over 15 towns; deaths are hunger plus cold (people); old age is households (now corrected). Survivors are towns with people above 0 (extinct towns read 0 for founders' share, entropy and heed). Paired change is per site and start; sign test on changes of 5+ people (1+ for households, ok).

## Outcomes (15 towns each)

| Year | Player | Towns ok | Extinct | People | Households | Hunger / cold deaths | Old age (hh) | Departed | Arrived | Turned away |
|---|---|---|---|---|---|---|---|---|---|---|
| 6 | none | 7 | 4 | 637 | 179 | 18 / 16 | 11 | 69 | 115 | 0 |
| 6 | open | 8 | 2 | 840 | 241 | 57 / 4 | 17 | 97 | 186 | 0 |
| 6 | closed | 3 | 6 | 216 | 63 | 19 / 4 | 13 | 74 | 184 | 171 |
| 6 | selective | 5 | 4 | 341 | 98 | 15 / 7 | 13 | 53 | 195 | 173 |
| 12 | none | 7 | 5 | 592 | 164 | 102 / 109 | 68 | 221 | 238 | 0 |
| 12 | open | 2 | 7 | 317 | 106 | 311 / 165 | 73 | 390 | 312 | 0 |
| 12 | closed | 3 | 9 | 208 | 55 | 22 / 12 | 44 | 91 | 371 | 362 |
| 12 | selective | 6 | 5 | 447 | 116 | 17 / 28 | 65 | 83 | 469 | 430 |

- **Open collapses between years 6 and 12**: 840 to 317 people, 8 ok to 2, 7 extinct, 476 hardship deaths against 61 at year 6. People by year for open: 292, 387, 457, 614, 741, 840, 841, 839, 632, 369, 310, 317. By year for selective: 267 to 447, rising every year from year 3. Closed: flat at 216-276 then slowly down.
- **Selective is nearly closed in practice.** It welcomed 39 of 469 arrivals (8%), closed 9 of 371. The two-of-three-commonest-values test is strict. So this run tests "very selective", not "half open".

## Paired sign tests (people at year 12, 15 pairs, better / worse by 5+)

| Pair | Mean change | Better / worse | Sign p | Households (1+) |
|---|---|---|---|---|
| closed vs none | -25.6 | 0 / 10 | 0.002 | 0 / 10, p 0.002 |
| selective vs none | -9.7 | 3 / 6 | 0.51 | 2 / 8, p 0.11 |
| selective vs open | +8.7 | 6 / 3 | 0.51 | 6 / 4, p 0.75 |
| selective vs closed | +15.9 | 6 / 0 | 0.031 | 7 / 2, p 0.18 |
| open vs none | -18.3 | 3 / 7 | 0.34 | 3 / 7, p 0.34 |
| open vs closed | +7.3 | 5 / 3 | 0.73 | 6 / 3, p 0.51 |

At year 6 (as POL1b plus selective): open vs closed +41.6 (11 / 1, p 0.006); selective vs open -33.3 (2 / 10, p 0.039); selective vs closed +8.3 (4 / 0, p 0.125; households 6 / 0, p 0.031); selective vs none -19.7 (1 / 11, p 0.006).

## Targets

| Target | Result | Verdict |
|---|---|---|
| 1. Closed and selective: no more hardship deaths per 100 person-years than open | Over 12 years (person-years = year-end people summed over the years): open 7.17 (476 deaths), none 3.25, closed 1.20 (34), selective 1.05 (45) | **Met**, by a wide margin |
| 2. Closed forms at least 3 households in town between years 6 and 12 (median town) | Not measurable: the TOWN line has no "households formed in town" or births field. Proxy, household change 6 to 12 in towns surviving both: closed median 0 ([+1, -2, -3, +4, 0, 0], 6 towns); selective median +1.5; none 0; open -17 | **Not shown** (proxy only, and it points the wrong way) |
| 3a. Selective: towns ok at least none's on at least one site kind | Year 12 ok by site (none / selective): balanced 1/1, fertile 2/2, forested 2/2, rocky 1/1, marginal 1/0 | **Met** (equal on four; never above none) |
| 3b. Selective: people at least 50% of open | 447 against 317 (141%); year 6: 341 against 840 (41%) | **Met at year 12**, not at year 6 |
| 3c. Selective: founders' share at least 0.15 above open on survivors | Year 12 survivors: 0.887 against 0.761 = +0.126 (medians +0.11); year 6: 0.941 against 0.811 = +0.130. In the seven towns where both survive, paired +0.149 | **Not met** (close; the paired reading is on the line) |
| 4. Selective survivors' heed at year 12 against open's | 1.068 (median 1.12) against 1.046 (1.08); closed 1.022, none 1.009 | **No clear gap** (+0.02; survivors differ by player, so noise) |

Value entropy on survivors (year 12): none 5.82, open 5.66, closed 5.55, selective 5.61. Year 6: 5.93 / 5.69 / 5.38 / 5.68. Selective is 0.05 bits below open at year 12, so no insulation shows in entropy.

## Trade mix of surviving closed and selective towns, year 12

| Player | Surviving towns | Mean households | Towns with exactly one toolmaker | One woodcutter | No toolmaker | Any of farm / toolmaker / woodcutter with a single holder |
|---|---|---|---|---|---|---|
| open | 8 | 13.3 | 4 | 2 | 1 | 5 of 8 |
| closed | 6 | 9.2 | 3 | 2 | 1 | 5 of 6 |
| selective | 10 | 11.6 | 6 | 3 | 3 | 8 of 10 |

Selective's survivors are fragile in the same way as closed's: most have one toolmaker, and three have none. Household counts are small (median survivor about 11).

## By site, year 12 (people, ok of 3)

| Site | none | open | closed | selective |
|---|---|---|---|---|
| balanced | 114, 1 | 36, 0 | 51, 1 | 74, 1 |
| fertile_valley | 77, 2 | 13, 0 | 11, 0 | 93, 2 |
| forested | 207, 2 | 174, 1 | 82, 1 | 181, 2 |
| marginal | 87, 1 | 94, 1 | 27, 0 | 32, 0 |
| rocky_highland | 107, 1 | 0, 0 | 37, 1 | 67, 1 |

## What this says

- **Corrected, the brief's deaths finding holds and extends.** Closed and selective have the fewest hardship deaths per person-year (1.2 and 1.05). Open has the most (7.2): its fast growth to 840 people at year 6 is overrun later, and it loses 520 people in years 7-12.
- **Selective is not better than closed in people early** (+8 at year 6, 4 / 0, not significant) but pulls away over 12 years (+16 at year 12, 6 / 0, p 0.03). At year 12 it has more people than open (447 against 317), though a paired test against open is noise (+8.7, p 0.51).
- **The brief's "no single best" test**, now over 12 years: open is no longer ahead. Open has 2 ok and 7 extinct; selective 6 ok and 5 extinct; none 7 ok and 5 extinct. Selective has at least as many ok towns as open on 4 of 5 sites (marginal: 0 against 1). But none matches or beats selective on every site, so selective does not beat leaving the town alone.
- **The culture payoff is real but small.** Founders' share on survivors is +0.13 over open (the +0.15 target is missed by 0.02), entropy is not lower than open's, and heed does not exceed open's. The payoff the owner described ("a powerful insulated culture") is not visible in heed. Option C's trigger in the brief was "at year 12, survivors' heed not above open's": it is not above (+0.02, noise).

## Costs and caveats

- **Noise.** 15 towns a player, 3 starts per site, one run each. Survivor-only means (founders' share, entropy, heed) rest on 6-10 towns and the survivor sets differ by player. Only the closed-vs-none, selective-vs-closed and open-vs-closed (year 6) sign tests are below 0.05; the rest are inconclusive. Several of these pairs also look at more than one year, so one in twenty would pass by chance.
- **Selective is almost total refusal** (8% welcomed). The strictness of the value test is my choice; a looser test (one of three, or half the town's values) might sit between selective and open. Not run.
- **Not measured:** births and children reaching work age (no TOWN field; the brief expected "households formed in town" as a new field, which would need a game or harness change beyond the one permitted), repeats for determinism, day cost on a clean machine (the machine ran other batches; median tick ms 5.5-13 and not comparable across players).
- **Invariants:** no `.err` content in any of the 20 logs; the batch's own `[DIV] INV` lines were not separately counted beyond that.

## Next

1. Add a "households formed in town" and births field to the TOWN line, then rerun closed and selective from year 6 to measure target 2 directly.
2. Run a looser selective rule (one of the three, or at least half of the town's values) to find where the open-to-selective dial sits; the brief's option B depends on it.
3. Look at why open collapses after year 6 (its hunger deaths are 5 times closed's even though it has far more people): it may be a land and food limit worth its own check.
