# LEAD2: can a sensible player beat the unanswered default?

Sim-scientist, 2026-12-04. Design recorded before any measured run; results are filled in below it.

## Hypothesis

LEAD1 found `none` (all petitions lapse) is the game's strong default: every newcomer stays, no homes get built (the housing brake), nothing is spent. Answering can only subtract (selective refused 90% of newcomers) or remove the brake (open built homes into the tools wall). A player who welcomes while the town can carry it, builds homes only while food and tools keep up, and backs workers on a deficit should end with at least as many people as `none` without more hardship deaths. With `tools_outlook` and `tools_deficit_work` on (TOOLW), the levers a player has to see and answer the wall exist, so the gap should widen.

## Stand-in: `policy_sensible` (tests/sim/divergence_check.gd, by hand weekly, like the POL1d/f stand-ins)

- Newcomer: welcome while food made covers what is eaten (`FamilyInitiative.get_working_output(food) / eating >= 1.0`) and the tools cover is not short (`ToolOutlook`, 18 months, negative balance); otherwise turn away. No values test. Houses: not gated (migration already requires an empty house; a refusal on housing would subtract from the lapse path).
- Settler: build the home only while food made >= 1.2 x eaten and the tools balance is not negative (`ToolOutlook.balance >= 0`); otherwise "not now".
- Work: back it (the wise default; the tools or farm worker the town asks for). Relief, calling, council (release, wisdom): as the wise player answers.
- Decided before running; thresholds not tuned afterwards.

## Design (fixed)

