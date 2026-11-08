# S10, S11, S12, S14: Built, Held for the Owner's Review

These four Phase 2 sprints are built and tested, each on its own branch, stacked in order. They are **held from merging**, because their costs rest on rates judged before any comparison, and the owner should see those before they change the game. S13 and Phase 1 merge on their own gate.

Matched sims for each: 5 lands × 8 starts, ordinary, no player, year 6, against the sprint before it on the same settings.

| Sprint | Pooled: towns ok / median people | Shared + reserve: towns ok / median people | What drives it |
|---|---|---|---|
| S13 (base) | 19 / 18 | 20 / 21 | |
| **S10** food kinds and spoilage | 16 / 7 | 17 / 19 | Spoilage takes 3.8–4.0% of all food made (about 31,000 units across 40 towns), and stores fall by 15–35% |
| **S11** farming year, switch **on** | **6** / 0 | **7** / 0 | Grain arrives only in autumn. Spring foundings and first winters starve, as the owner's first-stage decision found. Off by default: see `OPEN_QUESTIONS.md` |
| **S12** soil (on S10, S11 off) | 16 / 0 | 12 / 17 | Fields tire to about 0.62 of new land's yield. Food made falls 2% (pooled) to 6% (shared), and the loss falls on towns already at the edge |
| **S14** flocks and manure | pending | pending | A new fold's wool comes over years, culls give little meat (24 in six years in the rules test), and manure speeds soil near folds |

## The judgments the owner should see

1. **S10 spoilage rates** (`FOOD_SPOIL_PER_DAY`): grain 0.03% a day (about 10% a year); vegetables 0.3% (half in 230 days); fish, game and meat dried or smoked 0.6% (half in 115 days). They follow how such food keeps without cellars or salting at scale. Families count the coming spoilage in what the town will use, but they can't yet do anything about it: no granary, no preserving, no choice of what to store.
2. **S12 soil rates** (`SOIL_TIRING_PER_YEAR` 0.12, `SOIL_RECOVERY_PER_YEAR` 0.2). Cropped without rest, a field settles near 0.62. **At these rates fallow does not pay:** resting a field one year in three yields less over the cycle than cropping it continuously. So families have no reason to rest, and the roadmap's "fallow chosen by families" doesn't arise. The real responses are manure (S14, near folds), new fields on fresh soil (families now weigh soil in choosing a field site), and, later, legumes. Making fallow pay would mean faster recovery or harsher tiring, a balance call for the owner, not a fix.
3. **S11** needs the owner's decision (`OPEN_QUESTIONS.md`, question 1). The matched result is stark: 6–7 towns of 40 against 16–17.
4. **S14 flock rates** (start 8 of 40 head, growth 0.4 a year in spring and summer, culls above 70% of what the pasture carries). The cull line was first 0.85. The rules test showed no flock ever reached it in six years, so it was lowered before any comparison. Even so, flocks give little meat within a town's first years. Cattle, oxen and winter fodder are not built.

## Owner decisions

- **S10:** keep the rates, soften them, or wait for storage (a granary, preserving) before adopting spoilage.
- **S11:** (a), (b) or (c) in `OPEN_QUESTIONS.md`.
- **S12:** accept soil's cost as the land's real long-run yield, or change the rates so resting land pays.
- **S14:** keep, or extend with cattle and winter fodder before merging.
