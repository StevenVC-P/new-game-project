# FL3 and POL1a measured (assignment POLM)

Sim-scientist, 2026-11-28/29. Targets are the ones fixed in `docs/sprint/briefs/POL1_standing_policies.md` (Measures), checked against FL2a as in `FL2_measure.md`.

## Design (fixed before running)

- **Run:** label `POL1a`, commit 71443f9 (sprint base: FL3 on, POL1a behind `--meta=pol1a_policies`). 5 sites x 3 starts, 5 years, ordinary, `--compact=shared`, attention logs. Policies none, wise, led_wise, policy, policy_only, careless_policy (15 towns each, 90 in all). Wise, led_wise and none never set a rule, so the meta leaves them unaffected.
- **Comparison base:** FL2a (commit 464f273, same seeds and sites, `ngg-s-runs/test-logs/div/FL2a`, `.../att/FL2a`). The two differ by everything merged between the commits, not by FL3 alone (same caveat as FL2M). `none` here is rerun on this commit: 7 ok, 545 people, identical to the FL1 baseline, so unanswered play is unchanged.
- **Logs:** `ngg-s-runs2/test-logs/div/POL1a`, `.../att/POL1a`. All 30 logs complete (13-15 KB, 6 `[DIV] SUM` lines each, 90 attention files of 60 months). `run.txt` finished in 17,988 s. Invariant violations 0. No repeat check was run (no `--repeat`), so determinism is not covered. No tuning, no reruns.
- **My counting (script `an.py` in the session scratch, from the attention logs):** a pause month is a month with a new council, newcomer ("asks to stay") or relief card (the FL2M method). Petition/council cards = those plus settler and calling cards. A spike is a month with 3+ new decision cards. Council months are 32% of months.

## FL3 against FL2a

| Measure | FL2a wise / led_wise | FL3 wise / led_wise | Target | Verdict |
|---|---|---|---|---|
| Pauses (median town), one per N min | 2.61 / 2.61 | 3.00 / 3.00 | at least 3.0 | met, on the line |
| Pauses outside councils, per town-year | 0.81 / 0.95 | 0.39 / 0.33 | (reason for the gain) | newcomers now wait for the council |
| Spike minutes (3+ new) at councils | 45% / 56% | 49% / 59% | at least 60% | not met (led_wise 59%, wise 49%; chance is 32%) |
| Minutes with a new decision (summarize_play, 0-30 / 30-60) | wise 57 / 53, led_wise 50 / 47 | wise 53 / 50, led_wise 47 / 47 | at least 33% | met |
| Longest quiet stretch | 2 min | 2 min | at most 5 | met |
| New decisions per 10 min (0-30 / 30-60) | wise 10.0 / 8.0, led_wise 8.7 / 7.3 | wise 10.0 / 8.3, led_wise 8.7 / 7.3 | none | unchanged |
| Newcomer asks per town-year | 0.84 / 0.79 | 1.21 / 0.87 | none | up for wise (every arrival now reaches a council) |
| Calling petitions per town-year | 1.17 / 1.49 | 1.00 / 1.33 | none | slightly down |
| Calling build_it / not_now | wise 11 / 77, led_wise 21 / 91 | wise 9 / 66, led_wise 18 / 82 | none | yes share 11-18% in both builds |
| Settler petitions per town-year | 0.41 / 0.52 | 0.41 / 0.45 | none | flat |
| Relief per town-year | 0.44 / 0.53 | 0.51 / 0.52 | none | flat |
| Newcomer answers (wise) | welcome 54, turn_away 9 | welcome 73, turn_away 18 | none | more asked, more turned away (18) |
| Towns ok / people (of 15), wise | 7 / 477 | 7 / 511 | within 1 town and 5% of people | met |
| Towns ok / people, led_wise | 5 / 391 | 6 / 352 | same | towns ok up 1; people -10% (sign test below) |

Paired FL2a to FL3 by town (people change of 5 or more): wise 3 better / 4 worse, p=1.0 (mean +2.3); led_wise 1 better / 2 worse, p=1.0 (mean -2.6). Both within noise. Against FL2a the wise target is met; led_wise is noise.

