# LEAD5: neglect costs (meta `neglect_lapses`)

Engineer, 2026-12-05, branch sprint/2026-11-27/lead5 (base 20bc3f7). Targets were stated in the brief before any measured run.

## The change (meta `neglect_lapses`, off by default, not saved)

LEAD1 found that an unanswered petition lapses to the good answer, so a town left alone plays the best answer for newcomers (everyone stays) and spends nothing. With the meta:

- **Newcomer petition lapses**: no one welcomed the family, so it moves on. `TownPetitions.apply_answer`'s existing removal (release work, erase household, one family back to the region's pool, `update_shelter_counts`, `auto_assign_workers`) is now `send_on(city, household, tally)`; `turn_away` calls it with `turned_away_households`, a neglected newcomer with `departed_households`, the tally a family that leaves goes in (`HouseholdMigration.resolve_departure`). Counted `newcomer:neglected` in `petition_counts`.
- **Relief petition lapses**: the family's trust in the gathering falls one step (`EconomyBalance.NEGLECT_REGARD_STEP = 1.0`, the only new number; `adjust_trust`, the machinery a refusal uses) and its contentment falls by one, as a humbled family's does (`TownRelease.advance_month`), which lowers what it endures before `HouseholdMigration.get_departure_threshold` is reached. Counted `relief:neglected`. It does not leave at once; it reconsiders.
- **Work, land, calling, settler, council** lapse as before.
- **By-law answers count**: a standing rule answers in `TownPetitions.bring`/`on_arrival` before the petition opens, so it never lapses. A petition a rule passed up and left open does lapse.
- Meta off: the lapse path is unchanged (`expire` calls `apply_neglect` only with the meta). Test `tests/neglect_lapses_validation.gd`: newcomer leaves, relief costs one regard step and one contentment, other kinds lapse as before, meta off unchanged, by-law answer prevents the lapse, an answered petition is not neglected later.

Gate: 96 of 96 pass at 67c8e03 (validate ok; 4,433 s, most of it waiting for Godot slots). Commit 67c8e03.

## Setup

5 sites x 3 starts, 12 years, ordinary, `--compact=shared --every-year`, `scripts/run_divergence.ps1`, one run per town. Meta-off baselines are the LEAD3 logs (`ngg-s-pol1f/test-logs/div/LEAD2_A_none`, `LEAD3_i`, `LEAD3_iii`); my analysis script reproduces LEAD3's published numbers from them (none 39.5 mean, 5 extinct, 3.25 hardship per 100 person-years; (i) 77.3, 6, 2.37). Logs with the meta on: `test-logs/div/LEAD5_none` (`--meta=pol1a_policies,neglect_lapses`), `LEAD5_i` (`policy_sensible`, `pol1a_policies,wise_refuses_callings,neglect_lapses`), `LEAD5_iii` (`policy_sensible_reads_tools`, `pol1a_policies,calling_tools_cost,sensible_tools_strict,neglect_lapses`). Hardship deaths = hunger + cold, cumulative to year 12; person-years = sum of year-end people over years 1-12.

## Result

| Arm (year 12, 15 towns) | mean people | median | extinct | hardship deaths per 100 py | newcomers lost to neglect | relief lapses (all neglected) |
|---|---|---|---|---|---|---|
| none, meta off (LEAD2_A) | 39.5 | 31 | 5 | 3.25 (211 / 6502) | 0 | 162 lapsed, no cost |
| **none, meta on** | **24.7** | 14 | 6 | **1.18** (42 / 3552) | **383** | **67** |
| (i) sensible, callings refused, meta off | 77.3 | 32 | 6 | 2.37 | 0 | 0 |
| **(i) meta on** | 77.3 | 32 | 6 | 2.37 | 0 | 0 |
| (iii) strict tools, meta off | 61.7 | 44 | 7 | 2.57 | 0 | 0 |
| **(iii) meta on** | 61.7 | 44 | 7 | 2.57 | 0 | 0 |

The led player's lapses are zero in every town with the meta off already (it answers by rule or by hand), so the new path is never entered: **(i) and (iii) are identical, field for field, in all 15 towns** (checked on every extracted field, year 12). The led player's numbers do not move at all.

### Targets

| Target | Result |
|---|---|
| T1: with the meta on, led beats none in at least 10 of 15 towns (better led player) | **Not met by count: 8 of 15 better, 3 worse, 4 tied** ((i) vs none on). The 4 ties are towns both lose (balanced 0 and 2, rocky 1 and 2). Of the 11 towns where either lives, led is better in 8. Against none with the meta off it was 6 better, 5 worse, 4 tie; (iii) 7 better / 3 worse / 5 tied against none on (5 / 5 / 5 off). The gap improved from "a coin toss" to "led wins about 3 of 4 live towns", but it did not reach 10. |
| T2: unled with the meta on still survives on the easiest sites (fertile, forested), smaller than unled with it off | **Survives yes; smaller only partly.** Forested: 3 of 3 towns live, 118 people against 207 off (smaller, as predicted). Fertile: 2 of 3 live (fertile 1 goes extinct, 37 to 0; fertile 2 grows, 31 to 75), 86 people against 77 off, so not smaller in the sum. Over all sites: mean 24.7 against 39.5, median 14 against 31, 9 of 15 towns live against 10. Unled loses most on marginal (87 to 37), balanced (114 to 62), rocky (107 to 68). |
| T3: the led player's own numbers barely move | **Met exactly: identical.** It never lapses a petition. |

