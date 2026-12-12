# Family market: matched measure

Design: `docs/MARKET_MODEL.md`. Branch `feature/family-market`, worktree `ngg-market`. Tools: `docs/market/tools/` (`batch.ps1`, `digest.py`). Raw logs in `test-logs/market/` (not committed).

## Design (set before running)

Three arms on the same towns, one run per arm per town, paired:
- **BASE:** the build's defaults (SprintDefaults on, as the playtest plays).
- **M1:** + `family_market`. Families reckon food, wood and tools over their values' horizon; no price is capped.
- **M2:** + `family_market`, `market_work`. Work choice also reads market prices, in place of the "others already make it" head counts.

Five site kinds (balanced, forested, fertile_valley, marginal, rocky_highland) × starts 0–2 = 15 towns; natural growth (no arrivals stressor); the growth stand-in; 6 years; `tests/sim/growth_pressure_check.gd --yearly --seasonal`.

### Targets

Safety, for M1 and M2 against BASE:
- people at year 6 within −5% in total;
- no more towns emptied;
- hunger deaths higher in no more than half the towns.

Effect:
- **M1:** prices leave the old 0.5–2× band for some good in at least a third of towns (the cap is gone and families' demand differs from the fixed rules). No outcome target: M1 changes what families bring to market, not what they make.
- **M2:** more working toolmakers at year 6 in at least 9 of 15 towns than BASE, and more tools in store. The tools wall is where grown towns collapse; if dear tools draw families to toolmaking, it shows here.

A result that misses its target is reported as missed, with what the logs show about why.

## Results

Not yet run.