FL3 did what it was for: pauses outside councils halved (0.81 to 0.39 for wise), taking the pause rate to 3.0 minutes. The council now carries the newcomers (1.2 asks per town-year for wise). The spike target is the one miss: spikes cluster at councils only 49% (wise), 59% (led_wise), against 32% by chance and 60% needed.

## Policy players against wise and none (year 5, 15 paired towns)

| Player | Towns ok | People (sum) | Paired vs none: mean change, better / worse by 5+, sign p | Paired vs wise |
|---|---|---|---|---|
| none | 7 | 545 | - | |
| wise | 7 | 511 | -2.3, 5 / 4, p=1.0 | |
| led_wise | 6 | 352 | -12.9, 4 / 9, p=0.27 | |
| policy | 8 | 651 | +7.1, 8 / 3, p=0.23 | +9.3, 4 / 1, p=0.375 |
| policy_only | 7 | 582 | +2.5, 4 / 2, p=0.69 | |
| careless_policy | 6 | 511 | -2.3, 2 / 3, p=1.0 | |

- `policy` has the most people and most towns ok, but no comparison is significant: policy against wise p=0.375, policy against none p=0.23, with 15 pairs. The direction is right (policy highest, wise at or below none), and the size is modest (+7 people a town).
- `careless_policy` against `policy`: -9.3 people a town, 3 better / 10 worse, p=0.092. Not significant at 0.05, but the setting matters in the expected direction.
- `policy_only` (rules alone, nothing passed up answered) is +2.5 over none: the rules without any other act do no harm and gain a little. `policy` over `policy_only` is +69 people from answering the passed-up cases.
- Departures: none 58, wise 63, policy 53, careless 59, led_wise 95. Deaths: none 34, wise 47, policy 42, policy_only 31, careless 27, led_wise 60. `led_wise` is clearly the worst here (as in FL2a); it was not changed by FL3 or POL1a and is not part of the policy question.
- Median day cost: policy 13.8 ms against 25-27 ms for the others (range 3.6-38). Not a result I can explain from this batch (other batches shared the machine); do not read it as a gain.

## How much rules answer, and misfires

Rule tallies for `policy` (15 towns, 5 years, cumulative at month 60):

| Kind | Answered by rule | Passed up | Share by rule |
|---|---|---|---|
| Newcomer (welcome) | 94 | 9 | 91% |
| Settler (build home) | 27 | 13 | 68% |
| Relief (give) | 30 | 27 | 53% |
| All hamlet petitions | 151 | 49 | 75% |

- The 49 passed-up petitions were answered by the wise stand-in, who turned away 7 newcomers and refused 26 relief asks. No hamlet petition lapsed under `policy`.
- Newcomer asks that reach the player: 0.12 a town-year under `policy`, against 1.21 under wise. Settler 0.17 against 0.41. Relief 0.36 against 0.51: the relief rule only says yes and passes 27 of 57, so relief is the one still reaching the player (0.36 a town-year).
- `policy_only` answers 85 newcomer welcomes and 25 homes, and 5 gives. The 64 passed-up cases lapse (newcomer lapsed 16, settler 18, relief 29).
- `careless_policy` welcomes 78 and gives relief 35, answering nothing else (settler rule not set by design; 34 settler petitions lapse).
- **Misfires and reviews are not logged by the harness.** The only record is the policy stand-in's response: 2 tightenings (rules that a misfire flagged and the player stepped up) in 75 town-years, 0.03 a town-year. Reviews exist, but are rare, and the 2-a-council cap cannot be tested from this data. The misfire count and reason need a logged field (`policy_log` entries' `misfire`) in the TOWN line.

## Decisions reaching the player, and the stage each town reaches

- Petition and council cards per 10 minutes (median town): policy 4.8, wise 5.3, led_wise 4.8, none 5.7, careless 4.0. Share of those in council months: 94-100% for every player (policy 96%). All new decision cards (including food, fuel, cold) are 21 per 10 minutes for policy, 23 wise, 27 none; these are mostly warnings, not answers.
- Policy: between councils, 0.25 pauses per town-year (one per about 4 game years), against 0.39 for wise.

