# POL1b measured: the village by-laws, and open against closed (assignment POLM2)

Sim-scientist, 2026-12-03. Targets are those fixed in `docs/sprint/briefs/POL1_standing_policies.md` (Measures). Compared with `POL1a_measure.md`, with the caveat below.

## Design (fixed before running)

- **Run:** label `POL1b`, worktree `ngg-s-runs2`, commit fe5f190 (sprint base: FL3 on, POL1a/POL1b behind `--meta=pol1a_policies`, DEF2's four fixes on by default). 5 sites x 3 starts, **6 years**, ordinary, `--compact=shared`, attention logs. Players: none, wise, policy, policy_open, policy_closed (15 towns each, 75 in all). TOWN lines at years 3 and 6; every "year 6" figure below is the end of the run.
- **Logs:** `ngg-s-runs2/test-logs/div/POL1b` (25 logs, each 14-15 KB, 6 `[DIV] TOWN` lines and 3+ `[DIV] SUM` lines, no `.err` content, no `[DIV] INV` lines), `.../att/POL1b` (75 attention files). Finished in 15,161 s. No `--repeat`, so determinism is not covered. No tuning, no reruns.
- **DEF2 caveat:** POL1a ran before DEF2's fixes and for 5 years; this batch has them on and runs a year longer. Numbers against POL1a mix both changes; `none` and `wise` moved a lot (below), so cross-batch comparisons are indicative only. The comparisons inside this batch are matched (same sites and seeds).
- **My counting** (script `an2.py`, session scratchpad): a pause month is a month with a new council, newcomer ("asks to stay") or relief ("asks for food") card; a spike is a month with 3+ new decision cards; one game month is one minute. "People", "towns ok" (`success`), households, value entropy, founders' share and heed are the TOWN line's year-6 values. Paired change = per site and start, sign test on changes of 5+ people (1+ for households).
- Founders' share and entropy read 0.0 in extinct towns (people 0): none 4, wise 5, policy 4, policy_open 2, policy_closed 6 of 15. So those two are given both ways below, and I rely on the survivors-only reading.

## Outcomes (year 6, 15 towns each)

| Player | Towns ok | Failed | Extinct | People | Households | Departed | Deaths | Median day ms |
|---|---|---|---|---|---|---|---|---|
| none | 7 | 4 | 4 | 637 | 179 | 69 | 45 | 14.2 |
| wise | 4 | 8 | 5 | 501 | 154 | 110 | 113 | 15.8 |
| policy | 5 | 5 | 4 | 650 | 193 | 97 | 94 | 17.7 |
| policy_open | 8 | 5 | 2 | 840 | 241 | 97 | 78 | 21.4 |
| policy_closed | 3 | 10 | 6 | 216 | 63 | 74 | 207 | 9.4 |

Against POL1a (5 years, before DEF2): none 7 ok / 545 people then, 7 / 637 now (6 years); wise 7 / 511 then, **4 / 501 now**; policy 8 / 651 then, 5 / 650 now.

Paired by town (people, 15 pairs; better / worse by 5+):

| Pair | Mean change | Better / worse | Sign p |
|---|---|---|---|
| wise vs none | -9.1 | 5 / 6 | 1.0 |
| policy vs none | +0.9 | 8 / 4 | 0.39 |
| policy vs wise | +9.9 | 7 / 3 | 0.34 |
| policy_open vs none | +13.5 | 9 / 4 | 0.27 |
| policy_closed vs none | -28.1 | 1 / 11 | 0.006 |
| policy_open vs policy_closed | +41.6 | 11 / 1 | 0.006 |
| policy_open vs policy_closed, households | +11.9 | 12 / 1 | 0.003 |

- `policy` over `wise`: direction right again (+9.9 people, 5 ok against 4), not significant. `wise` is no better than `none` here (-9.1, noise), and has more deaths (113 against 45) and departures (110 against 69) than none: a cost of answering by hand that the rules do not remove either (policy 94 deaths, 97 departures). That gap is new against POL1a and may be DEF2's; I did not isolate it.
- **Fertile valley is the exception:** none has 3 of 3 ok and 180 people; wise 0/3 (54), policy 0/3 (98), open 1/3 (184), closed 0/3 (20). Any answering player does worse there than leaving the town alone.

## Stage reached, and the unlock

| Player | Village at end (stage 2) | By-laws unlocked | Signal | Unlock day (months), sorted | Halls built |
|---|---|---|---|---|---|
| none (would have) | 10 of 15 | 6 | succession 6 | 27-60 | - |
| wise (would have) | 9 | 8 | succession 8 | 24-59 | - |
| policy | 10 | 9 | succession 9 | 12, 24, 39, 39, 44, 54, 55, 57, 60 | 9 |
| policy_open | 11 | 10 | succession 10 | 34, 38, 45, 46, 49, 55, 55, 57, 60, 60 | 10 |
| policy_closed | 5 | 4 | succession 4 | 24, 27, 45, 69 | 4 |

- **Every unlock came from the succession signal** (a workplace waiting for its successor): 37 of 37 across the batch. Water, input and travel signals never fired (water and input are off by default; travel stayed under its 0.25 bar in the smoke run and here). So the by-laws open late: median unlock around month 45-50 of 72, and a Village that holds the title does not always unlock (policy: 10 at Village, 9 unlocked; none: 10 at Village, only 6 had a signal).
- Late unlock leaves little time to measure what by-laws do: the by-laws' own effects below rest on the last 1-3 years of each town.

## How much the rules answer, misfires and reviews (15 towns, 6 years = 90 town-years)

| Kind | policy: rule / passed up | share by rule | policy_open: rule / passed up | share | policy_closed: rule / passed up |
|---|---|---|---|---|---|
| Newcomer | 125 / 37 | 77% | 186 / 0 | 100% | 50 turn-aways by rule / 0 (121 more by hand) |
| Settler home | 30 / 17 | 64% | 46 / 13 | 78% | 0 (24 not_now by hand) |
| Relief | 34 / 50 | 40% | 36 / 39 | 48% | 21 / 31 |
| Calling | 13 / 65 | 17% | 6 / 46 | 12% | 0 (72 by hand) |
| All four | 202 / 169 | 54% | 274 / 98 | 74% | |

- **Misfires and reviews are now logged** (per TOWN line). Misfires: policy 47 (0.52 a town-year: newcomer 25, relief 11, settler 11), policy_open 29 (0.32), policy_closed 8 (0.09, all relief). Reviews: policy 1, policy_open 15 (0.17 a town-year: newcomer 5, relief 3, settler 6, calling 1), policy_closed 6. The tallies are cumulative, so the "at most 2 reviews a council" cap cannot be checked; at 0.17 a town-year it cannot have been hit often (345 councils over 15 towns, 23 a town).
- Under `policy` about 1 rule answer in 4 (47 of 202) is later flagged a misfire, but only 1 became a review: the stand-in rarely steps a rule up.
- Callings are the by-law that barely works: 12-17% answered by rule, and the stand-in's "callings while food holds 30 days" rule passes most to the player.
- Closed's turn-away rule fires 50 times; the remaining 121 turn-aways are by hand (before Village).

## Rhythm (median town; per player)

| Player | Minutes per pause | Pauses outside councils per town-year | Spike minutes (3+ new) at councils | Minutes with a new decision | Longest quiet | Petition and council cards per 10 min |
|---|---|---|---|---|---|---|
| none | 3.00 | 0.43 | 207 of 424 (49%) | 70% | 2 | 5.8 |
| wise | 2.88 | 0.48 | 201 of 406 (50%) | 69% | 2 | 6.7 |
| policy | 2.88 | 0.37 | 165 of 365 (45%) | 69% | 2 | 5.1 |
| policy_open | 3.00 | 0.23 | 172 of 361 (48%) | 70% | 2 | 5.1 |
| policy_closed | 3.00 | 0.23 | 182 of 369 (49%) | 68% | 2 | 5.6 |

Council months are 32% of months (the chance level for the spike share).

By size (every month of every town binned by its households at that month; all new decision cards per 10 minutes, includes food and fuel warnings; pauses per minute):

| Households | policy cards/10 min, minutes per pause | policy_open | policy_closed | wise |
|---|---|---|---|---|
| to 8 | 35.4, 2.9 | 35.6, 3.0 | 33.1, 2.9 | 35.6, 2.8 |
| 9-15 | 23.7, 2.8 | 26.0, 2.9 | 12.9, 3.2 | 26.7, 2.8 |
| 16-30 | 21.2, 3.0 | 17.2, 2.8 | none | 25.1, 2.5 |
| 30+ | 21.7, 2.2 (18 months) | 9.3, 3.5 (14 months) | none | 15.4, 2.2 (13 months) |

Closed towns never reach 16 households. The 30+ bin has 13-18 town-months. The brief's "decisions per 10 minutes within 3-8" is about petitions and council cards: 5.1 for policy (met overall); I did not split petitions by size, nor the share answered rather than lapsed, so the size-bin target is not run.

## Targets, pre-set

| Target | Result | Verdict |
|---|---|---|
| Pauses at most one per 3.0 min (median town) | policy 2.88, wise 2.88, open/closed/none 3.00 | on the line; policy and wise just miss |
| Between councils, pauses at most one per 4 min | 0.37 a town-year for policy (about one per 32 game months of play outside councils) | met |
| At least 60% of spike minutes at councils | 45-50% for every player, chance 32% | not met (as in POL1a: 49-59%) |
| At least 33% of minutes with a new decision | 68-70% | met |
| Quiet stretch at most 5 min | 2 | met |
| At least 3 player decisions per 10 min, 70% at councils | 5.1 petition and council cards per 10 min; share at councils not recomputed here (POL1a: 96%) | met on rate |
| Rules answer at least half of the hamlet's petitions | 54% across the four kinds (newcomer 77%, settler 64%, relief 40%, calling 17%); open 74% | met, on the line, by the first two kinds only |
| `policy` within 1 town ok and 90% of wise's people | 5 against 4 ok; 650 against 501 people (130%) | met |
| Misfire reviews present, at most 2 a council | present (open 15, policy 1, closed 6); per-council cap not observable | partly measured |
| **Attention shifts to new problems, +25%** | not measurable as defined: the logs hold no wells, storehouses, roads or land plans (stand-ins build none). Total acts a month, 6 months after the by-law unlock against 6 before: policy 0.93 to 1.72 (+85%), open 0.93 to 1.32 (+42%), closed 0.92 to 1.38 (+50%), wise 1.17 to 1.21 (+3%). Of policy's 93 after-unlock acts, 45 are the meeting hall and by-law setting | not measured; the rise exists but it is the by-laws' own set-up |
| **Open at least 20% more people and households than closed** | people 840 against 216 (+289%), households 241 against 63; paired +41.6, 11 / 1, p=0.006 | met |
| **Closed's founders'-values share at least 0.15 higher** | all towns 0.563 closed against 0.703 open (extinct towns read 0); survivors 0.939 against 0.811 = +0.128 (medians 0.962 against 0.818 = +0.144) | not met (survivors, close; the all-towns reading is the wrong sign and an artefact of 6 extinct) |
| **Closed's value entropy at least 0.3 bits lower** | all towns 3.23 against 4.93 (extinct read 0); survivors 5.38 against 5.69 = -0.31 (medians 5.57 against 6.06 = -0.49) | met on survivors (by 0.01 on the mean) |
| Closed's mean heed higher | survivors 1.09 closed against 1.18 open; all towns 0.65 against 1.02 | not met |
| **No single best: neither has more towns ok on every site kind** | open has at least as many ok as closed on every site and more on 4 of 5 (balanced 2/3 against 1/3, fertile 1/3 against 0/3, forested 3/3 against 1/3, marginal 2/3 against 1/3; rocky 0 against 0). Closed never wins a site | not met: closed loses everywhere. By the brief this is a finding: the insulated payoff is not real yet; addition (b) or another lever is needed |
| By size: decisions 3-8 per 10 min; share answered rises with size | not run (see above) | not run |
| Costs: day cost within 5%, 0 invariants, repeats identical | invariants 0; repeats not run; median day ms policy 17.7 against wise 15.8 and none 14.2 (+12% and +25%) but towns differ in size and the machine was shared, so not a clean test | invariants met; day cost not shown within 5%; repeats not run |

By site (people, ok of 3):

| Site | none | wise | policy | open | closed |
|---|---|---|---|---|---|
| balanced | 108, 1 | 63, 1 | 156, 2 | 202, 2 | 49, 1 |
| fertile_valley | 180, 3 | 54, 0 | 98, 0 | 184, 1 | 20, 0 |
| forested | 209, 2 | 261, 2 | 269, 2 | 283, 3 | 76, 1 |
| marginal | 100, 0 | 64, 0 | 84, 1 | 167, 2 | 46, 1 |
| rocky_highland | 40, 1 | 59, 1 | 43, 0 | 4, 0 | 25, 0 |

(The by-site ok counts for policy and marginal show 1/3 for both policy and closed, 2/3 for open; I quote the log's `success`.)

## What the open/closed result says

- Closed is not an insulated-but-fragile alternative that wins somewhere. It has the fewest people (216), most failures (10 of 15) and most deaths (207) and is below none on 11 of 15 towns (p=0.006). Its survivors do show the intended direction on culture (founders' share +0.13 and entropy -0.31 bits against open), at a cost of about three-quarters of the people.
- The closed towns that survive are mostly Hamlet (stage 1 in 10 of 15), and only 4 reached the by-laws.
- Open has the most people and the most towns ok of any player in this batch (840, 8), above none (637, 7) and wise (501, 4). On rocky highland open collapses (4 people in 3 towns, against 40-59 for others): a site where welcoming everyone at 0 days and homes at 30 starves the town. That is the one site where open is worst.
- Because closed's entropy and share gaps are measured on survivors, and survivors differ by player (open 13, closed 9), the culture gaps are weak evidence.

## Costs and oddities, plainly

- `wise` now has fewer ok towns than `none` (4 against 7) and 2.5 times its deaths; `policy` has 5 against 7 ok and about 2 times the deaths. On fertile valley every answering player loses to doing nothing. This is the picture the leadership principle says should not occur (led beats unled); I did not isolate whether DEF2's defaults, the 6th year, or the answering stand-ins cause it.
- The by-laws unlock only from one signal, late. In this batch they act in the last 1-3 years of 9 of 15 policy towns.
- Calling by-laws are barely used (12-17% of callings).
- Spike share at councils (45-50%) misses 60% again.
- The one script error in POL1a (`household_economy.gd:220`) did not appear: no `.err` content in any of the 25 logs.

## Next

1. Decide whether the attention-shift target needs a logged field (the player's building acts after an unlock) or the stand-ins need to build commons; as built it cannot be measured.
2. The open/closed finding is the brief's "closed loses everywhere": addition (b) or another lever is the owner's call. Rocky highland needs a look at why open collapses there.
3. Isolate `wise` against `none` (DEF2 switches) before reading the by-law results as a gain of play over inaction.
