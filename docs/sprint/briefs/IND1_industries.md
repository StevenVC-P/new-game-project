# Industries wave 1: crafts that grow out of household needs (brief IND1, 2026-11-27)
Status: proposed

Two milestones. **IND1a, cloth:** wool is spun and woven before anyone wears it, at home as side work or as a weaver's trade. It also counts the soft needs honestly. **IND1b, pottery:** clay and wood make pots. Homes use them as household goods, and the store keeps food in them. Each sits behind its own city meta, with the default unchanged. Leather, smoking, milling, flax and charcoal are each assessed and placed later, with reasons.

## The problem

- **Clothing has no craft.** `PRODUCTION["herder"]` makes `wool`, and `GOOD_TO_NEED_BUCKETS["wool"] = [clothing]`. So raw wool is worn as it comes (`economy_balance.gd:348`, "Wool is spun and worn at home"). The `clothing` good exists in `city.resources` and `TownLedger.SHOWN_GOODS`, but nothing makes it.
- **Household goods come only from carvers, sculptors and tileworks.** The carver eats a tool for every item (audit §5: 2 tools a day at full rate, against 1 made per toolmaker).
- **Clay exists but serves only bricks.** `TownDeposits` puts clay on open ground by water.
- **Nothing makes food keep** except the storehouse roof (`STOREHOUSE_SPOIL_FACTOR`). Fish, game and meat lose half in 115 days (`FOOD_SPOIL_PER_DAY` 0.006).
- **Finding: the soft needs are counted lumpily, and that hides every clothing chain.**
  - A town's daily demand is `max(1, ceil(people/90))` garments (`City.get_clothing_need_demand`). A day that meets it reaches every home (`HomeLadder.get_supplied`), and a home keeps the good for 30 days (`LADDER_SOFT_GOODS_KEEP_DAYS`).
  - So one garment every 30 days clothes a whole town of up to 90 people. Yet the store gives one away every day it holds one, so wool never piles up.
  - Household goods work the same way (`ceil(homes/30)`).
  - Under this rule no craft can be "viable at one scale and not another": side work that yields a garment a month already clothes a hamlet. IND1a fixes the count behind its own meta (below).

## The player's decision

Families take up the crafts themselves: each craft has a hand-work stage in `BuildingTiers.TIER0_TO_TIER1`, so it enters `FamilyInitiative.get_occupations` with no decision code of its own. The player shapes the conditions.

