# Phase 2: Questions for the Owner

These came up while building Phase 2 without the owner. Each is held behind a switch or reported, not decided, because it touches a settled decision.

## 1. The farming year against the first-stage decision (S11)

**The conflict.** `EconomyBalance.FARM_SEASON_YIELD` (0.8, 1.0, 1.4, 0.8 for spring to winter) is a first-stage owner decision (`docs/FIRST_STAGE_LOOP.md`, decision 1). It was chosen after measurement: a sharper year (0.4, 1.0, 2.2, 0.4) starved towns founded in spring (map luck 32 of 48), and 0.7, 1.0, 1.6, 0.7 still lost 3 of 20 sensible openings. S11's roadmap card, "sowing and harvest seasons, labour peaks, winter stores", asks for a year far sharper than either: fields grow in spring and summer, the grain comes in only at the autumn harvest, and winter lives on stores.

**What was built.** S11 is behind the comparison switch `farming_year`, off by default, so play is unchanged:
- Grain fields grow a standing crop at twice their old pace in spring and summer, so the yearly total is unchanged.
- The farm family harvests through autumn at `HARVEST_PER_WORKER_DAY` per working adult, by its skill.
- What is still standing when winter comes is lost.
- Forager's gardens are unchanged.
- In families' forecasts, the grain arrives at harvest.

**A limit found in building it.** A field's crop already grows with its family's hands and skill, so a family can always bring in what it grew. The harvest bites only when a family loses hands after the crop has grown (a death, or a worker leaving, in late summer): in the test, a worker lost at harvest left 162 of 1,242 grain standing. A true labour peak, where the harvest needs more hands than the growing did, would need neighbours to help at harvest. That is a new social system, not built.

**What the owner decides,** after the matched sims (`S11-on`, the switch on, against S10's runs, which are the same build with it off):
- (a) Adopt the farming year as the default, accepting what it costs spring foundings. This is in line with "no guarantees".
- (b) Keep the first-stage shape.
- (c) Adopt it with the founding season or founding provisions changed instead. That is a separate decision about founding, not a rescue.