### Report items

- **Extinctions**: none on 6 (off 5): fertile 1 goes under, marginal 1 (7) lives at 15. Led (i) 6, unchanged.
- **Hardship deaths per 100 person-years**: none on 1.18 (off 3.25); hunger plus cold deaths fall 211 to 42. Not because the towns are better off: they are smaller (3,552 person-years against 6,502), and a family that is unwelcome leaves before it starves. Do not read it as a gain.
- **Newcomers lost to neglect**: 383 over 15 towns (fertile 108, forested 101, marginal 82, balanced 59, rocky 33); arrivals rose (415 against 238 with the meta off) because each family sent on returns to the pool and comes again, so the town churns: departures 456 against 221.
- **Relief lapses**: 67 neglected relief petitions (marginal 32 of them, the hungriest site; the others 4 to 11). With the meta off the same town let 162 relief petitions lapse for free.
- **Per-site (summed year-12 people, 3 starts)**: led (i) against none on / none off: fertile 212 / 86 / 77, forested 397 / 118 / 207, marginal 242 / 37 / 87, rocky 218 / 68 / 107, balanced 91 / 62 / 114. With the meta on the led player wins every site kind (against none off it lost balanced 91/114). (iii) also wins every site kind against none on (fertile 207, forested 295, marginal 229, rocky 103, balanced 92). No single dominant stance *between* sites, but one stance (led) dominates unled at every site, which was the aim. By town, the led player still ends under none on in forested 2 (44 against 80), fertile 0 (0 against 11) and marginal 1 (0 against 15).

## Surprises

1. The cost of neglect lands on newcomers, not on relief. 383 newcomers lost against 67 relief lapses, and the relief step (one trust, one contentment) rarely tips a family into leaving by itself; the unled town shrinks mainly because it no longer keeps what arrives.
2. The unled town is not uniformly worse: fertile 2 grows from 31 to 75 and marginal 1 from 7 to 15. Losing newcomers early can leave a town below the 25-household brake and the tools wall that stunts the grown towns (LEAD1), so a few towns improve by shrinking. Single towns, one run each; I did not trace why.
3. The led player is unaffected because the stand-ins answer everything through by-laws and by hand. It is a property of the stand-in, not a test of how a real player who answers some and ignores some would fare. A partial player (answers relief, ignores newcomers) is the case this meta would punish and none of the stand-ins covers.

## Recommendation

Make it the default, with the T1 shortfall noted and the owner's call on it. Reasons: it is the only change so far that costs the unled town (median 31 to 14, mean 39.5 to 24.7) while costing the led player nothing, which is the owner's principle; the led/unled gap rises from +37.9 (+22.3 for (iii)) to +52.6 (+37.0 for (iii)) in people; the led player wins every site kind; easy sites (forested, fertile 2) still survive unled, as asked. Against: T1 is 8 of 15, not 10 (4 of the 15 towns die under every stance, so 10 needs 10 of 11 live towns); the unled hardship figure is flattering and must not be quoted; whether the churn of 383 lost families is believable to a player (the same family stays away for good in the region's pool, and "no one welcomed you" is the only message) is a design question. Before flipping it: (a) a partial-leader stand-in that answers relief and ignores newcomers, to see what a half-engaged player gets; (b) the player-facing text: the newcomer card says "Unanswered, it lapses in N days and the family goes on as it would have" (`town_petitions.gd`, about line 849) and `game_menu.gd` line 112 says the same, both wrong with the meta on and to change when it becomes the default; (c) a save compatibility check is not needed, the meta is not saved, but a default flip goes through `SprintDefaults`.

## Caveats

- 15 towns, one run each, no `--repeat`; 4 towns are dead in every arm. The sign test has no power; individual towns (fertile 2 up, fertile 1 down) are single runs.
- The led arms' meta-off logs were produced at be94331 (LEAD3), the meta-on logs at 67c8e03. The (i) arm is identical in all fields at year 12, so the base game code did not drift for it; the none arm's meta-off logs are LEAD2_A's, whose rocky 0 run (107) matches LEAD3's re-check.
- One regard step and one contentment point were chosen once, not tuned; I did not vary them. The effect of the step cannot be separated from the newcomer effect in this data (relief neglects are about a sixth of the newcomer ones).
- Not saved: with the meta on, a loaded game forgets the meta like any meta.
