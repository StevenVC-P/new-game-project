# Why some days of a 200-person town take up to a minute (brief PERF1, 2026-11-28)
Status: fixed in part. The main cause is fixed with byte-identical play (`town_regard.gd`, `town_social.gd`, `town_land.gd`). Two causes remained and are written up below: the household log's prints (`city.gd`, high-risk) and the occupation review's site searches. PERF2 has since fixed the site searches, also with byte-identical play (last section).

## The pattern
The slow days are **the month's turn**: the 30th day of each month, when `City.advance_household_lifecycle_month` runs. They aren't weekly, and they don't follow a route breaking. The growth harness reads `cost_ms.day_max_30` on its snapshot days (d209, d779, d1079), and those all fall on a month's turn. That reading is the snapshot day's own cost, not a maximum over 30 days (`growth_pressure_check.gd`, `measure`: `times[-1]`). Other days cost about 50-250 ms, plus about 1 s every fifth day (`FamilyInitiative.advance`) and an occasional 1-3 s social day.

The reported case was seed 190248778 (`--from=1`, balanced, 3 years). It needs `--arrivals=4`, as in TOOLS2's run, to reach 196 people. Natural growth (`--arrivals=0`) stays far smaller.

## Measurements
These come from `tests/sim/perf1_day_profile.gd`. It is the harness with a stand-in whose `City.tick`, month lifecycle and `HouseholdMigration.advance_month` are copied call for call, with a clock around each call. Its SNAP, END and LIMIT lines match the harness's exactly. With `--probe`, after the run it times the grown town's costly calls one at a time. The machine was busy, with four Godot processes most of the time.

**Month's turn at d1079 (59 families, 196 people, 123 buildings), ms:**

| Phase | Before, output in the project folder | Before, output outside it | After the fix, outside |
|---|---|---|---|
| Whole month day | 49,054 | 22,229 | 2,476 |
| `HouseholdEffort.advance_month` | 15,490 | 15,924 | 710 |
| `HouseholdEconomy.advance_month` | 3,664 | 3,750 | 290 |
| `OccupationReview.advance_month` | 1,467 (13,559 at d1049) | 1,459 (13,784 at d1049) | 1,072 (11,689 at d1049) |
| Aging pass (prints only) | 8,661 | 144 | 89 |
| Season's birth rolls (prints only) | 11,975 | 154 | 96 |
| `HomeLadder.advance_month` (prints) | 5,699 | 33 | 44 |

The whole 3-year run took 457 s before with output in the project folder, 378 s before with output outside it, and 116 s after the fix.

The harness as normally run, with its output under `test-logs/` (`godot_run.ps1`), looked like this:
- **Before:** d1079 cost 38.3 / 37.8 s (first play / repeat), and a play took 552 s.
- **After:** d1079 cost 32.9 / 21.8 s, and a play took 347 s.

Most of what is left there is the prints (cause 2).

**Probe, grown town at d1080, ms per call (before → after):**
- `HouseholdEffort.get_desire`, one family: 270.7 → 11.6
- `OccupationReview.weigh`, one family: 479.9 → 382.9
- `FamilyInitiative.get_work_desire`, woodcutter: 47.1 → 39.6
- `FamilyInitiative.get_working_output`, food: 6.1 → 3.2
- `TownLand.get_reach_factor`, a fishing hut: 0.49 → 0.16
- `TownSocial.review_month`, the whole pass: 325 → 30

## Cause 1 (fixed): every family's decision re-ranked the whole town
Every decision that weighs the gathering's voices called `FamilyInitiative.get_receptiveness` (family_initiative.gd:922). That call reached `TownSocial.get_respected_voices`, then `TownRegard.get_voices`, then `get_ranked` (town_regard.gd), which ran `get_influence` for **every** household. Two of `get_influence`'s parts were themselves town-wide:
- **Following:** for each household, every other household's tie list was scanned (`HouseholdMemory.get_disposition`, a linear `get_tie`). That makes a ranking O(H² × ties).
- **Weight:** `TownSocial.serves_town` (town_social.gd:1065) recomputed `FamilyInitiative.get_waiting_risk(activity)` for each household. For food that reads every workplace's output (`get_working_output`, ~6 ms), so each ranking cost ~6 ms per food-working family.

