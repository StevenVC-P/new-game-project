# POL1fM: cohesion and friction measured (POL1f slice S3, also POL1dM2's stand-ins)

Sim-scientist, 2026-12-04. Design fixed before the batch ran; results below the design are filled in after.

## Design (recorded before running)

- **Base** e157af5 plus this harness commit, branch `sprint/2026-11-27/pol1f-s3`. Only `tests/sim/divergence_check.gd` changed; no game code.
- **Size:** 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --every-year`; stand-ins none, policy_open, policy_selective, policy_skills, policy_mixed. Arm OFF `--meta=pol1a_policies,pol1f_read`; arm ON `--meta=pol1a_policies,pol1f_cohesion`. 150 towns. Runner `scripts/run_divergence.ps1`, labels `POL1fM_off`, `POL1fM_on`.
- **Targets and guards** as the brief's section 5 and the director's assignment (listed with the results).
- **Reproduction check (done):** balanced, start 1 of the sites, 6 years, OFF with `pol1f_read`, against POL1dM's year-6 line for none, open and selective. Year-6 people, households, arrived, departed, turned away, hunger deaths, entropy and heed are identical for all three (balanced start 0: none 0 people; open 8 people, 3 households; selective 19 people, 7 households, heed 1.19). So the harness reproduces POL1dM, including the finding below.

### Changes recorded before running

1. **The committed `policy_selective` never applied its rule (found while reading it).** `answer_petitions` has no branch for `how == "selective"`, so it fell to the default (`answers[1]`) for *every* petition: newcomers turned away, settlers "not now", work declined, callings not now, relief refused. `newcomer_shares_ways` was defined and never called. POL1dM's logs agree: no `newcomer:welcome` in any selective town (turn_away 2 to 57 a town); the 39 "welcomed" there were arrivals that never reached a petition (pacing). So **POL1dM's "selective" was a total-refusal-by-hand player that also declined work and callings**, and the S0 check's selective data (and "the stand-in only admits families holding 2 of 3 values") describe the same player. Fix in this harness: newcomers by the test, settlers' homes refused (as closed), everything else as the wise player answers (the documented rule). Reproduction above was run on the unfixed code first; every selective figure from POL1dM and S0 is therefore not comparable with this batch's selective.
2. **skills and mixed as the director wrote them are the same player** (skills: welcome if brings and food holds; otherwise as selective. mixed: welcome if brings OR shares, food holds). Both reduce to `food and (brings or shares)`. To get two players, mixed carries the brief's section 5 cap: welcome a bringer only with at most 1 strong clash, otherwise only if it passes selective's test. skills stays as written.
3. **"Strong clash":** a clashing value (`TownSocial.get_ways["clashing"]`) the newcomer holds at strength 2 or more (`SocialDecisions.CLASH_PAIR_STRENGTH`, the S1 ruling). Strict collision = brings a needed trade (`get_brings`, 0-1 holders) and (belonging <= -0.33 or 2+ strong clashes). S0's loose reading (2+ clashes of any strength) is also reported.
4. **Collision counting at the decision** (`note_decision`, before the stand-in answers, once per petition) so turned-away families count. Stances that never decide by hand (none lets petitions lapse, open welcomes by rule) are counted from arrivals as in S0.
5. **Added (read-only, same in both arms):** births (a rise in a household's young children), households formed in town (new households with a parent or generation above 0), household-days and person-days (for rates), weekly bands with departures credited to the band last read and stranger exposure, and the `TownSocial` counters (help weeks, shares, share requests, disputes raised, settled, let pass).
6. **Tipping share: not measurable without game hooks.** The terms are summed inside `SocialDecisions.get_*_desire`, called from the tick, and the decision's score is not kept anywhere (a household keeps one note text). Rebuilding it from the harness at day's end would not be the decision's own state. Reported as not measured; the on/off differences in the decision counters are the available evidence.

(Addendum to change 4: the arrival tally also counts the strong-clash strict reading, so open and none, which never decide by hand, get the same reading. The first batch start was killed after 20 s and restarted for this; no results were read from it.)

## Runs

150 towns (75 a arm), all 50 logs have 36 TOWN lines, `run.txt` says finished for both (`POL1fM_off` 6,180 s, `POL1fM_on` 8,603 s, Parallel 2), no `.err` content, no `[DIV] INV` lines. Logs: `test-logs/div/POL1fM_off`, `POL1fM_on`. Reproduction: OFF with `pol1f_read` gives POL1dM's year-6 totals for none and open exactly (637 and 840 people, 179 and 241 households, none's 18 + 16 hunger/cold deaths = 34 here). No `--repeat` runs. One run each per town, so everything is noisy; sign tests count changes of 5+ people.

## Outcomes (15 towns a row; people, towns ok of 15, extinct)

| Year | Stance | OFF ok / ext / people | ON ok / ext / people | Hardship deaths per 100 person-years OFF / ON |
|---|---|---|---|---|
| 6 | none | 7 / 4 / 637 | 5 / 5 / 558 | 0.55 / 0.64 |
| 6 | open | 8 / 2 / 840 | 7 / 4 / 688 | 0.96 / 1.38 |
| 6 | selective | 5 / 4 / 286 | 4 / 6 / 221 | 0.64 / 1.07 |
| 6 | skills | 4 / 4 / 304 | 4 / 5 / 266 | 0.80 / 0.81 |
| 6 | mixed | 4 / 4 / 304 | 4 / 5 / 263 | 0.73 / 0.85 |
| 12 | none | 7 / 5 / 592 | 5 / 7 / 607 | 3.44 / 3.08 |
| 12 | open | 2 / 7 / 317 | 2 / 9 / 205 | 7.47 / 6.54 |
| 12 | selective | 2 / 7 / 267 | 4 / 9 / 266 | 1.34 / 1.61 |
| 12 | skills | 3 / 8 / 272 | 3 / 8 / 375 | 1.91 / 1.68 |
| 12 | mixed | 3 / 8 / 294 | 3 / 9 / 325 | 1.74 / 1.29 |

(Per-100-person-years are cumulative deaths over the person-years to that year. "Extinct" = 0 people.) Every led stance ends well below none (about 20 people a town) in both arms, as POL1dM found for open and closed. Open still collapses after year 6.

## Targets (arm ON unless stated)

| # | Target | Result | Verdict |
|---|---|---|---|
| 1 | No stance dominates; open and selective each win a site kind | Most people at year 12 by site (3 starts summed): none wins rocky, fertile, forested, balanced; skills wins marginal. Neither open nor selective wins a kind (OFF: none 3, open marginal, mixed balanced). No stance beats all others on all four measures in 10 of 15 towns (none 1, the rest 0; OFF none 0) | **Not met** (no dominance, but open and selective win no site kind) |
| 2 | Selective's heed at least 0.10 above open's, higher in 2/3 of towns where both survive | Survivors' heed at year 12: selective 1.218 (n 6), open 0.933 (n 6): +0.285. Both survive in 4 towns, selective higher in 4/4, paired +0.262, sign p 0.125. OFF: 1.119 against 1.046, +0.07 | **Met on the means; thin** (6 survivors a side). Most of the gap is open's heed falling 1.046 to 0.933, plus selective's rising 1.119 to 1.218 |
| 3a | Open quarrels more than selective | Disputes raised per 100 household-years: open 5.33, selective 0.73 (OFF 6.41 and 1.72). Paired towns: open higher in 4, lower in 1 (the rest tie at 0), p 0.375 | **Direction met, pairs inconclusive** |
| 3b | Selective helps more than open | Help weeks per household-year: selective 1.65, open 2.15 (OFF 1.46 and 1.96). Selective higher in 5 of 14 pairs, p 0.42 | **Not met**: open helps more in both arms. The ways terms did not change it (selective 1.46 to 1.65, open 1.96 to 2.15) |
| 4 | Led/unled gap (people, year 12) no smaller than OFF less 5 | Mean of the four led stances minus none: ON -20.9, OFF -20.3, change -0.6 | **Met**, but the gap is negative in both arms: led towns are 20 people below unled |
| 5 | Open ON at least 90% of OFF | People: year 6 688 against 840 (0.82), year 12 205 against 317 (0.65). Paired mean -10.1 (4 better / 7 worse, p 0.55) and -7.5 (2 / 5, p 0.45) | **Not met on the totals; not significant by sign test.** Open is also the most volatile arm, so this may be noise, but it is the direction the brief feared |
| G1 | Selective entropy not 0.3 bits lower | Survivors at year 12: ON 5.62, OFF 5.51 (+0.10); open -0.04 | Held |
| G2 | Strangers' departure rate under 1.5x | Departures from "a stranger here" per stranger household-year: pooled ON 0.112, OFF 0.122 (0.92x); open 1.06x (185 against 199 departures); selective 1 against 1 (too few) | Held |
| G3 | Hardship deaths up no more than 10% for any stance | Per 100 person-years ON/OFF: selective 1.61 / 1.34 (+20%, 45 against 42 deaths); open -13%, skills -12%, mixed -26%, none -10% | **Selective breaches by rate, on 3 more deaths**; the other four fell |

## Reported, no target

- **Collision rate (strict: brings a needed trade and belonging <= -0.33 or 2+ strong clashes), counted at the decision so turned-away families are included:** selective 21% ON (66 of 316; OFF 15%, 52 of 353), skills 21% (64 of 300; OFF 15%), mixed 20% (61 of 302; OFF 14%). Open and none by arrival (the families that stay): open 24% ON (60 of 250; OFF 26%), none 14% (OFF 18%). By the S0 reading (2+ clashes of any strength, brings): selective 42% ON, 31% OFF. All within the brief's 10-50% window: the dilemma is common enough to matter and is not the only kind of newcomer. Collisions rise under the meta for the hand stances (15% to 21%) because the ON towns are slightly more settled when the families arrive; I did not isolate why.
- **What stances actually welcomed (decisions):** selective 12 of 316 (4%) ON and 18 of 353 (5%) OFF; skills 50 of 300 (17%) and 42 of 313; mixed 43 of 302 and 43 of 338. Of newcomers that bring a needed trade (131 for skills ON), only about a third were welcomed: the "while food holds 30 days" gate refuses most of them. Strict collisions that were welcomed: skills 21 of 64, mixed 13 of 61, selective none. So skills "welcome" is mostly a food test, and the three hand stances differ less than their names suggest (selective, skills and mixed give identical results in several towns).
- **Births and households formed in town** (cumulative over 12 years per 100 household-years, OFF / ON): births none 45.8 / 48.4, open 41.9 / 39.9, selective 53.5 / 52.5, skills 47.5 / 48.3, mixed 49.2 / 47.9; households formed none 7.1 / 7.6, open 8.2 / 7.5, selective 12.2 / 11.8, skills 11.1 / 10.9, mixed 11.3 / 10.8. Closed-ish towns form about 50% more households from their own children per household-year than open ones (12 against 8): the births target POL1dM could not measure. The meta moves neither.
- **How often a ways term tipped a decision: not measurable** without game hooks (change 6). What the counters do show: ON against OFF, quarrels per 100 household-years fell for every led stance (open 6.41 to 5.33, selective 1.72 to 0.73, skills 1.14 to 0.54, mixed 1.14 to 0.23), help weeks rose slightly (open 1.96 to 2.15, selective 1.46 to 1.65), and heed moved as designed. These are towns that also differ in size, so they are not a tipping count.
- Not read: the fit distribution by year, warning lead time, the Speaker's band, heed's 90th percentile. The data for the first is on the TOWN lines (`pol1f_cohesion`).

## What this says

- **The terms do what the brief designed on heed and quarrels, and do not make a trade-off.** Strangers heed less (open's heed fell 0.11) and open towns quarrel 7 times as often as selective ones (5.3 against 0.7 per 100 household-years); selective's heed rose 0.10. But closing still does not pay in people: none beats every led stance in four of five site kinds, in both arms.
- **Help did not follow.** Open has more help weeks than selective in both arms; the closed-town payoff on help is absent.
- **Open is hurt by the terms by the point estimates** (0.82 and 0.65 of OFF, fails target 5) though no sign test is significant. The brief says halve the dispute and share terms first if open loses more than 10%.
- **Two earlier readings change.** POL1dM's "selective" and the S0 check's selective arrivals were a stand-in that refused everything (change 1): the POL1dM claim that selective had 6 ok towns and fewer hardship deaths than open describes total refusal, not the player this batch calls selective. The fixed selective welcomes only 4-5% of newcomers (still nearly closed) and ends at 267 people against open's 317 (OFF), 266 against 205 (ON).
- Costs and caveats: 15 towns a stance, one run each, survivor-only heed and entropy on 6 to 10 towns, 12 to 15 extinct or marginal towns at year 12 in the led arms. Nothing was run twice for determinism. Several tests look at more than one measure.

## Recommendation

1. **Do not merge POL1f's friction terms on this evidence as a stance trade-off, and do not call it failed on heed.** It delivers heed (selective +0.285 over open) and quarrel texture, passes the entropy, stranger-departure and led/unled checks, and fails: no stance wins on the site kinds that matter (open and selective win none), help does not favour selective, open ON falls below 90% of OFF (point estimates), and selective's hardship deaths are 20% higher (3 deaths). The owner's "neither stance is best everywhere" is not shown: none is best nearly everywhere, which is a stance-balance problem the terms do not touch.
2. If the director wants to proceed, follow the brief's own order: halve the dispute and share terms for open (target 5), keep heed; then rerun open and selective only (30 runs, about 2 hours).
3. Fix the stand-ins before the next measure: skills and mixed are gated by food, not by skills. A looser food test for bringers (or none) would make a skills-first player that differs from selective; as built, three of the four led stances are 4-17% welcomers and look alike.
4. A tipping count needs a small game hook: log `{score without ways terms, score, noise, threshold}` in `TownSocial` for the five decisions behind an underscore field.

Files: `tests/sim/divergence_check.gd` (harness), this doc. Logs `test-logs/div/POL1fM_off`, `POL1fM_on`, checks `S3check_old`, `S3smoke`.