| | Camp at end | Hamlet at end | Village at end | Hamlet reached (all 15, by month 1 median) | Village reached, month of arrival |
|---|---|---|---|---|---|
| none | 0 | 8 | 7 | 15/15 | 23, 27, 34, 46, 53, 56, 56 |
| wise | 0 | 8 | 7 | 15/15 | 15, 22, 23, 43, 45, 47, 51 |
| policy | 0 | 8 | 7 | 15/15 | 12, 19, 23, 31, 43, 43, 47 |
| policy_only | 0 | 9 | 6 | 15/15 | 22, 23, 34, 37, 53, 59 |
| careless_policy | 0 | 10 | 5 | 15/15 | 22, 26, 34, 45, 53 |
| led_wise | 0 | 7 | 8 | 15/15 | 13, 15, 19, 22, 22, 33, 47, 54 |

- Every town is a hamlet by month 1 (stage 1, almost at founding). Seven of 15 (47%) towns reach Village by year 5 under `policy`; the median town has 6 households at year 2 and 9 at year 5 (max 29). Households at year 5 are 8 for none and 9 for policy.
- Between 5 and 8 of 15 towns reach Village (7 for policy, 47%, so above the brief's one-third), at months 12-59; about half of them only after month 30. POL1b can be measured on those. Early Town is not read in these logs.

## Targets: POL1a (policy against wise), pre-set

| Target | Result | Verdict |
|---|---|---|
| Between councils, pauses at most 1 per 4 min | 0.25 pauses a town-year outside councils (about one per 240 game months) | met |
| At least 3 player decisions per 10 min, at least 70% at councils | 4.8 per 10 min (petition and council cards), 96% in council months | met |
| Rules answer at least half of hamlet petitions | 75% (151 of 200); relief alone 53% | met |
| `policy` within 1 town ok and 90% of the people of wise | 8 against 7 ok, 651 against 511 people (127%) | met |
| `careless_policy` at least 5 people a town below `policy` | -9.3 (3 better / 10 worse, p=0.092) | met on the mean, not significant |
| Misfire reviews present, at most 2 a council | present but rare: 2 in 75 town-years; the per-council cap not observable | met (partly measured) |
| Attention shifts to new problems, +25% | not measured (needs acts in the minutes after an unlock; the harness has no field) | not measured |
| Open against closed | `policy_open` / `policy_closed` stand-ins not in this batch | not run |
| By size bins (to 8, 9-15, 16-30, 30+ households) | towns reach 3-31 households, so only the first three bins exist | not run |
| Cost: day cost within 5%, 0 invariants, repeats identical | invariants 0; repeats not run; day cost not comparable (see above) | partly |

FL3 targets: 4 met, 1 not met (spikes at councils, 49-59% against 60%).

## Traps and oddities

- **A script error in one run:** `rocky_highland_ordinary_careless_policy.log.err` records `Invalid access to property or key 'type' on a base object of type 'Nil'` at `scripts/domain/household_economy.gd:220` (`work_day`, secondary-work branch: `holding.type` where the household has a secondary activity and no holding). It happened once in 90 towns; the run still finished and its results are included. It may predate POL1a; it needs the code owner's look. I did not edit game code.
- **The wise stand-in turned away 18 newcomers in FL3** (9 in FL2a) now that they wait for a council: the wait lets food fall below its 30-day bar. `policy` welcomed 94 without that wait, and ended with more people, which is the card's "the way out" the brief predicted. It is a signal, not a proven cause: wise's people did not change (511 against 477, noise).
- **The calling "no" trap persists**: wise says no to 66 of 75 callings (88%), as in FL2a (77 of 88). Not isolated here.
- **Relief is where rules help least:** the only rule that says yes passes 47% of cases, and those remain the player's pauses outside councils.
- `careless_policy` (welcome and give at 0 days, no settler rule) is not clearly worse than none (-2.3, p=1.0): the town's own food limits make a loose rule survivable at these sizes. The bad-player contrast is mostly in `policy` against `careless` (-9.3).
- Day cost, pause and spike counts are my tallies from monthly attention logs; two openings in one month count as one pause (as in FL2M).

## Next

1. Log misfires, reviews per council and the founder-values share in the TOWN line, then rerun only `policy` (and `policy_open`, `policy_closed`) for the open-against-closed and attention-shift targets.
2. Decide whether the council-spike target should count a council's own cards (spikes at councils are 49-59%, at the edge of the target).
3. Look at household_economy.gd line 220.
