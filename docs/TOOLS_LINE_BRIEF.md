# The tools line: ore, charcoal, iron, tools (brief C3, 2026-12-12)
Status now: the iron line is in every founded town. As it stood while being built: C3a built on `feature/c3a-iron` (2026-12-13, meta `c3_iron`, off by default; Town rules trial toggle "Iron comes to town"); its first checks are under "Built: C3a" at the end. C3b merged 2026-12-14 (meta `c3_iron_line`, off by default; trial toggle "The iron line splits"), under "Built: C3b". C3c not started. Approved by director. It covers milestone C3 of `docs/CITIES_DIRECTION.md` (owner approved the C0–C7 milestones on 2026-12-12) and MASTER_ROADMAP Phase 3 Track D (S15 iron, S16 tool tiers). It is a design doc, and no game code has changed yet.

## The problem
- **Grown towns collapse on tools around years 5–8** (HANDOFF, Status). OPEN1 traced the cause. From month 56, tool upkeep (39–60 a month) outruns 3 toolmakers, who make about 50 a month and none in winter. The store drains, the farms fall to hand work and a famine follows. Four of six hands-off towns that reach about 25 households crash (`docs/sprint/results/OPEN1_trace.md`).
- **Every answer so far has worked on the same wood toolmaker.** Moving stranded goods (TOOLS1, TOOLS2) and the tool reserve (TOOLR) didn't remove the wall. TOOLW (warnings, the deficit petition) moved people from 317 to 299 (noise) and cost the wise player people (`TOOLW_measure.md`: keep its metas off). TOOLR showed the winter wall is a wood wall: toolmakers can't get wood while the hearths' reserve holds it.
- **The arithmetic behind it:** one wood tool covers one upkeep, and a workplace needs one about every 20–24 days. One toolmaker family keeps up about 15–20 workplaces, and only outside winter. A town of 300 people (about 60 workplaces) needs 4–5 toolmakers who never idle, so each family's work buys only a little of the town's growth.
- **Iron is on the land and nothing uses it.** Town maps already hold `resource: "iron"` tiles (rough ground, `LocalCityMapGenerator`). Regional clusters lie only near mountains (`regional_chunk_generator.gd:434`), and the site survey shows `iron_access` (`SettlementSiteProfile`). The audit's verdict is "Nothing uses iron" (`docs/archive/RESOURCE_AND_PRODUCTION_AUDIT.md`).

**The answer is a new production line, not a rescue.** An iron-edged tool lasts several times as long as a wooden one, and the forge burns charcoal, not the hearths' wood. Iron has to be dug and smelted by families on ore land that has woods in reach, or bought from a trader. Each stage is one family, and it can fail.

## The player's decision
Families take up every stage themselves; the player never places a building and never sets a price. The player decides:
1. **What the town buys from traders** (each summer and autumn visit, 1–4 a year; existing `TownTrade` lots). Iron is worth five tools in upkeep but costs food, wood or stone that the town also needs. The right answer depends on the tools outlook, the food store, and whether the town has ore of its own. For a town without ore this is its main way to get iron.
2. **Where the woods go** (existing clearing marks, a few times a year). Woods now feed the hearths, the hunters and the charcoal. A bloomery or collier fells marked woods first, otherwise the nearest. Keeping woods by the hunters' lodges starves the line, and feeding the line thins the game.
3. **Backing a family for the short stage** (C3b, the work petition; a few times a year in a growing town). "The Harlows on the ore hill would take up charcoal burning; their field makes 3 food a day." The card shows what the family leaves and which stage it unblocks.
4. **Growth against the line** (existing newcomer and settler petitions, and the tools outlook, which now counts iron). A town can welcome families faster if the line keeps up. When a stage breaks, the same growth turns into a debt.
5. **Founding** (new towns): the site survey already shows iron. Under this line, a site without ore is a site that has to trade for its tools.

**What families do on their own:** they choose smelting, ore digging and charcoal burning by the existing scored work terms (land, food security, "no one makes iron", and under C1 the price). The smith works the iron it has. Leadership still matters: answering the trader, the woods and the backing petitions is what turns a line that comes and goes into one that keeps up.

## How it works

### The chain
| Good | Unit (game convention) | Keeps | Made by | Used by |
|---|---|---|---|---|
| ore | a basket of bog or hill ore | yes | ore pit, then mine (C3b) | bloomery |
| charcoal | what about 4 wood makes | yes, dry | charcoal clamp, then collier's hearth (C3b) | bloomery, smith |
| iron | about 1 kg of bar iron; the bloom is consolidated at the hearth, so it isn't a separate good | yes | smelting hearth, then bloomery | toolmaker (as smith) |
| tools | one upkeep, as today | yes | toolmaker | upkeep, building sites, carvers, sculptors |