- Base: this branch (sprint base 10a054a plus the stand-in). Only `tests/sim/divergence_check.gd` changed; no game code.
- Size: 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year` (the POL1fM site and start set, 15 towns a stance).
- Arm A: `none` and `policy_sensible`, tools metas off. Arm B: the same two with `--meta=pol1a_policies,tools_outlook,tools_deficit_work`. None is rerun in each arm (the base game code moved since POL1fM). 60 towns.
- Measures (before running): year-12 people (paired by town, sign test on changes of 5+ people, and two-sided exact sign test on all non-ties), towns ok, extinct, hardship deaths (hunger + cold, cumulative to year 12), departures, newcomers kept and turned away, settler homes built, peak size. Targets: T1 sensible beats none on year-12 people without more hardship deaths (A); T2 the tools metas widen the gap (B gap minus A gap, sensible minus none).
- Optional: fertile 1 traced pair with `--lead1-trace`, if time allows.

## Results (60 towns; labels `LEAD2_A`, `LEAD2_B`; `none` in A reproduces POL1fM's none exactly: 39.5 mean, 211 hardship deaths, so the base game plays the same)

All 20 runs finished, no `.err` content, no `[DIV] INV` lines. One run per town; no `--repeat`. Two traced reruns (balanced 1, forested 2) ended at the batch's 9 and 5 people, so the harness is deterministic on them.

| Arm | Stance | mean / median people y12 | ok / extinct | hardship deaths (15 towns) | departed | newcomers kept / turned away | settler homes |
|---|---|---|---|---|---|---|---|
| A (metas off) | none | 39.5 / 31 | 10 / 5 | 211 | 221 | 238 / 0 | 0 |
| A | sensible | 21.5 / 4 | 8 / 7 | 154 | 198 | 112 / 262 | 9 |
| B (tools_outlook + tools_deficit_work) | none | 38.6 / 18 | 10 / 5 | 216 | 223 | 234 / 0 | 0 |
| B | sensible | 24.5 / 0 | 7 / 8 | 152 | 213 | 135 / 208 | 10 |

Paired by town (year-12 people, sensible minus none):

| Arm | better / worse / tie | sign p | changes of 5+ (better / worse) | sign p | hardship deaths more / fewer | sign p |
|---|---|---|---|---|---|---|
| A | 3 / 7 / 5 | 0.34 | 2 / 7 | 0.18 | 5 / 9 | 0.42 |
| B | 3 / 8 / 4 | 0.23 | 3 / 7 | 0.34 | 4 / 10 | 0.18 |

- **T1 (sensible beats none, A): not met.** The point estimate is -18 people a town (mean) and the sign direction is against it, not significant (15 towns, 5 ties). The hardship-death part is met by the point estimate (154 against 211, 9 fewer in 14 pairs) but only because the towns are small; fewer deaths with fewer people is not the target.
- **T2 (tools levers widen the gap): not met.** Gap B minus A: mean +3.9 people a town, 5 better / 3 worse by town, p 0.73: noise. The tools metas barely move sensible (21.5 to 24.5) or none (39.5 to 38.6).
- Per town (A, none / sensible): wins fertile 1 (37 / 65, hardship deaths 42 / 12), forested 0 (35 / 96), rocky 0 (107 / 108); large losses balanced 1 (114 / 9), forested 1 (85 / 4), forested 2 (87 / 5), marginal 0 (80 / 27), fertile 2 (31 / 8). In arm B: forested 1 sensible 54 (vs 4), marginal 0 sensible 0 (vs 27), balanced 0 sensible 11 (vs 0).

## Why sensible loses: two traced towns (A arm, `test-logs/lead2/`)

**It still turns away a majority of newcomers (262 of 374)** with food made against eaten at 0.5-1.3 and the tools gate on much of the time (`tools_short` is True from month 24 in balanced 1 and almost always in forested 2 once tools are 2 months from running out). That is the gate working as written; the towns are in the tools wall whatever the player answers.

**The wall does not come from the answers the gates control.** In balanced 1: pop 34 to 98 and houses 11 to 28 over months 24-84 although 12 newcomers were turned away and only 2 settler homes built (families built the rest), and tools stock peaks at 816 (month 36) and falls to 54 (month 60), cover 11 -> 1.8 months, then 0 at month 132. The 25-household brake that holds none at 114 people with 1275 tools did not hold (26 households, 28 houses). Forested 2: tools 282 at month 30 to 21 at month 48, cover 5 -> 0.09; food made falls to 0.5 of eaten by month 51, 18 houses and 11 empty from month 78, people 63 -> 17.

**The answer kind that costs: callings.** Ablation on the two towns (same stand-in, `--meta=wise_refuses_callings`, all else as A):

| Town | none | sensible (A) | sensible + refuse callings | sensible + `wise_keeps_release` |
|---|---|---|---|---|
| balanced 1 | 114 | 9 (hardship 30) | **91** (hardship 9) | 21 (hardship 20) |
| forested 2 | 87 | 5 (hardship 19) | 44 at year 12, **149 at year 8**, then the wall (hardship 41) | 0 (hardship 20) |

Sensible built 37 callings in 15 towns (3-6 in the big-loss towns, 0 in two that lost nothing because they were already dead) and each is a new workplace that draws tools and a family taken from farming or tools. The calling card prices only food (`get_calling_cost`: "after" food ratio, "covered") and not the tools a new workplace will draw. Keeping the winter release/hold (`wise_keeps_release`) does not account for it (21 against 9 in one town, 0 against 5 in the other; noise). One town each, not a measure of the whole 15; arm-wide, rocky 0 built 3 callings and matched none (108 / 107), so callings are not the only thing.

**Relief** (`relief:give` 36 to 41 in fertile 1, forested 0, forested 1) shows no cost: fertile 1 (65 against 37) and forested 0 (96 against 35) are the stand-in's two best towns and the ones with most relief given. Not isolated (no relief ablation), so only "no sign of a cost".

## Answers to the brief's questions

1. **Does a sensible player beat none on year-12 people without more hardship deaths?** No, not on today's levers and this rule set: 21.5 against 39.5 (A), p 0.34 on 15 pairs; the sensible town had fewer hardship deaths only because it is smaller. It does beat none in 3 of 15 towns (fertile 1, forested 0, rocky 0 tie), and loses at most of the others.
2. **Do the tools levers widen the gap?** No: +3.9 a town, p 0.73. `tools_outlook` and `tools_deficit_work` are cards and a work petition, and the stand-in's gates already used the ToolOutlook reading; neither moved the towns that hit the wall.
3. **Why:** what costs people is not the newcomer or settler rule but what the player builds: the stand-in's one real addition to the lapse path (callings, every one a new tools-drawing workplace priced only in food) and the wall it meets anyway. With callings refused the same stand-in reaches 91 in balanced 1 (none 114) and 149 at year 8 in forested 2 (none's peak 124), then falls to the wall.

## What this says for the owner's principle

On today's game, a player's yes/no on newcomers and homes is dominated by the lapse default, and the one lever that adds is paid for out of a budget the card does not show. A hands-off town does not do worse than a well-led one because there is no lever whose effect the stand-in could see and use. The cheapest change that could make leadership matter is on the card, not in the game's tuning: price a calling in tools as well as food (and show tools cover and the food balance on it), then measure whether a player who sees it gets the 149-at-year-8 towns without the wall. The wall itself (tools drained at 25+ households with a stock near 800) is untouched by anything the player answers here; that remains TOOLW's problem (families making tools, the early deficit work petition).

## Costs and caveats

- Single run per town, 15 towns, 5 ties from towns that die early under both stances (rocky 1, rocky 2, balanced 0/2, marginal 2): the paired tests have 10-11 informative pairs and are low power. The direction is consistent (worse in 7-8 of 10-11).
- The ablation is two towns, one run each (4 runs). It supports "callings are a cost in these two towns", not an average effect. No ablation for relief, homes or backings; no fertile-1 traced pair (not run; the batch's fertile 1 is a sensible win).
- Thresholds (food ratio 1.0 and 1.2, tools cover 18 months) were fixed before running and not tuned. Not tested: a sensible variant that refuses callings (the ablation suggests it would be much closer to none), a variant that does not turn away at tools_short.
- The harness change after the batches (`food_made_ratio` and `tools_short` in the `--lead1-trace` line) is read-only; the traced towns reproduced the batch.
- Files: `tests/sim/divergence_check.gd`; logs `test-logs/div/LEAD2_A`, `LEAD2_B`, `LEAD2_trace_bal1`, `LEAD2_trace_for2`, `LEAD2_abl_*`; traces `test-logs/lead2/`.

## Next

1. `policy_sensible` with callings refused (or priced in tools) across the 15 towns, arm A, against none (one batch, about 30 min at Parallel 2).
2. If it holds, a game change: put the calling's tools draw (and the food balance) on the calling card; then measure again with a stand-in that reads the card.