| Decision | Chain | How often | The right answer depends on |
|---|---|---|---|
| Take the trader's wool lots (`TownTrade`; wool is already in `TRADER_OFFERS`) | cloth | each summer and autumn visit (every 20–45 days in season) | whether there is pasture, how many families weave, and what the food or wood given costs |
| Keep pasture or till it (fields, woods marked, `TownFarmland`) | cloth | when land is planned | wool against grain; the manure the fold gives the fields (S14) |
| Ask for clothing or household goods (`FocusedAppeal`; the council's priority) | both | each council (seasonal) | which rung the homes are slipping from (`HomeLadder.get_needs`) |
| Build a potter's kiln as common work, and on which clay | pottery | once or twice a town; again when a deposit is worked out | the same clay feeds bricks; the kiln burns wood the hearths need in winter |
| Back a family's work petition for a craft (`TownPetitions`, existing) | both | as petitions come | the calling trap: the card shows what leaving its work would cost |

On their own, families:
- choose to weave or pot as their trade, or to spin and weave at home in winter;
- wear their own cloth first;
- leave the jars the store needs before pots go to homes.

Each answer acts through an existing system. The craft creates no new card and no new screen. The ladder's answer texts change (`HomeLadder.ANSWERS`), and the new goods show in the treasury (`TownLedger.SHOWN_GOODS`). Those two are all the new UI.

## How it works

### IND1a: cloth (meta `ind1_cloth`), with honest soft needs (meta `ind1_needs`)

1. **New trade, weaver.** The hand-work stage `hand_loom` ("Hand Loom": spindle and warp-weighted loom by the home) upgrades to `weaver` ("Weaver's Shed": spinning wheel and treadle loom).
   - `PRODUCTION["weaver"] = {"output": "clothing", "inputs": {"wool": WEAVER_WOOL_PER_CLOTHING}}`.
   - The hand loom makes a third of that (`TIER0_OUTPUT_FRACTION`) and needs no tools. The shed takes tool upkeep at the default interval.
   - It needs no land and no deposit (`TownLand.get_reach_kind` returns "").
   - Callings: `"weaver": ["loom"]` in `CultureEffects.BUILDING_CALLINGS`. "Of the Loom" exists and today draws families only to the herder, which keeps its callings.
   - Yarn is not a separate good: spinning is folded into the weaver's rate. A separate good would add hauling and no decision.
2. **Wool is not worn raw.** Under the meta, `wool` drops out of the goods that *meet* the clothing need (`City.consume_need_bucket` and `get_available_need_bucket_amount` skip it). It still counts as the raw stuff of clothing in `FamilyInitiative.get_unmet_need`, so the herder's "the town goes without clothing" reason stays true. Add a map `EconomyBalance.WORKED_BEFORE_USE = {"wool": "clothing"}` that both readers consult. Off: unchanged.
3. **Spinning and weaving at home, as side work.**
   - Add the activity `"clothing"` to `HouseholdEconomy.SECONDARY_WORK`, practising `"weaver"` at the hand-loom rate. It is listed only under the meta.
   - It needs wool the family can reach (own share, then the community's: `TownLedger`). It takes one wool for each garment, as the workshop does (`City.apply_input_output_production`, so ownership and the compact hold).
   - Its cloth is the family's own under a compact.
   - Terms in `get_secondary_desire`, beside the existing ones (cost, thrift, self-reliance, knows how, trust):
     - +`OWN_NEED_WEIGHT` "its home lacks clothing" (`HomeLadder.get_missing` has `CLOTHING`);
     - +`TOWN_SHORT_WEIGHT` "the town is short of clothing";
     - by season: +1.0 "winter is the time for spinning", −0.5 "the harvest needs it" in autumn.
   - Practice teaches weaving (`learn`). That is how a trade grows out of household knowledge: `KNOWN_WORK_WEIGHT` in `get_work_desire` then draws a practised family to the weaver's trade.
4. **Wear your own first.** In `HomeLadder.record_day` (an existing loop), a home whose family holds clothing of its own counts as supplied and uses one unit when its 30 days lapse. The town's soft need then shares out the rest. Side-work cloth clothes its makers before anyone else.
5. **A new term for any trade that works an input,** in the default branch of `get_work_desire`, under the meta, for the new trades only:
   - −`INPUT_SHORT_WEIGHT` × (1 − coverage) "there is no wool to weave".
   - Coverage is the reachable input (own, community, `TownMarket.get_obtainable`, and what working folds will make over `SHORTAGE_HORIZON_DAYS`) against the trade's use over that horizon.
   - The weaver also gets +`OWN_DEMAND_WEIGHT` "its own home lacks clothing", in the pattern of `means_to_build_with` ("how new industries start").
   - Demand for wool then follows from the weaver's use with no new code: `get_use` already counts workshop inputs. So `get_shortage("wool")` pulls a family to herding once someone weaves and no one herds.
6. **Honest soft needs** (`ind1_needs`, applies to clothing and household goods).
   - The town's daily draw is fractional: people/`CLOTHING_DAYS_PER_PERSON` garments, and homes/`LADDER_GOODS_DAYS_PER_HOME` goods. The remainder carries from day to day, as buildings carry their output.
   - The share of homes reached is the share of the last `LADDER_SOFT_GOODS_KEEP_DAYS` of draw that was met: a trailing window on `City.soft_need_results`. Best-off first, as now.
   - A town of 24 now draws 0.27 garments a day, not one a month.

### IND1b: pottery (meta `ind1_pottery`; runs with `ind1_needs`)

1. **New trade, potter.** The hand-work stage `firing_pit` ("Firing Pit": coiled pots fired in an open pit) upgrades to `potter` ("Potter's Kiln": a wheel and an updraft kiln).
   - `PRODUCTION["potter"] = {"output": "pottery", "inputs": {"wood": POTTER_WOOD_PER_POT}}`. It stands on clay and works it out as the brickworks does (`TownDeposits.DEPOSIT_OF["potter"] = CLAY`, one deposit unit a pot).
   - The firing pit stands on clay like `clay_pit`. Reach kind `"clay"` (`LAND_REASONS` already has it), and the deposit trades' food-insecurity term applies unchanged.
   - Callings: `"potter": ["deep_earth", "hearth"]`.
   - Proficiency: `RELATED` gets `"potter": ["brickworks"]` and the reverse.
2. **Pots are household goods.** `GOOD_TO_NEED_BUCKETS["pottery"] = [household_goods]`, listed after carved goods. A home is furnished by pots or carvings alike.
3. **Jars keep food.** Each pot in the store holds `JAR_FOOD_KEPT` food. Food kept in jars spoils at `JAR_SPOIL_FACTOR` of the open rate.
   - In `TownFood.get_kept_factor`, food under storehouse roofs counts first (0.4), then jars cover what is left (0.5). They don't stack.
   - Jars in store break at `JAR_BREAK_PER_YEAR`, through `TownLedger.lose`.
4. **The store keeps its jars.** The household-goods draw takes pots only beyond the jars the store's uncovered food fills (`TownFood.get_jars_wanted`). This is the pattern of `TownFuel.get_reserve`, which keeps the hearths' wood from workshops. It is a rule, not a lever, for now (Owner calls, 3).
5. **The potter's terms** are the default-branch terms (no one makes it, homes go without goods, others already make it, no use, deposit land, food insecurity). The pottery input term and own-home demand are added under the meta, as for the weaver.

## The chains considered, and the dependency map

Viability: the town's need under honest counting, against a full workplace's output, with two adults. Tier 0 is a third of tier 1. Side work is 10–30% of a day at the tier-0 rate.

| Chain | Inputs → output | Serves | Geography | Side work / trade, by scale | Wave |
|---|---|---|---|---|---|
| **Cloth** | wool → clothing (1:1) | clothing (rung 2) | pasture (fold), or traders' wool | Side work at 20% (0.067 a day) clothes the family's 4 (0.044 a day) and more. A hand loom as a trade clothes about 30 people (7 homes); a weaver's shed about 90 (22 homes). So: side work in a camp, a hand-loom family in a hamlet, a shed from about 15–20 homes. | **IND1a** |
| **Pottery** | clay (deposit) + wood → pottery | household goods (rung 2); jars against spoilage | clay by rivers and lakes | A firing pit (0.67 a day) furnishes about 20 homes, or holds 10 jars' worth a day. A kiln (2 a day) about 60 homes. Not side work: it needs the deposit and a firing. | **IND1b** |
| Leather | hides (by-product: game catches, culled heads) + bark (by-product of felling) → leather | clothing (shoes, jerkins), goods; later harness (S14 draft) and bellows (S15) | woods or a fold, and water for the pits | Tanning takes months, so it holds a stock in process. A trade from a village. | IND2: needs by-product plumbing in `TownLand` and `TownWoodland`; most of its demand arrives with Track D |
| Smoking and curing | fish, game, meat + wood → cured food (a slow-spoiling kind) | food through winter | water or woods | Smoking racks as side work; a smokehouse as common work | IND2: highest balance risk (survival in fish and game towns); real keeping needs salt, a trade good the town lacks (a reason for IND2 to touch `TownTrade`) |
| Flax and linen | a field crop on wet fertile land → fibre → clothing | clothing | fertile land by water; competes with grain | Side work (retting, scutching, spinning) | IND2, after IND1a shows whether clothing binds |
| Milling | grain → flour | food, and labour saved | a stream for a mill | Quern grinding at home is a large hidden labour cost | Later: the game has no grinding cost to save. Adding the quern's labour first would be a new hardship in every town. Revisit when food kinds become processing chains. |
| Charcoal | wood → charcoal (about 4–7 : 1 by weight) | smelting | woods | A charcoal burner's trade | S15 iron brief: no consumer before iron, and inventing demand is ruled out |

**How the chains interlock** (IND1 in capitals; existing systems in lower case):

```
 pasture ─ herder ──wool──▶ HAND LOOM / WEAVER ──clothing──▶ home ladder (rung 2)
    │        │ (manure)           ▲  (side work: spinning at home teaches weaving)
    │        └──▶ farm soil       └── trader's wool lots (TownTrade): a town without pasture can buy
    └─ competes with fields for open land

 clay by water ──┬──▶ brickworks ──bricks──▶ homes, tileworks          (the same deposit)
                 └──▶ FIRING PIT / POTTER ──pottery──┬──▶ household goods (rung 2) ◀── carver (eats tools)
 woods ─ woodcutter ──wood──┘   (kiln fuel vs the    └──▶ JARS in the store ──▶ less spoilage (TownFood)
                                 hearths' winter reserve)                       ◀── fisher, hunter, herder cull
 toolmaker ──tools──▶ upkeep of the weaver's shed and the potter's kiln
 [IND2] hunter, herder cull ─hides─┐  woodcutter ─bark─┐ ─▶ tanner ─leather─▶ clothing, goods; harness, bellows
 [S15]  woodcutter ─▶ charcoal ─▶ iron
```

Every new trade needs another's output: the weaver needs the herder's wool, and the potter needs the woodcutter's wood. Each also creates demand for another: the weaver for herding, pottery for felling and for clay land. Pottery competes with bricks for clay and with hearths for wood. Jars make fishing and hunting towns' food keep.

## Systems it touches

- **`economy_balance.gd`.**
  - `PRODUCTION` entries for the weaver and potter.
  - `BUILD_COSTS` and `BUILD_WORK_DAYS`: hand loom and firing pit free, 2 and 3 days; shed 6 wood and 1 tool; kiln 8 wood and 1 tool.
  - `WORKED_VALUE_IN_GRAIN`: clothing 5.0 (wool 3 plus the work), pottery 3.0 (wood 1.5 plus the work), so the compact shares only the added worth.
  - `WORKED_BEFORE_USE`, and every rate below.
  - Not `VALUE_IN_GRAIN`: as its comment says, that would change bandits' temptation.
  - Traders' lists are unchanged.
- **`building_tiers.gd`:** the two hand-work stages and their display names. **`building.gd`:** the type constants. **`town_deposits.gd`:** `DEPOSIT_OF["potter"]`.
- **Placement and drawing:** `building_placement.gd`, `build_menu_helper.gd` and `building_visuals.gd`, following the brickworks and clay pit.
- **The default stays unchanged.** `FamilyInitiative.get_occupations` lists the new trades only under their metas, like `occupations_left_out` in reverse. `TIER0_TO_TIER1` alone would put them on every town's list.
- **`goods_need_bucket_helper.gd`:** pottery's mapping, and `CURRENT_GOOD_IDS`.
- **`city.gd`:**
  - the bucket readers skip `WORKED_BEFORE_USE` goods under `ind1_cloth`;
  - the fractional draw and trailing window under `ind1_needs` (new saved fields: the carried remainders and the window; add them to `GameState` if they are object-valued).
- **`home_ladder.gd`:**
  - own clothing first, inside `record_day`;
  - `ANSWERS` for clothing ("Cloth: a hand loom or weaver's shed, with wool from a fold or a trader") and for goods ("a carver, or a potter on clay").
- **`household_economy.gd`:** the `"clothing"` activity, its input, its terms, and `TRADES`/`RELATED`.
- **`family_initiative.gd`:** the input-coverage and own-home terms.
- **`town_food.gd`:** jars in `get_kept_factor`, `get_jars_wanted`, and breakage.
- **`culture_effects.gd`:** callings. **`town_demographics.gd`:** labour groups ("crafts").
- **Goods** go through `TownLedger` and `city.resources` only.
- **Decision weights** sit beside their terms, as the files already do. Economy numbers go in `economy_balance.gd`.

**New rates** (in `economy_balance.gd`):

| Rate | Value |
|---|---|
| `WEAVER_CLOTHING_PER_DAY` | 1.0 |
| `WEAVER_WOOL_PER_CLOTHING` | 1 |
| `POTTER_POTTERY_PER_DAY` | 2.0 (the workshop convention, `EXPANDED_GOODS_PER_DAY`) |
| `POTTER_WOOD_PER_POT` | 1 (as for a brick; inputs are whole units) |
| `JAR_FOOD_KEPT` | 15 |
| `JAR_SPOIL_FACTOR` | 0.5 |
| `JAR_BREAK_PER_YEAR` | 0.25 |
| `INPUT_SHORT_WEIGHT` | 2.0 |

## Scale

- **Per family:**
  - The monthly secondary-work choice gains one candidate, in the existing loop: about +25% of `decide_time` per family a month.
  - The daily `produce_secondary` and `record_day` stay in their existing loops.
  - The weekly work choice gains two occupations (+2 of about 9 `get_work_desire` calls). The potter's `choose_site` searches clay as the brickworks does already.
- **Per town:** the trailing windows (O(1) a day), jars wanted (O(food kinds)), and breakage (O(1)).
- **New loops: none.** The count of direct household loops stays at today's (MASTER_ROADMAP rule).
- **Cost:** about 20, 200 and 2,000 households cost about +2%, +3% and +4% of a day's tick. That is a guess, to be measured with the `day_ms` the divergence check already records.
- **Aggregation (Phase 4, not built here):** side-work clothing is a share of a group's labour and wool. Weaving and pottery are a labour group's livelihood. Nothing assumes one record is one family. Own-first wear reads a holder's share, not a person.

## Grounding

- **Labour.**
  - A Greek chlamys spun and woven on a warp-weighted loom took a team of three about three to four weeks, some 60–80 person-days for a large cloak ([EXARC Journal](https://exarc.net/ark:/88735/10611_)).
  - Preparing 170 g of wool, about 6% of one fleece, took two people about 6 hours ([KU Centre for Textile Research, Technical Report 1](https://ctr.hum.ku.dk/research-programmes-and-projects/previous-programmes-and-projects/tools/technical_report_1_experimental_archaeology.pdf)).
  - The game's hand loom makes a garment unit (a quarter of a person's year of clothing) in 3 family-days, about 60 working hours. That is about 240 hours a person a year: the same order as a major garment every few years plus small items.
  - The treadle loom (Europe from the 11th century) and the spinning wheel (13th century) are commonly put at two to three times the older tools' output. The game's tier ratio of 3 is within that.
- **Wool per garment.**
  - Medieval English fleeces are usually cited at about 0.7 kg, from Stephenson 1988, "Wool yields in the medieval economy", *EcHR* 41(3) ([citation](https://ideas.repec.org/a/bla/ehsrev/v67y2014i1p25-47.html)). The KU figure implies a heavier fleece, about 2.8 kg.
  - A full fold of 40 head makes 360 wool units a year, so a unit is about 80–300 g. That makes the game's wool about 2–4 times generous per garment. **Game convention:** it is kept so that one fold still clothes the town it clothes today. Revisit with flocks, not here.
- **Pots.**
  - Wheel-throwing and kilns raise output several-fold over coiling and pit firing, consistent with the tier ratio. The rate of 2 a day is the project's workshop convention.
  - Larger vessels last longer in use than small ones: storage jars last years, cooking pots less (Longacre 1985 and the Kalinga project, [summary](https://en.wikipedia.org/wiki/Kalinga_Ethnoarchaeological_Project); Shott). `JAR_BREAK_PER_YEAR` 0.25 is a jar lasting about four years.
  - `JAR_SPOIL_FACTOR` 0.5 sits between open storage and the storehouse's 0.4 (judged, before any comparison). Sealed jars keep damp and vermin from dried and smoked food; a raised, roofed store does more.
- **Adoption.** Spinning and weaving were household work almost everywhere before they were a trade, and pottery was hand-built before it was thrown. So each chain starts as hand work and side work, and the proper workshop is adopted by practice (proficiency), not unlocked.

## First milestone: IND1a

The work:
- metas `ind1_needs` and `ind1_cloth`, both default off (`city.has_meta`, as every comparison switch);
- the hand loom and weaver's shed, with wool not worn raw, the side-work activity, own-first wear, and the two new terms;
- the honest soft-need count;
- the ladder's answer text, and `clothing` in the treasury (already in `SHOWN_GOODS`).

**Gate:** with both metas off, the matched baseline's `TOWN` lines and fingerprints are identical to the pre-change build.

**IND1b:** the `ind1_pottery` meta, the firing pit and potter's kiln, pottery as household goods, jars, their reserve and breakage. Measured on top of IND1a's arms.

## Measures

**Runs:** `tests/sim/divergence_check.gd`, the five environments, 12 starts, 6 years. Families lead (the default). Players `none` and `wise`, with the same seeds in every arm.

**Arms:**

| Arm | Metas |
|---|---|
| A | off |
| B | `ind1_needs` |
| C | `ind1_needs,ind1_cloth` |
| D | C plus `ind1_pottery` |

**Add to the TOWN line:**
- rung counts (`HomeLadder.count_rungs`);
- the trailing clothed and furnished shares;
- clothing made by source (shed, hand loom, side work);
- wool used and pottery made;
- jars held, `food_spoiled`, bricks made;
- family-days by trade, including side work.

Targets, fixed before the runs:

| # | Compare | Target |
|---|---|---|
| 1 | A against the pre-change build | identical lines and fingerprints (hard gate); `--repeat` deterministic in C and D |
| 2 | B against A | reported only, as an owner input: the drop in clothed and prosperous homes from honest counting, by town size |
| 3 | C against B | clothing made by year 3 in at least 70% of surviving towns with a working fold or a bought wool lot |
| 4 | C against B | by year 6, clothed share and prosperous homes at least 0.8 of B's, in the pasture environments (balanced, rocky_highland) |
| 5 | C | family-days on clothing (shed, hand loom and side work) between 5% and 20% of all family-days at year 6. Under 3% is nothing happening; over 25% is too costly. |
| 6 | C | scale: towns of 15 or more households have a hand-loom or shed weaver in at least 50%; towns of 8 or fewer get at least 60% of their clothing from side work |
| 7 | C | divergence: the clothed share differs across environments by at least 0.15 (highest minus lowest mean) |
| 8 | C against B | survival: people at year 6 at least B − 5%; short days and hardship deaths no more than B + 10% |
| 9 | C, D | the wise player's lead over none (people, prosperous homes) at least as large as in B |
| 10 | D against C, towns on clay | a firing pit or kiln worked in at least 50% by year 6; furnished share up by at least 0.1; `food_spoiled` down at least 15% |
| 11 | D against C | `tools_out_days` no worse; `fuel_short_days` no more than +10%; bricks made in clay towns reported (the clay competition) |
| 12 | C, D | `day_ms` at most +5%; zero invariant violations (`economy_invariants.gd` picks up the new goods from `PRODUCTION`) |

**Rules tests** (one per chain, extending `SceneTree` like the rest):
- **`tests/industries_cloth_validation.gd`:**
  - off: wool clothes and no weaver is offered;
  - on: raw wool clothes no one; a shed with wool makes 1 a day and uses 1 wool; with no wool it makes nothing; the hand loom makes a third;
  - side work is possible only with wool in reach, uses it, and credits the family's own share under a compact;
  - own-first wear;
  - honest count: a town of 24 draws 0.27 a day, and homes are reached by the trailing share;
  - the weaver's "no wool to weave" and "its own home lacks clothing" terms appear;
  - save and load midway play on identically.
- **`tests/industries_pottery_validation.gd`:**
  - pit and kiln only on clay; each pot takes a deposit unit and a wood; a worked-out kiln frees its family;
  - the goods draw leaves the jars the store's food needs;
  - spoilage with jars against without; breakage at the rate;
  - off: no potter, and pottery in no bucket.

## Owner calls

1. **Wool must be worked before it is worn** (it changes what meets a ladder need). Options: (a) make it default after the measures pass; (b) keep raw wool as a poorer substitute. *Recommend (a)*: the comment in `economy_balance.gd` already says wool is spun at home, and this makes that labour real.
2. **Honest soft-need counting** (`ind1_needs`). It makes clothing and household goods about 8 times harder for small towns than today's one-a-month, and it bears on keeping the ladder where families lead (decisions 7 and 11). Options: (a) default with IND1a; (b) keep the lumpy rule; (c) honest counting with a longer keep. *Recommend (a)*: without it no craft's viability depends on scale, and B against A shows the cost before anything is decided.
3. **Jars before homes:** an automatic store rule now, or a council lever ("pots for the store or for homes"). *Recommend the rule now*, as the hearths' wood is kept, and a lever only if a playtest asks for it.

No settled decision changes. HANDOFF's "stone and craft workshops are player-built only" is a state of play, not a decision; the new crafts have hand-work stages by the mission's intent. Grouped families (Phase 4) and iron (S15) are untouched.

## Risks and the cheapest check

- **Riskiest assumption: families take up weaving.** Comfort trades pull weakly (`COMFORT_NONE_WEIGHT` 0.5, `COMFORT_UNMET_WEIGHT` 1.0), and the weaver also depends on wool.
  - **Cheapest check:** before building, read the baseline's `trades` and `short_by_trade` in an existing or new A run (`--starts=4`) for how often herding is taken up today. Herding is the same kind of comfort trade.
  - If folds are worked in under about 30% of towns, IND1a should rely on side work (own need, winter) and the traders' wool, and should not expect sheds below village size.
- **The honest count may push prosperity out of small towns' reach.** Arm B isolates that before the chain is judged.
- **Fragility, which is real and kept:**
  - one fold or one weaver can carry a town's clothing; side work spread over many homes is the reserve;
  - a clay deposit works out (400 units a tile, shared with bricks), and then jars break and spoilage returns, telegraphed by the jar count;
  - nothing rescues either.

**Dropped from earlier planning:**
- From `GOODS_AND_PRODUCTION_EXPANSION_MODEL.md`:
  - wheat to bread: food kinds (S10) already split grain from fish, and bread adds a step with no decision;
  - planks: no building needs them distinctly, so they belong to S17 wood species;
  - a separate clay good: workshops draw the deposit underfoot;
  - yarn as a good.
- **Kept from the same model:** "demand comes from families and homes", "not every town gets every chain", and the weaver and tailor as one trade.
- **Answered from `RESOURCE_AND_PRODUCTION_AUDIT.md`:** "clothing has no producer" and "wool is shallow".
