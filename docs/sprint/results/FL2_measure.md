# FL2 measured against FL1

Assignment FL2M. Sim-scientist, 2026-11-27/28. For owner decisions 9 and 10.

## Design (fixed before running)

- **New:** label `FL2a`, commit 464f273 (sprint base, FL2 merged), policies wise, led_wise, generous, strict. 5 sites by 3 starts, 5 years, ordinary, `--compact=shared`, attention logs. Logs: `ngg-s-runs/test-logs/div/FL2a`, `.../att/FL2a`.
- **Base:** FL1 runs `ngg-flp-runs/test-logs/div/FLP1a` (none, wise, led_wise) and `FLP1b` (careless, generous, led, strict), commit cdb749f, same settings. FLP1a's `none` is the shared no-player baseline (FL2 does not change unanswered play).
- First FL2a attempt failed at once (the fresh worktree had no `.godot` import cache, so every script failed to parse); I ran `--import` and reran the identical batch. No result was seen before the rerun.
- 20 of 20 logs complete. Invariant violations 0, repeats that differed 0 (60 towns). No tuning.

## Headline table

| Question | FL1 | FL2 | Verdict |
|---|---|---|---|
| New decisions per 10 min (minutes 0-30 / 30-60, median) | wise 9.3 / 7.7, led_wise 8.0 / 5.7, strict 11.0 / 8.0, generous 9.7 / 7.3 | wise 10.0 / 8.0, led_wise 8.7 / 7.3, strict 10.7 / 7.3, generous 9.3 / 7.3 | Same rhythm; FL2 slightly higher for the wise players |
| Minutes with a new decision | 50-70% (wise 63 / 53, led_wise 57 / 50) | 47-57% (wise 57 / 53, led_wise 50 / 47) | Around half, borderline; led_wise 30-60 is just under half. Not better than FL1 |
| Longest quiet stretch | 2 min (median and worst) | 2 min | Good, unchanged |
| Spikes: minutes with 3+ new (0-30 / 30-60) | wise 7% / 0%, led_wise 3% / 0%, strict 7% / 0%, generous 7% / 0% | all 10% / 3-7% | Some spikes, a little more than FL1; busiest minute 4 in both |
| Spikes that fall at councils (my count, all 60 months of each town) | 35-38% of spike minutes (wise 88 of 250, led_wise 42 of 110) | 40-56% (wise 119 of 266, led_wise 98 of 174, strict 127 of 309, generous 124 of 317) | Councils are a third of months, so spikes cluster at councils only mildly more than chance; led_wise is clearest (56%) |
| Pauses per real minute (councils + relief + newcomer opening months) | one per 2.7-2.8 min (0.36 of months) | one per 2.5-2.8 min (0.36-0.40 of months) | Slightly over the "one per three minutes or less" target in both; FL2 a little busier |
| Relief petitions opened per town-year | wise 0.48, led_wise 0.33, generous 0.37, strict 0.37, none 0.31 | wise 0.44, led_wise 0.53, generous 0.33, strict 0.39 | Not the clear rise the review expected: up for led_wise, flat or down for the others |
| Newcomer asks per town-year | 0.41-0.60 | 0.55-0.84 | Up (wise 0.48 to 0.84, led_wise 0.47 to 0.79) |
| Calling petitions, yes / no (build_it / not_now) | wise 24 / 30, led_wise 35 / 20 | wise 11 / 77, led_wise 21 / 91 | Many more callings reach the player and far more are answered no; yes share fell from 44% to 13% (wise) and 63% to 19% (led_wise) |
| Towns ok / people (sum), of 15 | wise 4 / 257, led_wise 3 / 213, generous 2 / 226, strict 6 / 367 | wise 7 / 477, led_wise 5 / 391, generous 4 / 310, strict 6 / 329 | wise, led_wise and generous up; strict about the same |
| Wise and led_wise against none (none: 7 ok, 545 people) | wise -19.2 mean people (4 better / 7 worse); led_wise -22.1 (1 / 9) | wise -4.5 (6 / 5); led_wise -10.3 (4 / 7) | Still not above none, but the gap narrowed. wise now ties none on towns ok (7 vs 7); people 477 vs 545 |
| Bad players against none | generous -21.3, careless -16.7, strict -11.9 | generous -15.7, strict -14.4 | Below none, as expected |
| Owner's test: spread across players at one site vs across sites for one player | players 17.4 vs sites 12-40 | players 16.4 vs sites 19.2-30.2 (wise 30.2, led_wise 29.6, none 33.4) | Fails: the site spread is larger for every policy (and larger than the player spread) |

Paired FL1 to FL2 by town (same site and start): wise+led_wise 30 pairs, median people change 0 [-14, +118], ok 7 to 12, 11 better / 4 worse by 5+, sign test p=0.118, within noise. generous+strict 30 pairs, median change 0 [-25, +74], ok 8 to 10, 5 better / 4 worse, p=1.0, within noise. The towns-ok and people-sum gains for wise and led_wise are suggestive, but the paired test calls them noise.

All FL2a: 60 towns, 22 ok, 26 failed, median 20.5 people; FL1a 45 towns 14 ok, FL1b 60 towns 18 ok. Day cost 55.6 ms median (FL1b 49, FL1a 71): no cost change.

## Verdicts

- **Rhythm:** met, as in FL1. A steady stream (about 7 to 10 new decisions per 10 minutes, no quiet stretch over 2 minutes), though the share of minutes with a new decision sits near half (47 to 57%).
- **Spikes:** present, slightly more than FL1, mildly tied to councils. The council seasons do not clearly gather the decisions; most 3+ minutes fall outside council months.
- **Busy:** pauses come about every 2.5 to 2.8 minutes, a little more often than the three-minute target; FL2 is the busier of the two. The rise comes from newcomer asks (up about 50%), not from relief.
- **Answers matter:** partly. wise improved a lot on FL1 (7 ok, 477 people, tied with none on towns ok) but is not above the no-player baseline on people; the bad players are below none. The sign test does not separate FL2 from FL1.
- **Play beats site:** no. The spread of people across players at one site (16.4) is below the spread across sites for every player but strict (19.2).

## Traps and oddities

- **Calling answers:** the wise players say no to callings 77 of 88 (wise) and 91 of 112 (led_wise) times in FL2, against 30 of 54 and 20 of 55 in FL1. Either more callings now come with a cost the player sees, or the card shows less than it should. Not isolated here; a `--meta=wise_refuses_callings`-style switch run would separate the two.
- **wise still does not beat none** on people. The no-player baseline is strong here (7 of 15 ok, 545 people), and `none` was run at the FL1 commit, not on this one.
- Relief petitions did not rise as the review expected. Only the led_wise player saw more (0.33 to 0.53).
- Spike and pause counts are my own tally from the attention logs by month (a day-level count was not available, so two openings in one month count as one pause). The summarize_play figures above come from the script.
- Comparison caveat: FL1 and FL2 runs are at different commits (cdb749f against 464f273), so any FL1-to-FL2 difference includes everything merged between them, not only FL2. Same seeds and sites. Each policy has 15 towns.

## Next

Run a switch that makes the wise player stop refusing callings (or one that shows the calling cost on the card) to see whether the 77 no answers cost or save towns; and a `none` run on this commit to confirm the shared-baseline assumption.