`HouseholdEffort.advance_month` adds up to four wisdom appeals per family (`add_wisdom_appeals` → `GuidingWisdom.add_appeal` → `SocialDecisions.add_norm` → `get_receptiveness`). That is up to 4·H rankings, each O(H² × ties + food-workers × 6 ms): about **O(H³) a month, ~70 ms a ranking at 59 families, and 16 s a month**. The household economy's and the occupation review's appeals pay the same cost.

**Fix.** `get_ranked` now builds a disposition index once (`get_disposition_index`, which keeps `get_tie`'s first-match reading). It also passes a per-call memo to `serves_town_memo`, so the town-wide answer is computed once per activity. Within one ranking nothing changes the town, so each value is the same as before. `get_influence` and `serves_town` keep their signatures and their results. **Separately, `TownLand.get_land_factor`'s shared-reach cache key** was rebuilt on every call from three passes over the buildings (`get_rivals_key` × 3). It is now built in one pass, `get_shared_reach_key`, which gives the same hash. This change halves `get_working_output(food)`.

## Cause 2 (not fixed: city.gd): the household log's prints cost 50-200 ms each here
`City.ENABLE_HOUSEHOLD_LIFECYCLE_LOGS` is `true` (city.gd:57). `log_household_lifecycle_event` (city.gd:993) therefore prints a line per family for every monthly aging, every season's birth roll, home rises and falls, and more: about 60-120 lines on a month's turn at 59 families.

`tests/sim/perf1_print_cost.gd` measured one `print()` with Godot's output in a file under the project folder at **48-200 ms** (`test-logs/perf1/print_variants.txt`, `print_digest.txt`). With output in a file outside `D:\AI` it cost **1.6 ms**. Something on this machine stalls each write under the workspace folder: a file watcher or a scanner. I didn't identify which. This is likely also behind "piping Godot's household log stalls it on Windows".

At d1079 the prints cost about 27 s of the 49 s day.

**Proposed (owner or the city.gd owner):** turn the household log off by default, behind a switch for the runs that need it. Logging stays as it is; only the printing changes, so play is unaffected. Until then, write long runs' output outside the workspace, or exclude `test-logs/` from whatever watches it.

## Cause 3 (fixed by PERF2, below): the occupation review searches sites per family per trade
In a month where many families come due for review together (d1049: 11.7 s after the fix), `OccupationReview.weigh` costs ~380 ms a family. It runs `FamilyInitiative.get_work_desire` for every trade (family_initiative.gd:254). For each trade the family doesn't hold, that runs `choose_site` (family_initiative.gd:1052), a ring search that validates each candidate site. For trades that live off the land, it also counts the land share in reach (`TownLand.get_reach_factor_at` → `count_share`), up to `SITE_CANDIDATES` sites each. A town-wide read is repeated per trade as well (`get_hardship`, 6 ms: food outlook and ratio).

**Proposed:**
1. Score a trade's site only for the trades that could still win: weigh the terms without the land first, and search sites only while the bound could beat the best.
2. Or keep the town's candidate sites per trade for the day, recomputed when the layout changes.

Either changes evaluation order or adds a cache whose identity must be proved with a matched run, so it is not done here.

## Proof that play is unchanged
- **Harness** `--environments=balanced --from=1 --starts=1 --seed=190248778 --years=3 --arrivals=4 --targets=20,100 --repeat`, before (995f01f) and after: the SNAP, END and LIMIT lines with their cost readings removed are identical (`test-logs/perf1/before_lines.txt`, `after_lines.txt`), and each run's REPEAT is identical.
- **Profile** before and after: identical lines (`profile_outside_lines.txt`, `profile_after_lines.txt`).
- **Rules test:** `tests/town_regard_validation.gd`, `test_ranking_reads_the_town_once`. Ranked influence equals each household's influence alone, with a duplicate tie and a serving holding. The one-pass key equals the three-pass key, also after a workplace stops.

## What this means at scale
These were O(H³)-a-month paths inside decisions that look per family. Extrapolated as H³ from 16 s at 59 families, a town of 400 families would have spent about an hour on each month's turn. After the fix, the month's turn at 59 families is about 2.5 s, and the occupation review's site search is the largest remaining cost. It scales with families under review × trades × candidate sites (`docs/phase1/P1-5_scale.md`).

## PERF2 (2026-11-28): cause 3 fixed, play unchanged
**Where the time went.** `tests/sim/perf2_review_probe.gd` (PERF1's profile with a finer probe) on the grown town at d1080 (59 families):
- **The site search.** 330 searches validated 529,000 tiles, about 1,600 each, to find 8.4 valid sites each. One `TownConstruction.validate` costs ~46 µs, so that was 24 s. Trades whose land is rare search furthest: a clay pit cost 184 ms a family and a fish weir 119 ms.
- **Town-wide reads per trade.** `get_hardship` and `get_cold_hardship` together cost 18 ms, and they ran for every trade (food coming in, the food ratio, wood use and coming).
- Every family's ring overlaps every other's, and none of these reads depends on the family.

**Fix.** It is a memo for the review's pass (`FamilyInitiative.open_memo` / `clear_memo` / `close_memo`). `OccupationReview.advance_month` opens it, clears it after every change of work (the new project claims ground and counts as work claimed), and closes it at the end. Inside that pass it keeps four things:
- whether a site is open, per trade and tile (`is_open_site`);
- the land at a site (`get_site_reach`);
- `get_working_output` and `get_use`;
- each family's reachable wood.

Outside the pass nothing is kept, and each call computes as before. `choose_site` also walks only its ring's tiles, in the old order, instead of the whole square.

**Timings.** Seed 190248778, balanced, `--from=1 --years=3 --arrivals=4`, with four Godot processes on the machine. Before is a7159c8.

| | Before | After |
|---|---|---|
| Review month d1049, `OccupationReview.advance_month` | 24,051 ms | 5,016 ms |
| Review month d1049, whole day | 26,055 ms | 7,957 ms |
| All 36 months' reviews | 55.3 s | 24.6 s |
| All 36 month days | 81.5 s | 53.5 s |
| Whole profiled run | 345 s | 326 s |
| Harness, two plays | 529 s | 483 s |
| Probe, the month's review pass at d1080 | 1,163 ms | 692 ms |

Weighing one family with the memo warm costs 43 ms, against 812 ms without it. Most of the whole run is the daily ticks, which this doesn't touch.

**Proof.** The growth harness's SNAP, END and LIMIT lines, with `cost_ms` removed, are identical before and after, and REPEAT is identical in each run, for three towns:
- balanced seed 190248778: 59 families, the review month above;
- forested seed 46146651: 26 families;
- fertile_valley seed 2542650687: 6 families.

The before runs ran on a7159c8: this worktree before the edit, and an export of a7159c8. The profile's lines are identical too. The lines are in `test-logs/perf2/*_lines.txt`, with `grow_lines.py`, which strips them. Rules test: `tests/occupation_review_validation.gd`, `test_review_memo_changes_nothing`. From anchors across the map, for six trades, the ring search finds the old full-square search's site, with the memo open and with it closed. The memo searches afresh after a change clears it, and nothing is kept after the month's pass. A memo left open holds for its own town and day only, and opening one while another is open is an error. `test_memo_same_with_several_changes` plays eight months twice from the same start, once with the memo and once without it (meta `no_review_memo`), with up to three changes allowed a month. The month with three changes, two of them fishers wanting the same bank, gives the same review log and the same projects both ways. With the clear after a change removed, that test fails.

**Left.** With the memo warm, the largest costs are these:
- `get_receptiveness`: 17 ms a call, from `TownSocial`'s ranking;
- `someone_could_take_over`: 5 ms;
- searching for rare land: ~7 ms;
- refilling the memo after each change.

The same memo could serve `FamilyInitiative.advance` and `HouseholdEffort`/`HouseholdEconomy.advance_month`, which read the same figures, if each pass's mutations were checked the same way.
