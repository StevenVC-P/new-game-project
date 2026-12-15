# IND1M3 - ind1_needs alone, and pottery without the cloth chain

Follow-up to IND1M2. Harness `tests/sim/growth_pressure_check.gd` at `65740e3` (worktree `ngg-s-runs`), natural growth (`--arrivals=0`), growth stand-in, `--yearly --seasonal --targets=20,100,500`, 6 years, the same 18 sites as IND1M2 (TM3's 12 plus 6 clay sites; 8 of 18 have clay). The four FIX metas are on by default and were not passed. Arms (fixed before running):

- WINTER (base): `tool_reserve,community_buys_wood,hearths_warm_in_part,fuel_reserve_ahead`. Reused from IND1M2. Reproducibility confirmed first: fertile_valley_1 WINTER rerun gave all 33 YEAR/SNAP/END/LIMIT/SEASON lines identical to the IND1M2 run (cost aside), so the base is bit-identical at the same commit and args.
- NEEDS: WINTER + `ind1_needs`
- POT: NEEDS + `ind1_pottery` (pottery without `ind1_cloth`)

36 new runs, 0 timeouts, 0 script errors, 0 invariant lines. Paired sign tests per site (b/w/t = new higher / lower / tied; exact two-sided; ties dropped), n = 18 (8 for clay-only). Spoilage per capita = `food_spoiled_total` divided by the sum of the six year-end people counts (YEAR lines; a person-year proxy, not exact; extinct towns are 0). Runner, digest, raw logs: `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\ind1m3\` (`batch.ps1`, `digest.py`, `digest_out.md` with every per-site row). Nothing was tuned or rerun.

## Findings

**NEEDS vs WINTER: ind1_needs alone does not cost people; it is the whole of the clothed-share drop.**
- People y6: sum 1,275 -> 1,299 (+2%), median paired 0, 4 higher / 3 lower / 11 tied (p=1.0). y2, y4, peak all noise (p >= 0.22). Extinct towns 2 -> 3 (one site, p=1.0, forested_2 which died in both IND1M2 CLOTH and here; NEEDS changes nothing else material). Cold family-days 17,670 -> 16,178 (1/4/13, p=0.38). Deaths 181 -> 125 (hunger deaths 73 -> 27), departures 403 -> 382, none significant (0/3/15 for deaths, p=0.25).
- Clothed homes share (END): median 0.49 -> 0.06, 0 higher / 9 lower / 9 tied (p=0.004); clay sites 0.72 -> 0.14. This is the same size as IND1M2's CLOTH drop (0.49 -> 0.065) with no weaver in the town (cloth chain is off). So the "older path clothes more than the cloth chain" finding of TM3 and IND1M2 is an `ind1_needs` effect, not a weaving-throughput effect.
- Both readings: the harness has only one clothed reading (`measure_cloth`: a home is clothed if it wears its own cloth or `ladder_supplied[clothing]` is within `LADDER_SOFT_GOODS_KEEP_DAYS`), the same code in every arm. It does not print a "supplied today" reading, so I cannot split "stricter reading" from "less supply". What the code says: under `ind1_needs` the daily clothing draw is counted fractionally with the remainder carried and a home is reached by the share of the last KEEP_DAYS of draw that was met (`City.resolve_soft_needs`), where the old path stamped a home as clothed whenever it was reached at all. The unchanged growth next to the changed clothing share says the old reading over-counted, not that families lost clothes that kept them alive. This is a reading from the code, not a measured split; adding a "supplied today" count to the harness would settle it.

**POT vs NEEDS (pottery without cloth chain).**
- Does: pots made 3,275 in total (4 towns: fertile_valley_1, 23, 40, 58; 3,063 from kilns, 212 from firing pits), 5 potter families, same four towns as IND1M2. Those four end with every home furnished (1.0; 0.0 without pottery except fertile_valley_23's 1.0 from needs alone), jars in use equal jars wanted (228, 397, 69, 12), jars broken 116, 173, 76, 65 (10-26% of pots made). Furnished share 3 higher / 0 lower / 15 tied (p=0.25).
- Spoilage per capita, NEEDS -> POT: fertile_valley_1 3.93 -> 1.85, fertile_valley_23 2.75 -> 1.16, fertile_valley_40 4.42 -> 0.86, fertile_valley_58 3.25 -> 2.58: lower in 4 of 4 pottery towns, by 21 to 80%. Over the 18 sites 1 higher / 4 lower / 13 tied (p=0.375); on the 8 clay sites, median paired -0.33, 1/4/3 (p=0.375). The one higher is fertile_valley_0 (1.32 -> 6.05, a tiny dying town that never made a pot, see below). Total spoilage 18,011 -> 14,334 (-20%). Honest scope: four towns, and a town that shrinks (fertile_valley_40, 153 -> 111) also spoils less, but the per-capita figure already corrects for the town's size, so jars are the likely cause.
- Kiln wood vs cold: 3,275 wood in six years in four towns (about 140 per town-year). Cold family-days POT vs NEEDS: 16,178 -> 12,531 over all sites, 6,914 -> 3,267 on clay sites; per pottery town: fertile_valley_1 139 -> 232 (up 93), fertile_valley_40 2,974 -> 952, fertile_valley_23 and 58 0 -> 0. Cold deaths 20 -> 14. No consistent cold cost; fertile_valley_1 is the only town where cold days rose and it is also where the kiln burned the most relative to its size. Wood use is real but invisible in this measure.
- Growth: people y6 sum 1,299 -> 1,181 (-9%); 0 higher / 5 lower / 13 tied (p=0.062); peak the same (p=0.062). Clay sites only: 677 -> 559 (-17%), 0/5/3 (p=0.062). The five sites that fall: fertile_valley_1 94 -> 85, fertile_valley_23 149 -> 141, fertile_valley_40 153 -> 111, fertile_valley_58 121 -> 101, fertile_valley_0 53 -> 14. Every site where pottery makes a difference loses people; nowhere does it gain. In IND1M2 (FULL vs CLOTH) the sum was 1,013 -> 983 (-3%, 1/4/13). In IND1M2 one pottery town gained (fertile_valley_23, 106 -> 143) and three lost; here none gains. A consistent small lean downward, not significant either time.
- fertile_valley_0 made no pots in any arm but its course diverged by y2 (22 against 27 people) and the town ended at 14 (NEEDS 53; in IND1M2 FULL it went extinct). Pottery changes decisions (potter work offered, jars wanted, `jars_wanted` up to 267 in a town with no pots) even before and without any pot; that is a growth cost mechanism the pot counts do not show. I did not trace it.

**Cloth chain as the cost of IND1M2.** Comparing IND1M2's CLOTH runs to IND1M3's NEEDS runs (same sites; not a planned paired comparison, but identical base and args) gives y6 people sum 1,299 -> 1,013 (-22%), 3 higher / 9 lower / 6 tied (p=0.146). With NEEDS vs WINTER flat at +2%, the people cost seen in IND1M2 belongs to `ind1_cloth` (the weaving chain), not to `ind1_needs`.

## Per switch

| switch | call | evidence |
|---|---|---|
| `ind1_needs` | default-on candidate (needs a second look at the reading) | Alone it is flat on people (1,275 -> 1,299, p=1.0), deaths, cold and departures. The clothed share falls 0.49 -> 0.06 (p=0.004) because honest counting replaces the old "reached at all" reading; the harness cannot split that further. Defaulting it on is safe for survival in these 18 sites; whoever reads "clothed share" must know the metric changed. |
| `ind1_cloth` | keep off | Not rerun here; IND1M2 vs this batch puts the people cost of -22% on it (CLOTH 1,013 vs NEEDS 1,299; p=0.146 as an unplanned comparison). |
| `ind1_pottery` | needs more | Does its job in the 4 clay towns (3,275 pots, furnished 1.0, jars match demand, spoilage per person lower 4 of 4, no consistent cold cost), but 0 / 5 sites gain people (-9% sum, p=0.062; clay sites -17%) and a town with no pot (fertile_valley_0) still diverged. Not default-on; it needs a trace of why potter work costs growth and more clay sites. |

## Gaps and cautions

- Spoilage per capita uses year-end people, a crude exposure. Exact person-days are not logged.
- Pottery evidence is four towns; all of the growth cost sits in five sites, one of which (fertile_valley_0) never made a pot. Divergence after any early difference makes single-site gaps partly chaos.
- The CLOTH vs NEEDS comparison crosses batches (same commit, args and sites; WINTER repro proves the harness is deterministic) but was not a pre-planned comparison.
- The clothed-share split between "stricter reading" and "less supply" needs a harness change (a "supplied today" count); I did not edit game or harness code.
- Not measured: why pottery lowers growth (labor taken by potters, wood diverted from hearths or houses, decisions changed by jars_wanted).

Appendix: full digest with all per-site rows, medians with min-max, three paired tables per slice (all sites, clay sites, TM3 sites): `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\ind1m3\digest_out.md`.
