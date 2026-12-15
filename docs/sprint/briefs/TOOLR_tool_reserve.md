# The winter tool wall: what drains the tools, and a tool reserve (brief TOOLR, 2026-11-29)
Status: built behind the city meta `tool_reserve` (off by default; default play unchanged). Open owner decision 3 (`docs/archive/BUILDER_DIRECTION.md`).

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

## WOOD1: why the toolmaker can't buy wood, and the community buying it (2026-11-29)
Status: built behind the city meta `community_buys_wood` (off by default; default play unchanged).

**Trace.**
- Probe: `tests/sim/wood_market_probe.gd`, which adds a monthly `[WOOD1] M` line to the drain probe's season lines. Each line shows, before the market day:
  - each toolmaker's wood, keep (by part), want and food budget;
  - each group's wood share, keep and offers;
  - every family's food budget.
  After the market it shows what cleared, and over the month the toolmakers' days by what limited their wood.
- Runs: both seeds with `upkeep_tools_reach,workshop_inputs_at_market,vacant_not_producer,tool_reserve`. Logs: `test-logs/run/*-wood_b1_base` and `*-wood2_b3_base`.

What the trace shows:
- **The want is there.** In winter the toolmakers want 80-138 wood each: their own hearth's 90 days (20-78) plus `workshop_inputs_at_market`'s month of inputs (60).
- **Supply isn't the problem.** Woodcutters' keeps are only their own hearths' 90 days (78-255 wood in total), and families offer 700-1,760 wood beyond their keeps.
- **Nobody can pay.** The toolmakers' food budget is 0 every month in both towns, because they hold no food at all.
  - balanced_3: no family in town has any budget in any month of 3 years. Families hold 9-213 food against market keeps (60 days) of 600-4,110, while the community holds up to 5,787. So the market never trades anything (`market_traded` is empty for the whole run).
  - balanced_1: wood trades 11-80 units a month, all bought by families other than the toolmakers.
- **The hearths' reserve applied to private shares is minor.**
  - Days when a toolmaker's own wood was cancelled by the hearths' shortfall (`community − reserve + own < 2`): 0-57 of 90 toolmaker-days a month, because toolmakers rarely hold wood.
  - The reserve counts every hearth, including those that burn their own wood (balanced_1, winter 4: 137 against 99-103 for the hearths the community actually warms). That doesn't bind either: the community held 6-69 wood.
- **Timing isn't the cause.** The market is monthly, and the input want is already a month.

**Cause:** the market's medium is food, and under the shared compact the food is the community's. Families never hold food beyond a 60-day keep, so the wood that families own can't reach the workshop whose output the community relies on.

**Fix (`community_buys_wood`, `TownMarket.community_buys_wood`).**
- After the families' market, the community buys from families' remaining offers (beyond their own keeps): the hearths' reserve, plus a month (`COMMUNITY_WOOD_DAYS` 30) of the hearths it warms and of its working toolmakers' wood, less the wood it holds.
- It pays at the market's wood price from its food beyond the table's reserve (`TownCommons.get_reserve`). Sellers share the food by units sold (Hagglers weigh more). Goods stay in the store.
- Survival first holds: the bought wood fills the hearths' reserve before a toolmaker draws. Buying for the toolmaker alone would be burned first, so the community buys for both.
- Rules: `tests/community_wood_validation.gd`. With the meta off, TOOLR's reference town matches field for field.
- Also, the reviewer's change: City's reserve line subtracts `TownFuel.get_reserve(self, "tools")` as well.

**Smoke** (one seed each, direction only; both arms with the four metas above; on adds `community_buys_wood`):

| | balanced_1 base | balanced_1 on | balanced_3 base | balanced_3 on |
|---|---|---|---|---|
| People, years 1/2/3/4 | 41/100/203/326 | 41/100/208/311 | 54/137/119 | 54/152/**224** |
| Tools made, winter of year 2 / 3 / 4 | 181/54/0 | 181/**143**/0 | 0/0 | **124**/0 |
| Toolmaker-days short of wood, winter of year 3 (b1) or 2 (b3) | 231 of 270 | 165 | 270 of 270 | 150 |
| Workplaces by hand, mean over the last winter (food) | 0.0 (0.0) | **16.8 (12.5)** | 20.5 (15.5) | **0.5 (0.4)** |
| By hand at the end | 0 of 84 | 44 of 71 | 26 of 31 | 14 of 68 |
| Wood bought, families and community, by year | 60/147/257/548 | 60/147/860/1,655 | 0/0/0 | 380/2,421/3,849 |
| Food made/eaten, last 365 days | 1.16 | 1.09 | 0.62 | 1.10 |

- **balanced_3 (no market at all before):** the toolmakers work through winter 2, the town nearly doubles by year 3, and its last winter has almost no hand work. Its year-3 winter still made 0 tools.
- **balanced_1 (a little market before): the cost shows.** By year 4 the community has bought every family's spare wood: offers fall to 0 from spring of year 4. The woodcutters cut 45% less (606/478/616/945 a season against 1,089/871/913/1,721). In winter 4 the community holds 11,000-15,000 food but only 6-69 wood against a hearths' reserve of 132-137, so the toolmakers are short of wood all 270 days. Hand work and missed upkeep are worse than base (210 missed against 98), and the town ends 15 people smaller.
  - The likely cause is working to need (`HouseholdEffort`): paid in food, the woodcutters need to work less. Not traced.
  - Toolmakers also made fewer tools in summer and autumn of year 4 (180-188 against 295-313) with few short days. Not traced either.

**For the owner.**
1. **The market can't serve a shared town.** Its buyers must hold food beyond 60 days of their own, and under the shared compact they never do. That stalls every exchange TOOLS2 relies on (tools as well as wood).
2. **`community_buys_wood` is a measured option, not a recommendation.** It rescues a town where nothing trades (balanced_3), and costs one where the community's buying meets working to need (balanced_1). *Recommended next:*
   - trace the woodcutters' effort under the meta;
   - consider the community buying no more than one market day's worth, or only for the toolmakers' month beyond the hearths' reserve;
   - then run a matched batch before any default.
