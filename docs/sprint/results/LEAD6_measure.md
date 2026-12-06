# LEAD6: partial leaders under neglect_lapses, and the default flip

Engineer, 2026-12-06, branch sprint/2026-11-27/lead6 (base 8db2ed0). Targets stated before the runs.

## Changes

- **Text (meta on only; meta off unchanged).** The newcomer card ends "It lapses in N days. If no one welcomes them, they will move on."; the relief card "It lapses in N days. If no one answers, the family will think less of the town's leaders." (`TownPetitions.get_lapse_line`). Other kinds and meta off keep "Unanswered, it lapses in N days and the family goes on as it would have." The game menu note (`game_menu.gd`, Petitions and councils) no longer claims every lapse lets the family go on: "Unanswered petitions lapse after a month. Each petition's card says what that costs: a family may move on or think less of the town's leaders, or may simply go on as it would have." It is true under both settings, because the menu has no city to read the meta from. Test: `test_the_cards_say_what_neglect_costs` in `tests/neglect_lapses_validation.gd`.
- **Stand-ins** in `tests/sim/divergence_check.gd`: `policy_relief_only` (sets the relief rule and answers relief as `policy_sensible` does; no by-laws, hall, newcomer, calling or council answers) and `policy_newcomers_only` (answers newcomers as `policy_sensible` does; everything else, relief included, unanswered).

## Setup

5 sites x 3 starts, 12 years, ordinary, `--compact=shared --every-year --meta=pol1a_policies,wise_refuses_callings,neglect_lapses` (LEAD5's (i) metas), one run per town, logs `test-logs/div/LEAD6_relief_only`, `LEAD6_newcomers_only`. None and (i) with the meta on are LEAD5's logs, re-read with the same script (they reproduce LEAD5: 24.7 / 14 / 6 and 77.3 / 32 / 6). Hardship = hunger + cold deaths per 100 person-years.

## Result (year 12, 15 towns)

| Arm | mean people | median | extinct | newcomers lost to neglect | relief neglected | departed | hardship per 100 py |
|---|---|---|---|---|---|---|---|
| none, meta on | 24.7 | 14 | 6 | 383 | 67 | 456 | 1.18 |
| **relief_only (p1)** | 19.4 | 5 | 7 | 351 | 0 | 426 | 0.91 |
| **newcomers_only (p2)** | 33.3 | 7 | 6 | 0 | 113 | 156 | 2.38 |
| (i) sensible, meta on | 77.3 | 32 | 6 | 0 | 0 | 212 | 2.37 |

### Targets

| Target | Result |
|---|---|
| p1 mean and median between none (24.7 / 14) and (i) (77.3 / 32) | **Not met.** 19.4 / 5, below none on both. |
| p2 mean and median between none and (i) | **Not met on the median.** Mean 33.3 is between; median 7 is below none's 14. |
| newcomers_only beats relief_only | **Met**: mean 33.3 against 19.4, median 7 against 5, 156 departures against 426. |

## Reading

- Newcomers carry the cost, as in LEAD5: leaving newcomers unanswered (relief_only) is as bad as answering nothing, or worse; answering them recovers part of the gap on the mean. Neither half-leader is a clean middle.
- relief_only is below none, although it does more than none. Likely causes, not isolated: the stand-in refuses relief when the town would drop under 30 days of food (a refusal costs the family regard, as neglect does), and these are single runs of 15 towns with 6 or 7 dead in every arm. By town, relief_only is worse than none in fertile 0 (0 against 11), forested 0 (0 against 14), rocky 0 (46 against 68) and fertile 2 (27 against 75), better only in marginal 0 and 2 and balanced 1. I did not trace why.
- **Relief neglect cost.** The logs carry no departure reason, so departures cannot be traced to `relief:neglected`. What can be said: newcomers_only lets 113 relief petitions lapse and loses no family to newcomer neglect; its 156 departures are fewer than (i)'s 212 (which answers relief) and its hardship deaths per 100 py (2.38) match (i)'s (2.37). Nothing measurable shows relief neglect costing departures or deaths. It is a small step (one regard, one contentment), as LEAD5 found.
- The hardship figure is not a gain in the unled and relief_only arms (small towns, families leave before they starve); do not quote it.

## Default flip

**Not flipped.** The director's first condition (a partial leader lands between none and a full leader) fails for both stand-ins on the median, and for relief_only on the mean too. `neglect_lapses` stays a meta, off by default; the second condition (the player is told plainly) is met by the text commit, which only shows with the meta on. Pinned references and fingerprints are untouched.

## Caveats and open

- One run per town, no repeats; medians of 5, 7 and 14 on 15 towns with 6 or 7 dead are within noise of each other. The ordering "partial leaders land under none" is therefore a reading of a noisy sample, but the "between" claim is the one the director asked to hold.
- The stand-in answers relief with `choose_wisely`, which refuses when the town would keep under 30 days' eating; a more generous relief-only player is a different arm.
- A flip would need either a test that counts p1 and p2 on a larger sample, or an owner decision that a half-engaged player is expected to do worse than a hands-off one (an acceptable reading if "the town is better run by everyone or no one" is the intent).
