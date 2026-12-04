# OPEN1: why open towns collapse after year 6

Sim-scientist, 2026-12-03. Logs: `ngg-s-pol1d/test-logs/div/POL1dM` (TOWN lines, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year`) and `test-logs/att/POL1dM` (monthly cards). One traced re-run (commit cc57122 plus the tracer, tests/sim only): balanced start 1, `policy_open`, same arguments, `--open1-trace` (`tests/sim/open1_trace.gd`, monthly workplace maintenance by trade, tools/wood/food stocks and flows, founders / town-born / newcomer households). Trace file: `test-logs/open1/trace_open/balanced_ordinary_policy_open_1.jsonl` (144 months). No game code changed. The none twin was not run; the trace was not ambiguous.

## Mechanism

Open towns grow past what the town's tool supply can keep up. Tool upkeep outgrows tool making, the tool stock runs down over about two years, then the workplaces stop being maintained and every trade loses output at once.

Traced town, balanced 1 open (month = game month; year 7 ends at month 83):

| Month | People | Households (founder / town-born / newcomer) | Tools in store | Tools made / upkeep that month | Farm maintenance (mean, farms at 0) | Food in store | Wood in store |
|---|---|---|---|---|---|---|---|
| 56 | 124 | 6 / 6 / 18 | 1233 | 58 / -39 | 100, 0 of 19 | 7613 | 828 |
| 70 | 123 | 1 / 13 / 23 | 685 | 3 / -54 | 100, 0 | 10296 | 802 |
| 78 | 144 | 0 / 15 / 25 | 292 | 25 / -60 | 100, 0 of 25 | 12373 | 867 |
| 81 | 157 | 0 / 16 / 27 | 147 | 0 / -22 | 80, 0 | 15004 | 721 |
| 83 | 162 | 0 / 16 / 28 | 129 | 0 / -8 | 31, 9 | 12260 | 525 |
| 86 | 171 | 0 / 18 / 29 | 122 | 4 / -6 | 26, 14 | 8081 | 488 |
| 93 | 180 | 0 / 22 / 28 | 93 | 0 / -4 | 18, 18 | 722 | 294 |
| 100 | 112 | 0 / 22 / 23 | 68 | 0 / -3 | 9, 19 | 43 | 147 |

1. **Tools: the cause.** From month 56 tool upkeep (39 to 60 a month, rising with the 16 to 25 farms and 5 woodcutters) exceeds what 3 toolmakers make (about 50 a month, 0 in each winter: the game holds wood for hearths, so toolmakers idle). The 1233-tool stock drains every year (1233, 937, 685, 418, 147). At about 130 tools upkeep can no longer be paid: the monthly upkeep drawn falls (22, 10, 8), and workplace maintenance falls 25 a step: farms 100 to 31 in two months, 9 of 25 at zero output at month 83, 18 of 25 by month 93. Toolmakers stay at 3 throughout.
2. **Food follows.** Food made halves in months 81-83 and never recovers, so the 12000-unit stock (150 days) is eaten in about 11 months (month 83 to 94) while households in need of food rise. Hunger deaths: 48 in year 9, 18 in year 10.
3. **Wood is a victim, not a cause.** Wood in store stays at 400-900 until the famine; wood made falls to 0 from month 86 because the woodcutters' own maintenance has collapsed (level 20, none worked). Farmland is not the limit: the farm count is 25 and flat; the farms are idle, not missing.
4. **Winter makes it sharp.** Tools made is 0 in months 58, 70 and 81-83 (winter); the last of these is the one the stock cannot absorb.

Same chain in the other nine collapsing open towns, to the extent the logs show it: each shows the "Tools are running out" and "Workplaces are wearing down" cards in an unbroken run up to the famine card (table below), and the stock readings at the crash year, from the TOWN lines, are low (tools 16-87 at the end of the crash year, e.g. fertile 1: 938 at year 6, 71 at year 8, none by year 9). The cause is seen in one traced town; the others are consistent with it, not proven by it.

## Who leaves

- Founders were gone from the traced town by month 76 (6 households at month 48, 0 at month 76), one at a time, well before the collapse. They were not the ones who left in it.
- Newcomers grew from 17 to 29 households (month 48 to 86), and 13 of them left between months 93 and 110 (28 to 15), about one a month. Town-born households held (23 to 19). People fall 176 to 63 largely through deaths and shrinking households, not mass exit: 51 households at month 93, 34 at month 110.
- Founders' share at year 12 across open towns is in the POL1dM table. Not re-derived here.

## Stand-in or game?

Both, in a specific split.

- **The game has the wall.** Four of the six none towns that reach about 25 households and 100 people also crash (fertile 1, fertile 2, forested 1, forested 2: 96, 88, 104, 112 people at the crash year). The 25 for none is a housing limit: 22 houses and 3 huts, and newcomer and settler petitions lapse for want of an empty house (balanced 1 none: "newcomer:lapsed" 22, "settler:lapsed" 13). Nothing in the game scales toolmakers with workplaces, and nothing halts a town that grows past its tool supply.
- **The stand-in removes the housing brake.** `policy_open` welcomes at 0 days (turned_away 0 in every open town) and builds homes for settlers while food holds 30 days, so open towns reach 37-49 households (houses 40-53) where none stops at 25. Of 12 open towns that pass 12 households, 10 crash (8+ hardship deaths in a year); closed and selective never do (largest town 113 people).
- **The stand-in's rule cannot see the wall.** Its gate is food days. In the traced town the store read 151 days at the end of year 7 and under 1 day at the end of year 8. The same blind spot applies to the wise rule (30 days). This is a feature of reading one stock.

## Could a real player see it coming?

Yes, from two readings, but the cards give only months and the food reading gives none.

- **Cards.** In all 10 collapsing open towns, "Tools are running out" and "Workplaces are wearing down" are showing in an unbroken run up to the "Food has run out" card. Lead time (months, tools card to famine card): balanced 1: 12, balanced 2: 9, fertile 1: 7, fertile 2: 1, forested 0: 6, forested 1: 4, forested 2: 8, marginal 0: 9, marginal 1: 1, rocky 0: 1. Median 6.5. It was the earliest of the dynamic cards (tools / wearing / grows-less-food / food-short / hearths / firewood, timber excluded) in 4 of 10 (balanced 1, fertile 1, forested 2, marginal 0), tied or within about 3 months of the earliest in 7 more, and the last to appear in none. "The town grows less food than it eats" appears in only 5 of 10 runs before the famine. "Timber is running out" shows for years in these towns and in none towns; it is not a usable signal.
- **First hunger death.** The logs have hunger deaths per year, not per month, so the lead to the first death is bounded by the "Food has run out" card, which marks the start of famine: the leads above. Lead to the death year's start would be a few months longer.
- **Stock and flow.** Tools in store peaked at month 56 and fell every month after. The card came at month 82, 26 months later. Tools made against upkeep (negative from month 56) is the early reading; the game does not show it.
- **Food days** read healthy until the last 11 months and fall to 0 within a year; it warns late and for a different reason.
- A stand-in that watched the cards would have had 1-12 months, and in two towns 1 month. The attentive player in the attention logs acted 0 times in most months here.

## Proposed fix direction (no code written)

1. **Harness (cheapest, tests what the owner meant by "open").** Give `policy_open` the same stock reading the closed variants' reasoning needs: stop welcoming and stop building homes while the tools in store cover fewer than N months of upkeep (months of cover = tools in store / tools drawn per month, from `city._flows`). Keep "welcome at 0 days" for food. Then compare open-with-tool-gate against open and none over 12 years. If the collapse goes and growth stays, the cause is the stand-in's single gate.
2. **Mechanic.** A tools reading for the newcomer and settler rules (like food days: "tools hold N months"), plus a card for the stock falling, so a player's by-law can see what the cards only name late. A winter exception: toolmakers keep a share of wood for tools through winter, so the stock does not drain in the cold months.
3. **Mechanic (response).** Families do not take up toolmaking as upkeep grows (3 toolmakers throughout). A FamilyInitiative term for a tools deficit would let the town fix itself, as it did for homes. This is a design call for the owner (scale of emergent response against player lever).
4. Do not read this as "open is wrong": none towns hit the same wall at 25 households and 100 people; closed and selective avoid it by never getting there. A cap by housing or by tool cover is the lever.

## Caveats

- One traced town; the other nine are inferred from cards and yearly stocks. The nine's tool stock readings come from TOWN lines at year ends only.
- One run each, no repeat for determinism (the traced town's crash year matches the POL1dM log: crash in year 8, people 166 at year 8; counts differ in detail by the tracer being read-only).
- "Who leaves" is from one town. The trace's "gone" count covers household departures and endings together.
- The two tests/sim files add a read-only tracer and a flag; play is unchanged without the flag.

## Next

Run fix 1 (open with a tools-cover gate, 5 sites x 3 starts, 12 years) against the POL1dM open and none logs. It needs one harness change and no game change.
