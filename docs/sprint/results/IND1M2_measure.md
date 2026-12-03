# IND1M2 - Natural growth split into winter vs cloth vs pottery

Harness `tests/sim/growth_pressure_check.gd` at `65740e3` (detached worktree `ngg-s-runs`), natural growth (`--arrivals=0`), growth stand-in, `--yearly --seasonal --targets=20,100,500`, 6 years. The four FIX metas are on by default (DEF2) and were not passed. 18 sites x 3 arms = 54 runs, no timeouts, no script errors, no invariant lines. Nothing was tuned or rerun (one batch restart at the start: a runner bug flattened the site list and the first six jobs failed in seconds; those logs were deleted before any real run).

Arms (fixed before running):
- WINTER: `tool_reserve,community_buys_wood,hearths_warm_in_part,fuel_reserve_ahead`
- CLOTH: WINTER + `ind1_needs,ind1_cloth`
- FULL: CLOTH + `ind1_pottery`

Sites: TM3's 12 (balanced / forested / fertile_valley, starts 0-3) plus 6 clay sites. How the clay sites were chosen: a scan script (scratchpad, not game code) founded every site in the divergence pool and counted `TownDeposits` clay tiles within 10 and 25 tiles of the heart (`Layouts.get_heart`); the potter and the brickworks both take clay from the deposit underfoot (`TownDeposits.DEPOSIT_OF`). Only 15 of about 240 pool sites have clay within 25 tiles. Added: fertile_valley_23 (47 clay tiles within 10, 125 within 25), fertile_valley_54 (40 / 161), fertile_valley_58 (1 / 114), fertile_valley_40 (0 / 95), forested_24 (0 / 76), forested_34 (0 / 78). TM3's own fertile_valley_0 (45 / 189) and fertile_valley_1 (0 / 99) also have clay, so 8 of the 18 sites are "clay sites". Site names below are `<env>_s<start index>`.

