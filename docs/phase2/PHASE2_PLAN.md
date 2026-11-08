# Phase 2: The Land's Year

Plan for master roadmap Phase 2 (`docs/MASTER_ROADMAP.md`). The owner authorized it on 2026-11-07, together with Phases 1 and 3; its terms are in `docs/phase1/PHASE1_PLAN.md`. Each sprint is a branch stacked on the last. Pass criteria are fixed here before its runs, and "report in full" means no survival target. Each sprint's matched sims run against the sprint before it, on the same settings: 5 lands × 8 starts, ordinary, no player, 6 years, pooled and shared with a 30-day reserve.

| # | Sprint | What it delivers | Pass criteria (fixed before running) |
|---|---|---|---|
| S13 | **Fish and game stocks** (`feature/p2-s13-stocks`) | The town's fish and game regrow logistically and fall with every catch. Yield follows the stock. `LAND_YIELD_FLOOR` is removed (owner) | Rules tests. Saves. Full suite. Matched sims against P1-1 reported in full: stocks over time on water and forest sites, food made by fishers and hunters, hunger and deaths |
| S10 | **Food kinds and spoilage** (`feature/p2-s10-food`) | Grain, vegetables, fish and game meet the one need for food and keep differently. The store's make-up is kept beside the food total, and families count the coming spoilage in what the town will use | Rules tests. Saves. Full suite. Matched sims against S13: food spoiled per town by land, hunger and deaths, and food stored |
| V1 | **E13 town reference** | Local values from accessible coverage and an anchor, as the V0 review recommends. They inform the market and wealth, never dictate | Pooled towns identical day for day (no exchange there). Saves and determinism hold. How far exchange moves from today is reported |
| V2 | **E13 value in work decisions** | One reasoned value term in choosing and staying at work, which retires the half-year food cutoff (`SECURE_FOOD_DAYS`) and gives a prompt for missing work (the tool and wood gap) | Weights fixed before comparing. Matched on/off runs. No boom-and-bust cycle (value's monthly swing reported). Callings, values and survival still decide (shares of decisions by reason) |
| S11 | **The farming year** | Sowing and harvest seasons, labour peaks, and winter stores held as grain | Report by climate: harvest timing, stores at winter's start, hunger in late winter |
| S12 | **Soil** | Fertility per field tile that tires with cropping and recovers with fallow (and manure from S14). Suitability by soil and climate | Report over 10 years: yields per field and fallow chosen by families |
| S14 | **Livestock and draft** | Herds that breed on pasture, give food and wool, need feed in winter; oxen that raise a farm's output; manure for soil | Report: herds over time, winter feed, farm output with oxen |

Order: S13 and S10 first (built while V0 ran), then V1 and V2 on the V0 evidence, then S11, S12 and S14. The E13 proposal held V2 back until after S11 unless V0 showed that access failures and missing-work signals materially shape results. The V0 review settles which.

**Rules for Phase 2:**
- New household decisions take a profile and a context.
- Food goes through `TownLedger` and the one need for food.
- No new household loops without a stated reason (the count is in each report).
- No floors and no rescues.

**Checkpoint 2 (owner, deferred):** Do villages diverge by climate and by player policy, and is the economy still readable?
