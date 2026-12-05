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