**Bloom is not a separate good.** Splitting it from bar iron adds a stage that no family would make a different choice about.

### Workplaces (two-adult family, full reach; hand work is `TIER0_OUTPUT_FRACTION` of its tier 1 type, with no tool upkeep)
| Hand work → proper | Site | Per day (tier 1) | Notes |
|---|---|---|---|
| **Smelting hearth → bloomery** (C3a) | At least one iron tile in its footprint (`TownDeposits.DEPOSIT_OF["bloomery"] = IRON`); woods in reach as a woodcutter's (`TownWoodland.take_timber`) | **Self-supplied:** `BLOOMERY_SELF_IRON_PER_DAY` 0.25 iron. It digs `ORE_PER_IRON` 2 deposit units and fells `SELF_SMELT_WOOD_PER_IRON` 12 wood (charcoal for the smelt and the forge) for each iron | No burning or smelting in winter (`IRON_SELF_WINTER_FACTOR` 0). The output is the smallest of: rate × deposit factor, what's left underfoot ÷ 2, timber taken ÷ 12. Build: 10 wood, 1 tool, 8 days; the hearth costs nothing and takes 3 days |
| **Bloomery, bought inputs** (C3b) | as above | `BLOOMERY_IRON_PER_DAY` 1.5 iron from `{"ore": 2, "charcoal": 2}` each | Works all year from stock. Short of either input, it falls back to self-supply (0.25), as a workplace without tools falls to hand work |
| **Ore pit → mine** (C3b) | On iron tiles, as the stone pit stands on stone | `ORE_PER_DAY` 4.0 × deposit factor | `IRON_DEPOSIT_UNITS_PER_TILE` 800; four good tiles last about 2 years at full rate, then the mine is worked out (existing `TownDeposits.is_worked_out`) |
| **Charcoal clamp → collier's hearth** (C3b) | In woods, as a woodcutter is placed (`TownLand.get_reach_kind` → TIMBER) | `CHARCOAL_PER_DAY` 2.0, felling `CHARCOAL_WOOD_PER_UNIT` 4 wood each | None in winter. Charcoal isn't hearth fuel, so `TownFuel` reserves none of it |
| **Toolmaker, working iron** (C3a) | existing | While it can draw iron: `TOOLMAKER_IRON_PER_DAY` 1.0 iron → `TOOLS_PER_IRON` 5 tools. C3a fuel is folded into the smelter's felling; from C3b each iron also takes 1 charcoal | It works iron first, then wood (2 wood a tool, as today). A tool mender working iron makes a third. It needs no hearth wood, so it works in winter from the iron in store |

**Why five tools per iron.** One unit of "tools" is one upkeep of wear (about 0.2 kg of iron edge, re-steeled or replaced). At 300 people, about 60 workplaces use 1,080 upkeeps a year. That is about 216 iron, or 0.7 kg a person a year, below the 1.6 kg per head of England in 1500 (King, via the secondary source below). The rest of that 1.6 kg went to nails, fittings and arms, which this line doesn't model.

### Labour per upkeep (the arithmetic the measure checks)
- **Wood route:** 1 toolmaker day plus 2 wood (a third of a woodcutter day), about **1.33** family-days per upkeep, and none in winter.
- **C3a, a self-supplied bloomery:** 4 bloomer days plus 1 toolmaker day per iron, which makes 5 upkeeps: **1.0** per upkeep. It works all year from the iron stock.
- **C3b, a split line:** ore 0.5, charcoal 3 ÷ 2 ÷ 0.75 (no winter) = 2.0, bloom 0.67, smith 1: about **0.83** per upkeep. A single bloomer family can then supply about 540 iron a year, enough for a town of about 700.
- At 300 people the split line takes about 0.4 bloomer, 0.3 miner, 1.6 colliers and 0.6 smith, roughly 3 family-years. The wood route takes 4–5 toolmakers. **The gain is real but modest; most of it is that the work no longer stops in winter, and that iron can be stored and traded.** The wall moves from tools to iron: stage failures, the ore working out, the woods.

