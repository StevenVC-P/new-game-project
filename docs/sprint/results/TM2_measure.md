# TM2: growth with the tools and food fixes, and cloth in fed towns

Run 2026-11-29 by sim-scientist. Build 5e56f48 (sprint base, detached, `ngg-s-runs`). Harness `tests/sim/growth_pressure_check.gd`, `--till=steward` (default), `--yearly --targets=20,100,500`, 6 years, one start per run (`--from=k`, k = 0..3). Logs, runner and digest: `ngg-s-runs/test-logs/tm2/` (`batch.ps1`, `digest.py`, `digest_out.md` holds every per-town row).

## Design (fixed before running)

| Arm | `--meta=` |
|---|---|
| BASE | none |
| FIX | `upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review` |
| FIXCLOTH | FIX + `ind1_needs,ind1_cloth` |

Environments balanced, forested, fertile_valley; starts 0-3 (12 towns, same seeds in every arm). Boom (`--arrivals=4`): BASE, FIX, FIXCLOTH (36 runs). Natural (`--arrivals=0`): BASE, FIX (24 runs). 60 runs, two at a time, 3-hour limit; the slowest run took 11 min, none timed out. Smoke run first (FIXCLOTH, balanced_0, 1 year): clean.

Hypotheses: FIX grows more people and keeps tools and toolmakers than BASE without costing food; FIXCLOTH makes clothing and weavers appear in towns that have wool, without losing survival.

## Headline

