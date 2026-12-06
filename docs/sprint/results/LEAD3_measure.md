# LEAD3: the calling card shows its tools cost; does a player who reads it lead better than none?

Sim-scientist, 2026-12-04. Design and targets recorded before any measured run; results are filled in below.

## Part 1: the game change (meta `calling_tools_cost`, off by default)

- `TownPetitions.get_calling_cost` is now the old cost (`get_leaving_cost`, unchanged: what the family's leaving takes from the town) plus, only with the meta and only for a calling (the record has a `building`), the new work's tools from `ToolOutlook`: `tools_draw_year` (tools a year the new workplace draws: its upkeep, if it is not tier 0 work, plus any tools its production takes as input, the same terms as `FamilyInitiative.count_use`), `tools_months_now` / `tools_keeps_up_now` (the outlook's cover and whether the makers keep up), and `tools_months` / `tools_keeps_up` (after the new work's draw, and after the leaving family's toolmaking if it makes tools). The "after" fields use the names the by-law's existing `tools` reading tests, so a callings by-law can read them (`TownPolicies.get_readings` offers `tools` to callings with the meta).
- The calling card adds one line (`describe_calling_tools`): "Their new work would wear out about N tools a year; the town's tools would last about X months, against Y now." (or "...the toolmakers would still keep up with the workplaces' use."). `get_reading` for a calling returns the same cost dictionary, so the card and the standing rules read the same numbers.
- Meta off: `get_calling_cost` returns exactly the old dictionary, the card gets no line, the readings list is unchanged. Test `test_the_calling_card_shows_the_tools_cost` in `tests/tools_wall_validation.gd` (also checks the pinned reference town's md5 with metas off, as before).
- Not changed: the calling gate in `choose_wisely`, any default, any balance number. The by-law "tools" reading for callings is new surface behind the meta; no rule uses it yet.

## Part 2: stand-ins and design

- (i) `policy_sensible` with `--meta=wise_refuses_callings`: LEAD2's player (welcome while food made >= eating and the tools cover holds, homes while food >= 1.2x and the tools balance is not negative, relief and the rest as wise) with every calling refused.
- (ii) `policy_sensible_reads_tools` with `--meta=calling_tools_cost`: the same player, but a calling is granted only if the wise player would grant it (food) AND the card's tools line says the tools last at least 18 months after the new work (or the makers keep up) AND food made still covers eating. Thresholds are LEAD2's gate months (18), fixed before running.
- Base: this branch (11280b6 plus the game change and stand-in). Same sites, starts, years as LEAD2 arm A: 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year`. `none` is LEAD2_A's (game code the same except the meta-off-identical change; checked by re-running none on rocky 0 start 0 and comparing year-12 people, 107 in LEAD2). Each arm runs with `--lead1-trace` for the tools path in balanced 1, forested 1 and 2 and marginal 0.

## Targets (each arm against none, paired by town, 15 towns)

1. T1: year-12 people better in more towns than worse.
2. T2: mean led/unled gap (mean people y12, stand-in minus none) at or above 0.
3. T3: hardship deaths (hunger + cold) per person-year no worse than none's (person-years = sum of year-end people over years 1-12).
Also reported, no target: extinctions, per-site wins (does the stand-in win some site kinds and lose others), callings granted, tools stock path in the towns LEAD2 lost big.

## Post-hoc variant (added after reading results (ii); not pre-registered)

(iii) `policy_sensible_reads_tools` with `--meta=calling_tools_cost,sensible_tools_strict`: grants a calling only if, after the new work, the toolmakers still keep up (`tools_keeps_up`), instead of "tools last 18 months". Reason: see the marginal 0 trace under results. Recorded here before running (iii); reported as exploratory.

## Results (45 towns: three arms x 15; labels `LEAD3_i`, `LEAD3_ii`, `LEAD3_iii`; none = `LEAD2_A`)

All runs finished (the first session was cut by a usage limit after all of (i) and (ii) had completed; every log has 36 TOWN lines, no `.err` content, no `[DIV] INV`). None re-run check: rocky 0 start 0 none gives 107 people at year 12, the same as LEAD2_A (the meta-off change is invisible). Gate: **95 of 95 pass** (956 s, Parallel 2) at 11280b6 plus the game change and its test, before the measures. One run per town, no `--repeat`.

| Arm | mean people y12 | median | gap vs none (39.5, median 31) | better / worse / tie (T1) | 5+ better / worse | hardship deaths per 100 person-years (T3) | extinct | callings built | site wins |
|---|---|---|---|---|---|---|---|---|---|
| none (LEAD2_A) | 39.5 | 31 | 0 | | | 3.25 (211 over 6502) | 5 | 0 | |
| LEAD2 sensible (for reference) | 21.5 | 4 | -18.0 | 3 / 7 / 5 | 2 / 7 | 2.57 (154 deaths) | 7 | 37 | |
| (i) sensible, all callings refused | **77.3** | 32 | **+37.9** | **6 / 5 / 4** (p 1.0) | 6 / 5 (p 1.0) | **2.37** (222 over 9375) | 6 | 0 | 4 of 5 |
| (ii) sensible_reads_tools (18 months after) | 42.8 | 0 | +3.3 | 4 / 6 / 5 (p 0.75) | 3 / 6 (p 0.51) | 2.64 (187 over 7075) | 8 | 22 | 3 of 5 |
| (iii) as (ii), makers must still keep up (post hoc) | 61.7 | 44 | +22.3 | 5 / 5 / 5 (p 1.0) | 5 / 4 (p 1.0) | 2.57 (219 over 8526) | 7 | 13 | 3 of 5 |

Targets (each against none): T1 more towns better than worse; T2 mean gap at or above 0; T3 hardship per person-year no worse.
- (i): T1 met by count (6 against 5) but nowhere near significant; T2 met (+37.9); T3 met (2.37 against 3.25). **The first stand-in that does not lose.** But the mean is carried by four towns: forested 0 (204 against 35), marginal 0 (229 against 80), fertile 2 (180 against 31), rocky 0 (218 against 107); the median is level with none (32 against 31); without the two largest gains the mean gap is +19. Losses: balanced 1 (91 against 114), forested 2 (44 against 87), fertile 1 (32 against 37), and 9 of 15 towns ok against none's 10.
- (ii): **T1 not met** (4 better, 6 worse), T2 met by +3.3 (noise), T3 met. Median 0: 8 extinct.
- (iii): T1 not met (5 / 5, a tie), T2 met (+22.3), T3 met. Exploratory; not pre-registered.
- Per-site (summed year-12 people, 3 starts, stand-in against none): (i) wins fertile (212/77), forested (397/207), marginal (242/87), rocky (218/107), loses balanced (91/114). (ii) wins fertile, forested (216/207), rocky (108/107), loses balanced (89/114) and marginal (0/87). (iii) wins fertile, forested, marginal, loses balanced (92/114) and rocky (103/107). No stance dominates every site kind; none wins balanced in all three arms (on one start, balanced 1; the other two balanced starts are extinct in all arms).

## Mechanism: what the card line did and did not do

**The line works as a reading and fails as an 18-month rule.** In marginal 0 under (ii) (trace `test-logs/lead3/marginal_ordinary_policy_sensible_reads_tools_0.jsonl`, first 144 lines; the later (iii) run appended to the same file): at month 39 and 45 the stand-in granted two callings. At month 45 tools use jumped from 20 to 80 a month (a tools-consuming workshop: the card line for a carver reads about 738 tools a year in the test town), the balance went from +35 to -23 and then to -66 by month 54 with 800 tools in store: "last about 35 months" passed the 18-month test. The store then drained 850 -> 46 over months 54-78, and the town (78 people, 3 toolmakers) went to 0 by year 9. A cover in months is read against a stock that was built in the good years; a standing deficit is a drain whatever the stock says today, and toolmakers did not scale (2 -> 3). So the card's number was right and the rule on it was wrong; (iii) (grant only if the makers still keep up) removes that failure (marginal 0 ends at 229) at the cost of 9 fewer callings.

**What still loses with callings refused.** (i) and (iii) end the same way in four of the five towns LEAD2 lost: balanced 1 (91, 92), forested 2 (44, 44), forested 1 (149 and 149 against none's 85) are all declining at year 12 with the tools stock gone: balanced 1 tools 1145 at year 6, 246 at year 10, 0 at year 12; forested 2 peaks at 149 people in year 8 with 3 tools; marginal 0 under (i) is at 229 people and tools 509 -> 81 falling. The tools wall is not a calling problem: with no callings these towns grow faster than none (forested 1 reaches 143 at year 8, none 103) and the toolmakers do not keep pace: balanced 1 made 3442 tools by year 8 against none's 4811 with upkeep 2470 against 2263, while its wood store was 955 against none's 2318 (made less in the same time; wood, not toolmakers, was where it differed; I did not separate why). The year-12 snapshot flatters (i): several of its big towns are on the way down (marginal 0, forested 1 fall after year 12 if they follow forested 2).

**Answer kinds.** Callings: a cost in this game when granted by food or by months of tools cover (LEAD2, (ii)); not a cost when refused ((i): +37.9 with the same newcomer, home and relief answers). Newcomers and homes with the food and tools gates: they let the stand-in grow past none's 25-household brake in the good sites (forested 0 and marginal 0 reach 200+ people), and that is where leadership beats none; they also take the town to the wall sooner (forested 2).

## Answers to the brief

- Does reading the card help? The card line is accurate and cheap to read, but "grant if the tools last 18 months after" did worse than refusing callings outright (42.8 against 77.3 people, 8 extinct against 6). Granting only work that leaves the makers keeping up (iii) recovers most of that (61.7) and still builds 13 callings; it does not beat refusing them all in this sample (15 towns, large noise).
- Is a led/unled gap positive with today's levers? **Yes in the mean for (i) and (iii) (+37.9, +22.3), not in the median and not by town count** (6 against 5; 5 against 5). So the honest reading is "leading can win big in some sites and loses in others; it does not yet reliably beat doing nothing". The gain comes from growing past the 25-household brake on fertile, forested and marginal land, not from any single lever.
- Hardship deaths per person-year are lower than none's in all three arms (2.4-2.6 against 3.25): the led towns are larger and not dying faster; but their year-12 states include several towns in the middle of the wall.

## Recommendation

1. **Put the calling's tools line on by default with `tools_outlook`.** It is a reader on the same numbers, costs nothing when the work draws none (no line) and tells the player what a carver's shop does to the store (about 738 tools a year in the test town against about 18 for a quarry's upkeep). Keep `calling_tools_cost` as the switch for now (no default flipped here; the owner's call). Watch the wording: "last about 29 months" reads as safe when the balance is negative and the stock will be drained; the line should say the makers no longer keep up (it does, in the "keeps up" form, but not as a warning) and the standing by-law reading should be "keeps up", not months.
2. The leadership gap is still not reliable. The next candidate is not another card but the wall itself: toolmakers and wood for tools at the sizes a led town reaches (balanced 1: wood 955 against 2318 at year 8, tools made 28% fewer). TOOLW's `tools_deficit_work` was on in LEAD2 arm B and did not change this; measure why the wood store falls in the led towns (relief, release, the stand-in's homes) before adding another lever.
3. Treat (i)'s +37.9 as "growth past the brake pays in good sites", not as proof that leadership matters: median level, 6 against 5 towns.

## Caveats

- 15 towns each, one run each, 4-5 tie towns that are dead under both stances. The mean gaps are dominated by 3-4 towns; the sign tests have no power.
- (iii) was added after reading (ii) and is exploratory. The trace file for (ii) has (iii)'s lines appended after line 144.
- The reason the led towns lose wood and toolmaking against none was seen in three towns and not isolated.
- No test of the by-law "tools" reading for callings (only that it is offered with the meta); no rule uses it.
- Files: `scripts/domain/tool_outlook.gd`, `town_petitions.gd`, `town_policies.gd`, `tests/tools_wall_validation.gd`, `tests/sim/divergence_check.gd`; logs `test-logs/div/LEAD3_i`, `_ii`, `_iii`, `_none_check`; traces `test-logs/lead3/`.