### A town without ore (what exists in code today)
- **Traders** (`TownTrade`, summer and autumn, linked towns only). This is the only outside source in code. Under the meta, "iron" joins `TRADER_OFFERS` and `TRADER_WANTS` (`VALUE_IN_GRAIN["iron"]` 30). A trader offering iron carries `TRADER_IRON_GRAIN` 300 grain of it (about 10 iron, 50 tools), against the default `TRADER_GRAIN_PER_GOOD` 80. The player trades community goods for it. Offers are seeded per visit (`choose_goods`), so iron is on offer at about a third of visits.
- **No neighbour trade or regional market exists yet** (Phase 5, "trader wants and offers from the neutral town's own geography" is backlog). Until then a town without ore and without a road or river link has no iron at all, and that town keeps the wall. This is geography, not a bug (owner call 1).
- **Grounding:** most medieval village smiths bought bar iron rather than smelting it. Smelting sat near ore and woods, and iron was one of the few goods a village had to get from outside.

### How each stage reads the market and the town
- **Work choice** (`FamilyInitiative.get_work_desire`). The bloomery's activity is "iron" (`get_activity` from PRODUCTION). Its terms are:
  - land: the deposit factor × the timber reach at the chosen site (`choose_site`), with no site meaning not available;
  - "the town's food isn't secure yet": an existing term, because the bloomery is a deposit trade;
  - "no one makes iron" (the comfort term), which fires because toolmakers count as users of iron (`count_use`: each toolmaker at `TOOLMAKER_IRON_PER_DAY` while the meta is on). A good with users is not "a pile no one uses".
  - **M2** (`market_work`, C1): the price term replaces the "others already make it" head count, the reason TOOLW's toolmakers never rose. Without M2 a second bloomery meets −2.5 per maker. So C3 is measured with C1's market in both arms.
