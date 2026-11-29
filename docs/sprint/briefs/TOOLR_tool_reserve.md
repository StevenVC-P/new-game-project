# The winter tool wall: what drains the tools, and a tool reserve (brief TOOLR, 2026-11-29)
Status: built behind the city meta `tool_reserve` (off by default; default play unchanged). Open owner decision 3 (`docs/BUILDER_DIRECTION.md`).

## The trace
Probe: `tests/sim/tool_drain_probe.gd` (a subclass of the growth harness that only reads the town). It prints one `[TOOLR] S` line a season: tools by sink (`City._flows["tools"]` by cause), the upkeeps due and paid or missed, the toolmakers' days (worked, short of wood at the day's end, lost to hunger or cold), the carvers' days, workplaces by hand, and the community's and families' tools and wood. Proof that it changes nothing: two probe versions give identical YEAR and LIMIT lines on both seeds.

Runs: FOOD1's seeds at sprint base 1d18b8f, `--arrivals=4 --meta=upkeep_tools_reach,vacant_not_producer --yearly`. These were balanced_1 (190248778, 4 years) and balanced_3 (2289068894, 3 years). Logs: `test-logs/run/*-trace2_b1_off`, `*-trace2_b3_off`.

balanced_1, year 4 (people 241 → 295), tools per season:

| Season | Made | Upkeep | Carvers | Sites | Upkeeps missed | Toolmaker-days short of wood | Community tools, start → end |
|---|---|---|---|---|---|---|---|
| Spring | 315 | 231 | **92** | 3 | 0 | 0 of 270 | 137 → 81 |
| Summer | 258 | 240 | **65** | 0 | 6 | 0 | 77 → 21 |
| Autumn | 271 | 212 | **48** | 0 | 37 | 0 | 17 → 19 |
| Winter | **0** | 84 | 0 | 0 | **166** | **270 of 270** | 17 → 7 |

- **The toolmakers stand idle all winter for wood.** The hearths' reserve (`TownFuel.get_reserve`) averages 124 wood in winter. The community holds 13 wood on average, so the toolmakers can draw none. The town holds 1,519 wood, 1,480 of it in families' shares: woodcutters 848, farms 345, hunters 241. Year 3's winter was the same: 54 tools made, short of wood on 231 of 270 days.
- **Upkeep doesn't stop:** about 3 tools a day (2.8-3.0). By the end of winter 35 of 64 workplaces work by hand, 29 of them food workplaces.
- **The carvers spend the bank.** They took 205 tools in the three seasons before winter, about as much as the winter's unpaid upkeep (166). The community went into winter with 17 tools.
- **Not the drain:**
  - Building sites took 0-11 tools a season.
  - Upkeep on empty workplaces took 0-6.
  - Toolmakers lost 0-46 days a season to hunger or cold.
  - The toolmakers' families hold 114-185 tools (stranded; ownership holds; the market moves only some of them).

balanced_3 has the same root cause, and it starts earlier. Its toolmakers were short of wood on 270 of 270 days in autumn of year 2, in winter, and in the next spring, and made 0 tools in those 270 days. The town held 1,500-1,850 wood, nearly all of it in woodcutters' shares. The community held 16-18 on average against a hearths' reserve of 46-140. Carvers took 70 tools in spring and summer. Autumn's upkeep (110) then emptied the community: 125 → 24 → 6.

**What drains the tools:** wood, first. Each winter, and in balanced_3 for three seasons, the toolmakers have no wood, because the hearths' reserve takes the community's share and the rest sits in families' shares. Upkeep goes on at full rate, so the stock must carry it. The carvers decide whether it can, because they spend the year's surplus first.

## The fix (meta `tool_reserve`)
- Carvers and sculptors use only the community's tools beyond `TOOL_RESERVE_DAYS` (90) of the upkeep every kept-up workplace draws (`City.get_tool_reserve`, read in `City.apply_input_output_production`). Workshops already leave the hearths' wood in the same way.
- Their family's own tools stay theirs to use.
- Upkeep and building sites still draw on all the reserved tools. Builders aren't held back from wood either.
- **Why 90 days:** the trace's drain is a season with no tools made, so the reserve banks a season of upkeep. It was fixed before the smoke and not tuned.
- **Why only the crafts:** sites took 0-11 tools a season and empty workplaces 0-6. Families' own projects already keep the protected reserve.
- No rate changes, no new saved state (the reserve is derived from buildings), and no household loop.

Rules: `tests/tool_reserve_validation.gd`. With the meta off, a 240-day reference town (`tests/tool_reserve_reference_town.gd`) matches the base field for field. With it on, a town with no carver plays exactly as with it off.

## Smoke (one seed each, direction only; TOOLS2's two metas in both arms)
| | balanced_1 off | balanced_1 on | balanced_3 off | balanced_3 on |
|---|---|---|---|---|
| People, years 1/2/3/4 | 41/100/203/295 | 41/100/203/**329** | 54/132/73 | 54/137/**119** |
| Workplaces by hand, mean over the last winter | 12.2 (food 9.7) | **0.0** (0.0) | 9.0 (5.9) | **20.5** (15.5) |
| By hand at the end | 35 of 64 | 0 of 83 | 14 of 23 | 26 of 31 |
| Upkeeps missed in the last winter | 166 of 263 | 100 of 323 | 68 of 158 | 75 of 161 |
| Community tools, spring/summer/autumn/winter end of the last year | 81/21/19/7 | 171/187/174/9 | 3/5/5/6 | 3/33/6/5 |
| Food made/eaten, last 365 days | 1.07 | 1.15 | 0.44 | 0.62 |
| Tools to carvers, last year | 205 | **0** | 91 | 0 |

- **balanced_1:** the reserve carries the year-4 winter. There is no hand work all winter, and the town ends 34 people larger. But it ends the winter with 9 community tools, so the next spring decides. The cost is real: its carvers (146-180 working days a season) carved nothing in year 4, so homes go without carved goods.
- **balanced_3:** the reserve buys a year (119 people against 73), but this town is bound by wood. Its toolmakers stand idle for three seasons, and no reserve banks that much. The larger town then falls harder in year 3's winter (20.5 by hand against 9.0).

Logs: `test-logs/run/*-smoke_b1_on`, `*-smoke_b3_on`.

## For the owner
1. **Decision 3, the tool reserve:** the evidence supports it. It moves the year's spare tools from carving to the winter's upkeep, and the hardship stays. *Recommended:* yes, behind the meta, until a matched batch measures it.
2. **The deeper drain is wood ownership in the cold seasons.** Woodcutters' shares hold over 90% of the town's wood while the toolmakers stand idle. TOOLS2's `workshop_inputs_at_market` should let a toolmaker buy that wood, but TM1 found it adds nothing. Why it doesn't buy in winter isn't traced yet: it's the next question, before a decision on whether toolmakers may draw on the hearths' reserve for upkeep tools (survival first, S3 review).
3. **Carving goes quiet under the reserve** in towns that don't bank a season's upkeep. That is what the decision asks for, but the household-goods need will show it.
