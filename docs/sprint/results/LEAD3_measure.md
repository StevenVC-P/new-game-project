# LEAD3: the calling card shows its tools cost; does a player who reads it lead better than none?

Sim-scientist, 2026-12-04. Design and targets recorded before any measured run; results are filled in below.

## Part 1: the game change (meta `calling_tools_cost`, off by default)

- `TownPetitions.get_calling_cost` is now the old cost (`get_leaving_cost`, unchanged: what the family's leaving takes from the town) plus, only with the meta and only for a calling (the record has a `building`), the new work's tools from `ToolOutlook`: `tools_draw_year` (tools a year the new workplace draws: its upkeep, if it is not tier 0 work, plus any tools its production takes as input, the same terms as `FamilyInitiative.count_use`), `tools_months_now` / `tools_keeps_up_now` (the outlook's cover and whether the makers keep up), and `tools_months` / `tools_keeps_up` (after the new work's draw, and after the leaving family's toolmaking if it makes tools). The "after" fields use the names the by-law's existing `tools` reading tests, so a callings by-law can read them (`TownPolicies.get_readings` offers `tools` to callings with the meta).
- The calling card adds one line (`describe_calling_tools`): "Their new work would wear out about N tools a year; the town's tools would last about X months, against Y now." (or "...the toolmakers would still keep up with the workplaces' use."). `get_reading` for a calling returns the same cost dictionary, so the card and the standing rules read the same numbers.
- Meta off: `get_calling_cost` returns exactly the old dictionary, the card gets no line, the readings list is unchanged. Test `test_the_calling_card_shows_the_tools_cost` in `tests/tools_wall_validation.gd` (also checks the pinned reference town's md5 with metas off, as before).
- Not changed: the calling gate in `choose_wisely`, any default, any balance number. The by-law "tools" reading for callings is new surface behind the meta; no rule uses it yet.

## Part 2: stand-ins and design

- (i) `policy_sensible` with `--meta=wise_refuses_callings`: LEAD2's player (welcome while food made >= eating and the tools cover holds, homes while food >= 1.2x and the tools balance is not negative, relief and the rest as wise) with every calling refused.
- (ii) `policy_sensible_reads_tools` with `--meta=calling_tools_cost`: the same player, but a calling is granted only if the wise player would grant it (food) AND the card's tools line says the tools last at least 18 months after the new work (or the makers keep up) AND food made still covers eating. Thresholds are LEAD2's gate months (18), fixed before running.
- Base: this branch (11280b6 plus the game change and stand-in). Same sites, starts, years as LEAD2 arm A: 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year`. `none` is LEAD2_A's (game code the same except the meta-off-identical change; checked by re-running none on rocky 0 start 0 and comparing year-12 people, 107 in LEAD2). Each arm runs with `--lead1-trace` for the tools path in balanced 1, forested 1 and 2 and marginal 0.

## Targets (each arm against none, paired by town, 15 towns)

1. T1: year-12 people better in more towns than worse.
2. T2: mean led/unled gap (mean people y12, stand-in minus none) at or above 0.
3. T3: hardship deaths (hunger + cold) per person-year no worse than none's (person-years = sum of year-end people over years 1-12).
Also reported, no target: extinctions, per-site wins (does the stand-in win some site kinds and lose others), callings granted, tools stock path in the towns LEAD2 lost big.