- **C3b's upstream stages** use the input pattern of `add_industry_terms`. The bloomery's ore and charcoal use counts in `get_use`. The ore pit and clamp see "no one makes ore", and under M2 the uncapped price of a good that is wanted with none offered.
- **Inputs at market:** the bloomery and smith want ore, charcoal and iron as workshop inputs (`TownMarket.WORKSHOP_INPUTS_AT_MARKET`; M1's keep includes "its workshop's needs"). So iron in the bloomer's own share reaches the smith, and doesn't strand as tools did in TOOLS1.
- **Reviews:** a bloomery or mine worked out frees its family (existing). A bloomery idle for want of woods reviews under the existing land-failing review (`OccupationReview.LAND_FAILING_REVIEW`, on by default).

### How a broken stage shows
- **Prices (C1 M3, "What the market day said"):** the card shows iron, ore and charcoal with no new code, for example "Charcoal fetches 2.6 times its worth: the bloomery wanted 24, none offered."
- **The tools outlook** (`ToolOutlook.read`) counts iron-made tools in making (iron in store and expected × 5, with winter making no longer zero if iron is held). The card line reads: "Toolmakers worked 9 iron last month (45 tools); 14 iron in store. The bloomery made none since autumn."
- **An Overview card, "The iron line is short of <stage>"** (C3b, caution): it shows when a stage held up the next one on 10 or more days of a month (`IronLine.note_wait`, the pattern of `WinterOptions.note_wait`). It has one line per stage, naming the family or "no one" ("Ore: the Harlows' mine, 2 years left. Charcoal: no one; the bloomery burns its own, a sixth of its pace."), and buttons to the work petition and the woods marks.
- **Petitions (C3b):** `find_work` gains "iron" as an activity. It asks a family to take up the short stage when the tools outlook is short (cover under `TOOL_WORK_PETITION_MONTHS` 12) and the town's toolmakers waited for iron that month. The stage asked for is the one the line note blames, and its occupation is taken from a new `WORK_OCCUPATIONS` entry per stage. The backer is chosen as today: never a sole food, wood or tools producer. A smelting-hearth or ore-pit petition needs an iron site within reach (`find_site`; "a yes must build").
- **The council** lists the line's month in its report: iron made and used, and the stage that held it up.

### Tool kinds chosen by values (S16, C3c)
- Tools split into **wood tools** (the existing good, renamed in the UI) and **iron tools** (`iron_tools`, one per iron).
- An iron tool given at upkeep sets that workplace's next interval × `IRON_TOOL_LIFE_FACTOR` 5. This is a saved `Building.kept_with_iron` flag read in `get_maintenance_interval`, as stone material already lengthens it.
- A workplace kept with iron also makes `IRON_TOOL_OUTPUT_FACTOR` 1.15 more (iron shares and axes), a real cause rather than a rescue. It is measured as its own arm.
- A family that keeps its own holding up chooses by price per upkeep-day over its horizon (`FamilyMarket.get_horizon_days`): thrifty and cautious families buy iron and lavish ones buy cheap wood. The community's upkeep follows the compact's stance.
- C3c reverses C3a's simplification (iron makes five units of the one tools good), so it comes only after C3a/b show the line runs.

## Systems it touches
- **`economy_balance.gd`:** a new section, "Iron line (C3)", with every rate above. It adds PRODUCTION entries for "bloomery" (C3b bought inputs), "mine" and "collier"; BUILD_COSTS and BUILD_DAYS for the six types; `VALUE_IN_GRAIN` for ore 4, charcoal 4 and iron 30; and the trader numbers.
- **`building.gd`, `building_tiers.gd`:** types and display names (Smelting Hearth, Bloomery, Ore Pit, Mine, Charcoal Clamp, Collier's Hearth), and the `TIER0_TO_TIER1` entries.
- **`industries.gd`:** `TRADE_META` gates the new trades behind their metas (the IND1 pattern, `is_offered`).
- **New `scripts/domain/iron_line.gd`:** `is_on` and `get_stage` (the switch); `self_supply(city, building, amount)` (deposit and timber limits, winter); `work_iron(city, building)` (the toolmaker's iron recipe: charge iron (and charcoal), deliver `TOOLS_PER_IRON` × made through `TownCompact.deliver_output`); `note_wait` and `read` for the card. Pure and unseeded.
- **`city.gd` production loop** (high risk, near line 1529, beside the potter's branch): route the bloomery to `IronLine.self_supply` when its inputs are short, and the toolmaker to `IronLine.work_iron` while it can draw iron. `apply_input_output_production` is unchanged.
- **`town_deposits.gd`:** an `IRON` kind, units per tile, `DEPOSIT_OF` for bloomery and mine. **`town_land.gd`:** reach kinds. **`town_woodland.gd`:** `take_timber` for the bloomery and collier.
- **`family_initiative.gd`:** `count_use` for iron, ore and charcoal; nothing else new, since the existing terms carry it. **`town_petitions.gd`** (C3b): `find_work` and the iron card. **`town_trade.gd`:** the offer and want pools and iron's lot size under the meta. **`town_ledger.gd`:** iron, ore and charcoal shown when held (the `SHOWN_GOODS` iteration under the meta only, so towns with it off price nothing new). **`tool_outlook.gd`:** making from iron.
- **UI:** `overview_page.gd` (the line card, C3b), the building info, `building_visuals.gd` (draw the new types with the workshop placeholder), and the Town rules trial toggle (`game_menu.gd`, `app.gd`; main-scene rules apply).
- **Goods move through `TownLedger`** like every other good: output is delivered under the compact, and inputs are charged to the worker's share and then the community's.

## Scale
- **Per family:** each stage is one holding with one family, as every trade is. Costs are those of a quarry or woodcutter (one deposit read, one timber take a day).
- **Per town:** the line note and `ToolOutlook` walk the buildings once a day, memoised: about 40 buildings at 20 households, 400 at 200 and 4,000 at 2,000. That is well under a millisecond a day, and no per-family loop is added.
- **Grouped families (Phase 4):** rates are per family and linear, so a grouped record of N colliers works as N colliers. A town's single bloomer is exactly the "irreplaceable supplier" that Phase 4's replaceability rule keeps individual. It changes representation only, so the bloomer gets no protection.
- **New problems at scale:** charcoal fells about 4 wood per charcoal. A town of 500 on the split line fells about 30 woods tiles a year for iron, on top of its hearths. The woods recede, hunters lose game, and colliers walk farther. The ore works out in years, not decades, and the next ore lies farther out (C6 districts).

## Grounding
- **Bloomery yields:** an experimental Wealden bloomery made a 1.5 kg bloom from 15 kg of ore, about 10% of the ore's mass ([Wealden Iron Research Group](https://www.wealdeniron.org.uk/experimental-bloomery-ironmaking/exp-bloom/)). Total charcoal is roughly equal to ore by weight ([Bloomery](https://www.wikipedia.org/wiki/Bloomery), uncited). One run used 70 kg of charcoal and 16 kg of ore for a 4 kg bloom ([Sauder and Williams, Kiel](https://www.tf.uni-kiel.de/matwis/amat/iss/kap_a/advanced/aa_2_5.html)). The game's "2 ore + 2 charcoal per iron" keeps the ratio of ore to charcoal; its units are baskets, not kilograms.
- **Charcoal from wood:** traditional earth kilns yield roughly 15–25% by mass. That is general knowledge, and the right source to check it is the FAO's charcoal-making manuals. `CHARCOAL_WOOD_PER_UNIT` 4 is a game convention inside that range.
- **Village smiths bought bar iron:** see [Goodall on the medieval blacksmith](https://www.medievalists.net/2011/06/the-medieval-blacksmith-and-his-products/) and the [Cheveley village smithy report](https://archaeologydataservice.ac.uk/catalogue/adsdata/arch-1895-1/dissemination/pdf/PCAS/PCAS2020_publish2023/pdfa_files/PCAS2020-Cheveley-indd.pdf). Iron was among the few goods a village had to get from outside ([encyclopedia.com](https://www.encyclopedia.com/history/news-wires-white-papers-and-books/commercial-production-methods-exchange)).
- **Per-capita iron:** 1.6 kg a head in England in 1500 (Peter King, via a secondary source, [medium.com](https://medium.com/world-building-101/not-a-steel-age-a711ef7353d9); check King before relying on it).
- **Seasonality:** smelting and charcoal burning were summer trades and smithing ran all year. That is the reason for the winter rules.
- **Adoption:** the first smelter does every stage itself (the hand hearth). Specialists come when there is enough work to split. That follows the historical order and the project's "adopted, not unlocked" rule.
- **Ask the historian** before C3c's life and output factors are tuned.

## First milestone and the ones after
Each milestone is a city meta for the harness, copied on the first month to a saved field `iron_line_stage` (0 off, 1, 2, 3; the WinterOptions pattern), with a Town rules trial toggle for the owner's play. It is off by default until measured, and with it off the pinned reference towns keep their md5s.

**C3a, iron comes to town** (meta `c3_iron`; the first playable slice). It adds iron as a good, the smelting hearth and bloomery (self-supplied), the toolmaker's iron recipe (5 tools per iron), iron in trader offers and wants, `ToolOutlook` counting iron, and iron on the stores and market lines.
- Files: economy_balance, building, building_tiers, industries, iron_line (new), city.gd production, town_deposits, town_land, family_initiative (count_use), town_trade, town_ledger, tool_outlook, building_visuals, game_menu and app (toggle), save_codec only if the field needs it (domain fields save on their own).
- Tests: `tests/iron_line_validation.gd`:
  - a smelter on ore with woods makes iron, and none on rough ground without iron;
  - none in winter;
  - the deposit falls by 2 per iron and the woods by 12;
  - a toolmaker with iron makes 5 tools per iron, also in winter, and without iron makes wood tools as before;
  - trader offers include iron only under the meta.
- Plus a save case: save mid-line, load, play 60 days, and compare.

**C3b, the line splits** (meta `c3_iron_line`, needs `c3_iron`). It adds ore and charcoal as goods; the ore pit and mine, and the charcoal clamp and collier's hearth; the bloomery's bought-input mode, falling back to self-supply; charcoal in the smith's recipe; the line note, the Overview card, `find_work` for iron, and the council line.
- Files: as C3a plus town_petitions, overview_page, the council report, and occupation_review if a worked-out mine needs its reason worded.
- Tests:
  - a town with a mine, a collier and a bloomery runs the bloomery at 1.5;
  - removing the collier drops it to 0.25 and raises the card within the month;
  - the petition names the short stage and needs a site;
  - with the meta off, no petition comes.

**C3c, tool kinds by values** (meta `c3_tool_kinds`, needs C3b; S16). It adds iron tools as a good, `kept_with_iron` with its life factor, the output factor as its own arm (`c3_iron_output`), choice by horizon and values, and building sites that take either kind.
- Files: building.gd (saved field, interval), city.gd upkeep (`update_building_maintenance`), town_market (wants by kind), family_market (if merged), the home ladder's "kept in tools" reading, and the UI names.
- Tests: an iron-kept workplace's interval is × 5; a thrifty family buys iron tools and a lavish one wood tools at equal prices; old saves (no field) load as wood-kept.

**What the owner sees:**
- **C3a:** on a hill town, a family puts up a Smelting Hearth on the rusty ground by the woods. Iron shows in the stores, the toolmaker's card says "working iron", and the tools card holds through winter. The town passes 25 households if its line keeps up, and the trader sometimes offers iron for food.
- **C3b:** separate families dig, burn and smelt. When the collier dies, the Overview says so, charcoal turns dear on the market card, and a petition asks the Lowes to take up the clamp.
- **C3c:** families named on the Families page keep wooden or iron tools by their own values.

## Measures (fixed before running)
- **Design:** 30 towns, 12 years, ordinary, `--compact=shared`, stand-ins `none` and `policy_open`, matched by site and start. **15 "ore" towns** (a harness-only group: at least 8 iron tiles with 40 or more woods tiles within 6 of them, drawn from the divergence pool) and **15 standard towns** (5 environments × 3 starts).
- **Arms:** BASE (develop defaults, plus C1's market metas in both arms if C1 isn't the default yet) against ON (`c3_iron`). For C3b, ON against ON + `c3_iron_line`. Open also gets a harness flag `--buy-iron` (buy iron when offered while tools cover is under 18 months), so trade is played.
- **Measures per town:**
  - alive at year 10 (people > 0 and no collapse year, 8+ hardship deaths, in years 9–10);
  - people at years 10 and 12;
  - **tools per workplace** (tools made a year ÷ upkeep due a year, and the store ÷ workplaces at year 8);
  - **stage failures** (bloomery-months making under half its rate for want of a stage, toolmaker-months waiting for iron, worked-out mines, and the months each took to recover);
  - iron made and bought;
  - woods tiles felled for iron;
  - hunger deaths per 100 person-years;
  - tick ms at equal size.
- **Targets:**
  1. Ore towns, open: people at year 10 up against BASE (paired sign test on changes of 5 or more people, p < 0.05), collapse-years down, and the median at year 12 at least 200 (the C3 target of 200–500).
  2. Ore towns: tools per workplace at year 8 at 1 or more in at least two-thirds of the towns that reached 25 households.
  3. **No rescue:** standard towns without ore stay within noise of BASE without `--buy-iron`. The gap between ore and no-ore towns widens.
  4. **Leadership matters:** in ore towns the led/unled gap (open minus none, people and deaths) is no narrower than in BASE.
  5. **Fragility is real** (C3b): at least one stage failure in at least a third of ore towns by year 12, with a visible cost (tools per workplace falls). A line that never breaks has been tuned too easy.
  6. Costs within bounds: hunger deaths not up; hunters' output and cold homes reported; tick ms up under 5%.
- **The cheapest first check, before any surface is built:**
  - (a) How many pool sites have iron tiles with woods in reach (`Divergence.collect_pool` already records `iron_tiles`; a read-only print). If there are fewer than 15, the ore group shrinks and the report says so.
  - (b) A 4-town, 8-year smoke run of C3a's production rules alone. Stop and report if no family takes up smelting by year 4 in any ore town.

## Owner calls
1. **Towns without ore keep the tools wall unless they trade.** This is geography mattering (`GAME_VISION.md`), and generation guarantees nothing. But most lowland towns have no iron, and until Phase 5's neighbours the only source is a trader at about a third of visits.
   - *Options:* (a) accept, with the trader as the outlet; (b) bring forward a simple "the market town sells iron" lot every visit; (c) neighbour trade first.
   - *Recommendation:* (a) for C3, with the site survey and the new-town screen saying "no iron in reach: tools must be bought". Revisit with C3's numbers for no-ore towns.
2. Nothing else here needs the owner. Commissioning a bloomery as commons is ruled out by the direction (families build workshops; commissioning is for what the town holds in common). The tool unit, rates, trader size and the C3c split are director calls, recorded above.

## Risks and the cheapest check
- **Too few towns have ore.** Regional iron lies only where mountains are, and none of the five harness environments selects for it. Check: (a) above, before building.
- **No one takes up smelting.** It is a deposit trade, so it carries the food-insecurity penalty, and its first comfort term is weak, which is how the toolmaker count stalled. Check: (b) above. If it stalls, the answer is C3b's petition and the player, not a stronger term, because the owner wants the tools wall answered through the player (2026-12-03, TOOLW).
- **C3 depends on C1.** Without M2 the second bloomery and the upstream stages meet head-count penalties. Measure C3 only on C1's market.
- **Woods pressure** may move the collapse from tools to cold. Watch cold homes and hunters' output. That is a real new problem, so report it rather than tune it.
- **C3a's "5 tools per iron"** keeps one tools good so that upkeep, the market and the UI stay unchanged. Its cost is that S16's choice waits for C3c. It is reversible: C3c converts the stock.

## Built: C3a (2026-12-13, `feature/c3a-iron`)
- **As briefed**, with these choices: iron is never an essential shortage (`FamilyInitiative.get_shortage`), since a toolmaker without it works wood; otherwise every toolmaker would make "the town will run out of iron" a +4 pull, a rescue. The bloomery's calling is the Deep Earth's only (not the Forge Bench's, so smiths aren't drawn off the toolmaker). Output is the rate × the deposit factor, capped by ore ÷ 2 and timber ÷ 12, as briefed; the family's land reading (choice and the land-failing review, `OccupationReview.LAND_FAILING_KINDS` gains "iron") is ore × felling distance. A trader's 15-grain lot can't buy a 30-grain bar, so a lot for iron gives enough of the wanted good for one bar. The trial toggle is one way (a town keeps the line; "Play this start again" gives it without).
- **The market:** C1's family market isn't on develop. A one-line hook in `TownMarket.get_wants` lets a toolmaker family want a month of iron (`IronLine.add_market_wants`); C1 replaces it.
- **Check (a), the pool's ore:** 6 of 222 pool sites hold any iron and 1 meets the ore group's rule (8+ iron tiles with 40+ woods within 6): Kessel Highlands (32 iron, 172 woods). The others: 153/30, 231/15, 82/2, 35/1, 11/1 (iron/woods near it). The ore group can't reach 15 from this pool; iron lies where woods don't.
- **Check (b), the smoke run** (growth check, `--environments=iron --starts=4 --years=8 --meta=c3_iron`, the "iron" group: 8+ iron tiles, most woods first): two of the four sites empty in year 1 with the meta off as well (4 and 0 people), so they say nothing. Both viable towns took up smelting by year 4: Kessel a bloomery on day 1409 (end of year 4), Redfang Coast (seed 440844048) a smelting hearth on day 693, a bloomery by year 4. By year 8: 447 and 210 iron made, 269 and 159 worked (1,345 and 795 tools), 157 and 167 people.
- **Seen in the smoke run, not tuned:** the iron left unworked (178 and 51 bars at year 8) is all in families' shares, none the community's: the smelter's 40% under the shared compact strands, the hook's want not being bought (food budgets). Redfang's smelter family left in year 8, its bloomery stood empty, and tools fell from 817 to 7 with 31 workplaces by hand while 51 bars sat in families' shares. That is the fragility the brief asks for, and the stranding C1's market is meant to answer.

## Built: C3b (2026-12-13, `feature/c3b-iron-line`)
- **As briefed:** meta `c3_iron_line` (counts only with the line on), latched into `iron_line_stage` 2 on the month step, and a one-way Town rules trial "The iron line splits". Ore and charcoal are goods (worth 4 grain each, shared as tools are, shown in the stores under the meta). The ore pit → mine digs the iron deposit (`TownLand.ORE`, `TownDeposits.DEPOSIT_OF["mine"]`), 4 a day × the deposit factor, worked out as a quarry is. The charcoal clamp → collier's hearth stands by woods as a woodcutter does (`TownLand.TIMBER`, felling factor), 2 a day, 4 wood felled each, none in winter (`IronLine.burn`). A bloomery (or its hearth, at a third) that can draw 2 ore and 2 charcoal for a bar smelts at 1.5 a day all year, with the deposit factor and digging off for that day (`IronLine.buys_inputs`, a base-pace override in `City.get_current_building_output_amount`, inputs through the unchanged `apply_input_output_production`); short of either it supplies itself at 0.25. The smith's bar takes a charcoal. Families choose the new trades by the existing terms ("no one makes ore/charcoal", the users being the bloomery and the forge, `IronLine.get_line_use`; the mine weighs the town's food as a deposit trade; neither good is ever an essential shortage). Callings: the mine is the Deep Earth's, the collier the Forest's.
- **The line note** (`IronLine.note_wait`, once a day a stage): a bloomery falling back notes which input it lacked; a toolmaker that couldn't work iron all day notes iron, else charcoal. A stage at `IRON_LINE_WAIT_DAYS` 10 days this month or last shows the Overview card "The iron line is short of <stage>" (one line a stage naming the families or "no one", the toolmakers' waits; buttons to back the open line petition and to mark woods), is the stage a work petition asks for (`TownPetitions.find_line_work`: tools cover under 12 months and the toolmakers waited; occupations mine, collier, bloomery; only where the hand work has a site; never the line's only family at a stage), and goes into the council's report (`IronLine.get_council_lines`). A line petition's "shortage" for the by-laws is the share of the month the stage held the line up.
- **Choices made:** (1) *Forge credit.* C3a's 12 wood a bar already paid the forge's charcoal, so a self-supplied bar is worked without charcoal (`iron_line["forge_credit"]`; iron held when a C3a town is switched to C3b is credited too). Delivering that charcoal as a good was considered and rejected: a bloomery with a mine would smelt the smith's charcoal as bought input. So the split costs a C3a town nothing until it buys; trader iron and bought-input iron need a collier's charcoal at the forge, and the line note says so. (2) Waits count days a stage held the line up, not the bars lost. (3) The blame: a bloomery's missing input before smelting itself, more days first, upstream first on a tie; smelting is listed whenever the toolmakers waited for iron, so a petition falls through to it when no family can take up the input. (4) No family names exist in the game, so the card names "Household N".
- **Deferred:** the community offering its iron at market (`CITIES_DIRECTION.md` Next, step 3's fix) lives in `family_market.gd`, which another engineer owns and is changing to do exactly that; nothing here touches it. A worked-out mine reuses the existing worked-out release and the new "Ore is running out" livelihood card; `occupation_review.gd` needed no new wording.
- **The smoke run** (growth check, `--environments=iron --starts=4 --years=8`, `--meta=c3_iron` against `--meta=c3_iron,c3_iron_line`; the "ore" group still has one site on develop). The C3a arm repeats C3a's smoke exactly (447 and 210 iron made, 157 and 167 people at year 8). The two empty sites say nothing again. Split: **families take up both new stages.** Kessel: a mine in year 4; Redfang: an ore pit in year 2 (a mine by year 5) and a collier's hearth by year 5. **The bloomery reaches its bought pace only briefly**: Redfang made 52 of its 204 bars from bought inputs (36 of them in year 6), on 0–1 days a month in the months sampled; charcoal is the short stage on 29–30 days of every month from year 3, and the collier burnt only 137 charcoal in three years. People at year 8: Kessel 159 (157 under C3a), Redfang 125 (167); both arms' Redfang ends with its bloomery empty and tools near nothing.
- **Seen in the smoke run, not tuned:** Kessel's mine dug its four tiles out (3,200 ore, years 4–7) before any bloomery stood: "no one makes ore" pulls a family to mine with no smelter to use it, and a mine digs whatever the store holds. Its bloomery then came later than under C3a (day 2345 against 1409) and made 137 bars by year 8 against 447. The potter's rule (fire only while the store holds less than `NO_USE_STOCK` beyond what is used) is the obvious answer for the mine, and "no one makes ore" might count only while something uses ore; both are director calls for before the C3 measure. The collier's low output is not yet traced (hand work, felling distance or its family's time).
- **Off is unchanged:** the pinned reference town plays to its md5 with no meta and with `c3_iron_line` alone; with `c3_iron` alone it plays to the full-capture md5 taken on develop 21dd1cd (`C3A_REFERENCE_MD5`). Tests: `tests/iron_line_validation.gd` (the rates, the fallback, the smith's charcoal and credit, a split town that breaks when its collier leaves and raises the card within the month, the petition naming the short stage and needing a site, none with the meta off, a stage-2 save round trip played 60 days).

### The two director calls (2026-12-14)
- **Ore and charcoal are missed only while something uses them** (`IronLine.lacks_users`): "no one makes ore" needs a bloomery at work; for charcoal, a bloomery or a forge.
- **A mine rests when its ore has no use** (`IronLine.limit_digging`, the potter's rule): at `NO_USE_STOCK` with no bloomery at work, else at a season of the bloomeries' use beyond that. It counts only ore the bloomeries can draw, so ore stranded in the miner's share never stops the mine while a bloomery goes short. The building info says why it rests.
- **The smoke run again** (same four sites, 8 years, split arm; one town each, so a check and not a measure):

| Town | C3a | Split, before | Split, now |
|---|---|---|---|
| Kessel: people / iron made / ore dug | 157 / 447 / – | 159 / 137 / 3,200 | 157 / 371 / 949 |
| Redfang: people / iron made / ore dug | 167 / 210 / – | 125 / 204 / 3,200 | 162 / 249 / 524 |

  Kessel's bloomery stands by the end of year 4 again, as under C3a, and the mine comes after it.
- **The collier's low output, traced: Redfang has no trees.** Its whole map starts with about 6,400 wood (Kessel: 153,500) and holds none by year 8, in C3a's arm as well. The collier's hands, skill, time and effort are all near full; its felling factor is 0.12 in year 6 and 0 from year 7. The rates stand. Redfang can't judge the split line; the ore towns (`--environments=ore`) require woods.
- **Open for the measure:** Kessel has woods and charcoal is its short stage from year 4, yet no family takes up burning in 8 years, so its bloomeries never smelt bought inputs. Redfang's collier family stays at its hearth two years with no tree left; why its review keeps it there isn't traced.