Paired sign tests per site (b/w/t = new higher / lower / tied; two-sided exact, ties dropped). n = 18 sites (8 for clay-only), so only large effects show. The smoke run (fertile_valley_1, one per arm) printed the cloth and pottery fields correctly (cloth `on` true only in CLOTH/FULL, pottery `on` only in FULL), and was kept as part of the batch. Runner, digest and raw logs: `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\ind1m2\` (`batch.ps1`, `digest.py`, `digest_out.md` with every per-site row, per-run `.log` / `.result.json`).

## Findings

**Where the switches engaged.** CLOTH is bit-identical to WINTER (people, peak, cold) at 5 of 18 sites: balanced_s0, balanced_s3, fertile_valley_40, forested_24, forested_34 (no wool made or no weaving work ever arose, mostly towns that stay tiny or empty). FULL is identical to WINTER at 4 (the same minus fertile_valley_40, where pottery changed the course). Potters appeared in 4 of 18 FULL towns, all clay sites (fertile_valley_1, 23, 40, 58); the other 4 clay sites (fertile_valley_0 which died out, fertile_valley_54, forested_24, forested_34) made no pots. In towns with no clay or no potter, `jars_wanted` was up to 364 and nothing could answer it.

**CLOTH vs WINTER (does cloth cost natural towns?). Yes, in this data.**
- People at y6: sum 1,275 -> 1,013 (-20%), median paired -14 per site, 3 higher / 10 lower / 5 tied (p=0.092). Peak: median -7.5, 2/10/6 (p=0.039). y4 2/7/9 (p=0.18). On TM3's 12 sites alone: 752 -> 568 (-24%); clay sites alone: 670 -> 528 (-21%). Ten sites are more than 5% below WINTER at y6.
- Extinct towns 2 -> 4 (balanced_s2 and forested_s2 go from alive to extinct; nobody the other way; p=0.5, 2/0/16). Hunger departures 208 -> 277; hunger deaths 73 -> 50; crowding departures 162 -> 114 (fewer people to crowd). Cold family-days 17,670 -> 17,258, no change (0 median, p=1.0). Cold is not the channel.
- Clothed homes share (END reading): median 0.49 -> 0.065, 10 of 18 lower, 1 higher (p=0.012). Clothed people median 0.56 -> 0.08.
- This agrees in direction and size with TM3's natural result (FULL vs FIX -9% sum, 4 extinct vs 1). So the TM3 caution is not just winter: with WINTER as the base, cloth+needs is what moves it. It is still 18 sites and p is 0.04 to 0.09 on the best measures, so "likely a real cost", not proof. The cost is bigger than TM3's -9% because the base here is WINTER (which grew better than FIX in this sample).
- Why it costs is not shown by these runs. The sites that fall are those where the chain engages (13 of 18). A hypothesis, untested: weaving and spinning side work and a weaver family's occupation draw labor and wool from small towns that are short of food (the lost towns end by hunger in all arms). A run with weaving but no `ind1_needs` or a labor count would test it.

**FULL vs CLOTH (does pottery do anything, cost anything?).**
- Does: pots made 3,093 in total (4 towns; 2,830 from kilns, 263 from firing pits), 5 potter families. Furnished-homes share reached 1.0 in all four pottery towns (all homes). But 1.0 also appears in CLOTH at fertile_valley_23, 54 and forested_1, so the furnished reading is not pottery's alone (ind1_needs also counts goods); paired FULL vs CLOTH 3/0/15 (p=0.25). Jars in use equal jars wanted in all four towns (146/146, 351/351, 63/63, 168/168), jars broken 108, 170, 64, 46 against 901, 1,545, 256, 391 pots made, so 12-27% of pots end broken.
- Spoilage: food spoiled total is lower in all four pottery towns against CLOTH: fertile_valley_1 956 -> 483, 23 904 -> 601, 58 1,182 -> 927, 40 2,424 -> 283. fertile_valley_40 is confounded (the FULL town is also much smaller, see below). Over all 18 sites FULL vs CLOTH spoilage is 0 higher / 5 lower / 13 tied (p=0.062). Spoilage also fell CLOTH vs WINTER (13 of 18 lower, 18,583 -> 14,053) with no pottery at all, so it tracks population and not only jars; do not read the whole drop as jar benefit. Per-capita spoilage was not computed.
- Cost: kiln wood 3,093 wood over six years in four towns (one wood a pot, `POTTER_WOOD_PER_POT`), about 130 wood a town-year on average. No visible cost to hearths: cold family-days FULL vs CLOTH 17,258 -> 14,639 overall and 5,899 -> 3,280 on clay sites (0/3/15, p=0.25); cold deaths 22 -> 19. The wood is real but not measurably the hearths' wood in this sample.
- Growth: people y6 sum 1,013 -> 983 (0.97), median 0, 1 higher / 4 lower / 13 tied (p=0.38); y4 p=0.63; extinct 4 -> 5 (fertile_valley_0, a 5-person town). Among the four pottery towns, y6: fertile_valley_1 78 -> 75, 23 106 -> 143, 40 153 -> 100, 58 112 -> 106 (sum 449 -> 424). fertile_valley_40 is the one clear drop: CLOTH equals WINTER there, but FULL has 26 people at y2 against 53 and never recovers (153 -> 100 at y6). One site, so I cannot call it a cost of pottery or chaos from a small change; the runs diverge at the first extra decision. Nothing here shows pottery making towns bigger.

**FULL vs WINTER (everything vs the winter base).** People y6 sum 1,275 -> 983 (-23%), 3 higher / 11 lower / 4 tied (p=0.057); peak 2/11/5 (p=0.022); extinct 2 -> 5 (3/0/15, p=0.25); on clay sites y6 sum 670 -> 498 (0/6/2, p=0.031). Almost all of this is the CLOTH step, not the pottery step.

**Older clothing path vs the cloth chain in small towns (TM3: 0.73 vs 0.09).** Reproduced: WINTER median clothed homes 0.49 (0.72 on clay sites), CLOTH and FULL 0.065 (TM3 sites: 0.49 -> 0.088, WINTER here being the old path). In 6 of the 13 engaged sites the old path clothes every home or nearly (balanced_s2, fertile_valley_2 and 54, forested_0 at 1.0; fertile_valley_0 0.94, fertile_valley_23 0.97) and the chain clothes 0.0-0.6. Mechanism from the code, with the part I did not test marked:
- Old path: raw wool from herders counts directly as clothing in the town's soft-need draw; a home counts as clothed if it was supplied at any time in the last `LADDER_SOFT_GOODS_KEEP_DAYS` (`HomeLadder.keeps`).
- Cloth chain (`Industries`, `EconomyBalance.WORKED_BEFORE_USE`): under `ind1_cloth` raw wool meets no need, it must first be spun and woven (hand loom, weaver's shed, or a family's side work); a home is clothed only by its own cloth (`wear_own`, one unit per `KEEP_DAYS` taken from its share in the store) or a whole-home share of the town's clothing (`get_supplied`). Under `ind1_needs`, `keeps` returns only "supplied today", so the reading is also stricter than the old one.
- So a small town with a herder and no weaver (balanced_s0: 0 cloth made, 0 wool used) goes from clothed to unclothed, and where a weaver exists (fertile_valley_54: 263 wool used, 214 own cloth worn, 23 homes) throughput is the limit: wool made/used is close (e.g. 562/444, 346/263) but one family's weaving covers a few homes a year. Part of the 0.73 -> 0.09 gap is therefore the stricter measurement, not only less clothing; clothed-share from the two arms is not the same reading, and I did not separate the two effects (that needs `ind1_needs` alone, which was never run).
- In the town-size range of this harness (median 20-45 homes) the chain mostly cannot catch up; in the bigger towns it does (fertile_valley_58 0.97, forested_3 0.79).

## Per switch

| switch | call | evidence |
|---|---|---|
| `ind1_cloth` | keep off | In natural growth with the winter base, the sum of y6 people falls 20% (peak p=0.039, y6 p=0.092), extinct 2 -> 4, clothed share falls from 0.49 to 0.065 (p=0.012), in line with TM3 (-9%). Chain runs and is used (weavers, cloth made, own cloth worn) and no invariants. Boom side was +19% in TM3 but unproven. Do not default on for natural towns until the cost is explained. |
| `ind1_needs` | needs more | Only ever tested bundled with `ind1_cloth` (CLOTH arm), so its effect is inside the cloth numbers above. No arm isolates it. |
| `ind1_pottery` | needs more | It does what it says in the 4 towns with clay and a potter: 3,093 pots, every home furnished, jars matched to demand, spoilage lower in 4 of 4. No cost beyond noise on cold, deaths or departures, one drop in size at fertile_valley_40 (153 -> 100). Only 4 engaged towns and it can't be separated from a cloth effect here (it ran on top of CLOTH). Keep it off until a bigger clay-site sample and a no-cloth pottery arm exist; it looks safe, not shown to help growth. |
| winter four (base) | unchanged | Not under test; used as the base. |

## Gaps and cautions

- No `ind1_needs`-only arm and no pottery-without-cloth arm: both are needed to say which of the two cloth-side switches costs the people, and whether pottery works without the cloth chain. Suggested next: NEEDS (`WINTER + ind1_needs`) and POT (`WINTER + ind1_needs + ind1_pottery`) on the 8 clay sites plus TM3's 12.
- Pottery evidence rests on four towns. Clay near the heart is rare in the pool (15 of ~240 sites within 25 tiles), so a bigger sample needs more clay sites from outside the divergence pool or a bigger pool.
- Once a switch changes any decision the town takes a different course; single-site differences (fertile_valley_40, balanced_s1 134 -> 111) are mostly that and not mechanism.
- Spoilage is a cumulative total, not per person, and falls with population. The harness YEAR lines do not carry a `food_spoiled` key under this build, so the per-year spoilage table in `digest_out.md` reads zero; use the END totals.
- Not measured: cause of the cloth cost (labor, wool, or honest counting). The explanation above is a hypothesis from the code.
- Clothed share compares two different readings (old "supplied recently" vs honest counting); see the mechanism section.

---

Appendix: the full digest (all per-site rows, medians with min-max, three paired tables for all sites / clay sites / TM3 sites, cloth and pottery END details) is `D:\AI\projects\incubating\games\ngg-s-runs\test-logs\ind1m2\digest_out.md`.