- **No town reached 500 in any arm. Reaching 100: BASE 3 of 12 (boom), FIX 6 of 12 (boom), FIXCLOTH 6 of 12 (boom); natural BASE 0, FIX 2.** The count doubles with FIX but is 3 vs 6 of 12, and the sign tests on people are not significant except in natural growth at years 2 and 4.
- Boom towns are unstable in every arm: the median town peaks near 100 and ends at about 20-25 people at year 6 (see Costs).
- First LIMIT: `none` in all 60 runs. The harness reports no binding limit even where towns collapse.
- Cloth: weavers appear (19 across FIXCLOTH's five 15+-home towns, 0 under FIX) but the harness has no clothing readings, so most IND1 targets cannot be scored here.

## Results: boom (`--arrivals=4`), medians of 12 towns [paired per-town tests below]

| measure | BASE | FIX | FIXCLOTH |
|---|---|---|---|
| people y2 | 48.0 | 78.5 | 57.0 |
| people y4 | 29.5 | 37.0 | 53.5 |
| people y6 | 19.5 | 25.0 | 23.5 |
| peak | 63.5 | 104.5 | 112.5 |
| towns reaching 100 / 500 | 3 / 0 | 6 / 0 | 6 / 0 |
| food ratio 365d, y1 / y2 / y3 / y4 / y5 / y6 | .861 / 1.00 / .922 / .814 / .886 / .808 | .823 / .925 / .804 / .789 / .762 / .801 | .797 / .922 / .877 / .891 / .836 / .748 |
| tools per working adult y2 / y4 / y6 | 1.07 / .47 / .12 | .50 / .92 / .00 | 1.40 / .65 / .11 |
| toolmaker alive y6 (towns) | 4/12 | 7/12 | 7/12 |
| toolmaker alive every year | 3/12 | 6/12 | 6/12 |
| departures per 100, last year (median) | 88.6 | 63.1 | 76.3 |
| first limit | none (12) | none (12) | none (12) |

Reached 100 (seed, day):
- BASE: balanced_s1 (190248778) d779; balanced_s3 (2289068894) d599; forested_s2 (2487541759) d1289.
- FIX: balanced_s1 d2069; balanced_s3 d599; fertile_valley_s1 (1763305896) d689; fertile_valley_s2 (1107006684) d1889; forested_s0 (46146651) d719; forested_s2 d629.
- FIXCLOTH: balanced_s1 d1289; balanced_s3 d599; fertile_valley_s1 d749; fertile_valley_s2 d1319; forested_s0 d749; forested_s2 d1319.

Arrivals turned away, summed over the 12 towns by the harness's blocker (families that came: BASE 318, FIX 457, FIXCLOTH 458):

| kind | BASE | FIX | FIXCLOTH |
|---|---|---|---|
| food_shortage | 1704 | 1932 | 1968 |
| food_production_too_low | 897 | 295 | 261 |
| no_empty_house | 188 | 260 | 239 |
| not_drawn | 301 | 436 | 430 |

The fixes move turn-aways from "food production too low" to "food shortage": more families come (457 vs 318) and the blocker that remains is the stock running short.

Paired, FIX vs BASE (boom; b/w/t = FIX higher / lower / tied, two-sided exact sign test):

| measure | median paired change | b/w/t | p |
|---|---|---|---|
| people y2 | +6.5 | 7/5/0 | 0.77 |
| people y4 | +8.5 | 7/5/0 | 0.77 |
| people y6 | 0.0 | 5/5/2 | 1.00 |
| peak | +6.5 | 8/4/0 | 0.39 |
| food365 y3 | -0.022 | 4/8/0 | 0.39 |
| food365 y6 | -0.017 | 3/7/0 | 0.34 |
| tools/adult y6 | -0.035 | 3/5/2 | 0.73 |
| departures/100 last yr | -10.3 | 5/7/0 | 0.77 |

All inside noise. FIX vs BASE under boom is not distinguishable on people or food; the toolmaker survival (7 vs 4 of 12 alive at year 6) and the reach-100 count (6 vs 3) point the same way but are small counts, and food365 is lower in 8 of 12 towns under FIX (not significant).

## Results: natural (`--arrivals=0`), medians of 12 towns

| measure | BASE | FIX |
|---|---|---|
| people y2 / y4 / y6 | 22.5 / 24.0 / 28.0 | 26.0 / 50.0 / 64.5 |
| peak | 44.5 | 71.5 |
| towns reaching 100 / 500 | 0 / 0 | 2 / 0 (balanced_s1 d1469; forested_s2 d1439) |
| food365 y1..y6 | .939 / 1.03 / .964 / 1.01 / .989 / 1.01 | .954 / 1.04 / 1.02 / 1.03 / 1.01 / .876 |
| tools/adult y2 / y4 / y6 | 5.6 / 1.8 / 2.9 | 5.7 / 3.0 / 2.9 |
| toolmaker alive y6 / every year | 7/12 / 3/12 | 11/12 / 8/12 |
| departures/100 last yr (median) | 0.0 | 8.4 |
| first limit | none (12) | none (12) |

Paired FIX vs BASE:

| measure | median change | b/w/t | p |
|---|---|---|---|
| people y2 | +0.5 | 6/0/6 | 0.031 |
| people y4 | +21.5 | 11/1/0 | 0.006 |
| people y6 | +35.5 | 7/5/0 | 0.77 |
| peak | +35.5 | 8/2/2 | 0.11 |
| food365 y3 | +0.045 | 7/4/1 | 0.55 |
| food365 y6 | -0.087 | 5/6/0 | 1.00 |
| tools/adult y6 | +0.071 | 6/5/0 | 1.00 |
| departures/100 | +4.1 | 6/3/3 | 0.51 |

This is the supported result: in natural growth FIX has more people at years 2 and 4 (p 0.03 and 0.006), and the toolmaker survives in 11 of 12 towns against 7. By year 6 the lead is not significant (5 of 12 towns shrink under FIX, e.g. balanced_s3 emptied, forested_s2 102 to 18). Median year-6 food ratio is lower under FIX (0.876 vs 1.006).

## Results: cloth (boom, FIXCLOTH vs FIX), against the IND1 targets

Measured, from occupations in SNAP/END lines:

| IND1 target | Reading |
|---|---|
| #6 weavers in towns of 15+ homes | FIX 0 of 5 such towns at year 6; FIXCLOTH 4 of 5 (balanced_s1 3, fertile_valley_s2 7, forested_s0 3, forested_s2 5; fertile_valley_s1 none). At the 100-people snapshots, 6 of 6 FIXCLOTH towns had 1-4 weavers. Target (50%) met by this reading. No `hand_loom` occupation appeared. |
| #8 survival no worse than -5% | Median people y6 FIXCLOTH/FIX 0.983, but paired y6 is 2 higher / 6 lower / 4 tied (p 0.29), and three towns fall below 0.95 of FIX (balanced_s3 2 vs 4; fertile_valley_s1 40 vs 72; forested_s3 3 vs 22). Medians pass; small-count towns and one 72-to-40 town do not. Not conclusive either way. |
| #8 side | Median y6 food365 0.748 vs 0.801 (paired lower in 6 of 10, p 0.51); departures/100 higher in 9 of 12 towns (p 0.021, median +8.1), with tiny final populations inflating that figure. |

Not measurable in this harness (the YEAR, SNAP and END lines carry no clothing fields; only occupations by name):
- clothing made by year 3 in towns with wool (#3), clothed share (#4, #7), family-days on clothing (#5);
- share of clothing from side work in towns of 8 or fewer homes (#6, second half);
- "towns with wool": herder households at year 6 is the only proxy (FIXCLOTH 18 herders overall, 11 of 12 towns have one or more).

What would be needed: per-year clothing made by source (shed, hand loom, side work), the home ladder's clothed share, and wool used, as in the brief's TOWN-line additions. I did not edit the harness.

Other FIXCLOTH vs FIX paired (boom): people y2 -2.0 (3/6/3, p 0.51), y4 +7.0 (8/2/2, p 0.11), y6 -0.5 (2/6/4, p 0.29), peak +1.5 (7/3/2, p 0.34), food365 y3 +0.029 (8/2/2, p 0.11), tools/adult y6 +0.034 (6/2/2, p 0.29). All noise except departures. Two towns (balanced_s0, fertile_valley_s3) are line-for-line identical in FIX and FIXCLOTH: the cloth metas changed nothing there.

## Costs said plainly

- Boom towns do not hold: medians fall from about 50-80 people at year 2 to about 20-25 at year 6 in every arm; 4 of 12 towns under BASE and FIX, and 3 under FIXCLOTH, are nearly or wholly gone by year 6 (departures figures of hundreds per 100 are tiny remnants, not scale).
- FIX in the boom lowers the food ratio 365d in 8 of 12 towns (median -0.02 at year 3, -0.02 at year 6) and puts more arrivals into the food-shortage blocker (1932 vs 1704).
- FIX in natural growth: year-6 food ratio median 0.876 vs 1.006 and a collapse in 5 of 12 towns after a strong year 4 (balanced_s3 to 0).
- FIXCLOTH: larger year-4 median (53.5 vs 37.0) but the year-6 food ratio is lower (0.748 vs 0.801), and three towns finish much smaller than under FIX.
- Tools per working adult at year 6 are near 0.1 in boom in all arms; the FIX does not raise it (median 0.00 vs 0.12; the median at year 6 is of a handful of towns with any adults).

## Invariants, errors, determinism

- Invariant or script-error lines: 0 in 60 runs. No `.err` output, no timeouts, no missing END lines.
- No `--repeat` run was assigned, so determinism was not checked. The two identical FIX/FIXCLOTH pairs are a sign the cloth metas are inert in some towns, not a determinism test.

## Caveats

- One start per run, 12 towns per cell: sign tests have little power; the boom stressor makes year-6 populations tiny and noisy.
- Peak counts the YEAR and SNAP lines (year ends and the 20/100/500 snapshots), not every day.
- "Departures per 100" uses the last year's people now, so a town of 2 inflates it; medians are shown, rows are in `digest_out.md`.
- First LIMIT is `none` everywhere even for collapsing towns, so it does not explain the collapses; the arrivals blockers (`food_shortage`) are the nearest reading.
- No tuning or rerun was done.

## Next

1. Add the clothing fields to the YEAR line (made by source, clothed share, wool used) and rerun FIXCLOTH against FIX on the pasture environments; it is the only way to score IND1 #3-#7.
2. Find why boom towns collapse after year 2-4 under every arm (food shortage blocker plus departures); that bounds what FIX can show at year 6.
3. Look at the three FIXCLOTH towns that finished far below FIX (balanced_s3, fertile_valley_s1, forested_s3) for a cause (wool bought with food or labour moved off the fields).
