# Wood's worth rises when it runs short (brief WOOD2, 2026-12-03)
Status: design only, behind the city meta `wood_scarcity_value` (default off). Owner direction 2026-12-03: "when wood is running short, its internal value should jump up." Related: WIN1 (`WIN1_winter_options.md`), WOOD1 (in `TOOLR_tool_reserve.md`), BOOM1.

## What exists (verified)
- **Market price:** `TownMarket.hold` sets the price monthly as base × clamp(sqrt(demand/supply), `MARKET_PRICE_MIN` 0.5, `MARKET_PRICE_MAX` 2.0).
  - It sets one only when there are both offers and wants. Otherwise `get_price` returns the last price, else the base.
  - Under the shared compact the market is often dead: buyers hold no food beyond their 60-day keep (WOOD1).
- **Worth:** `TownCompact.get_value` / `WORKED_VALUE_IN_GRAIN` is fixed. It only divides a chain's output between its input owners and the rate.
- **Families' wood decisions read two different things:**
  - The **cold term** (`FamilyInitiative.get_cold_hardship`) already looks ahead, but over 120 days and only at wood the family can reach. It drives side work (gathering) through `COLD_SURVIVAL_WEIGHT`.
  - **`get_waiting_risk(wood)`** is a flat 0 or 0.75. It reads the whole store, `city.resources["wood"]`, including woodcutters' own shares, against `get_need_over(90)`.
  - `get_waiting_risk` feeds taking up a trade (`get_work_desire`, family_initiative.gd ~823), side work's "town is short" term (`GuidingWisdom.is_short_of`), occupation review, and social standing.
  - **This is the calling trap again:** a town with 700 wood in woodcutters' hands and cold hearths reads "no risk". So no one is drawn to woodcutting, and no one gathers because "the town is short".

## The design: one honest reading, read by three decisions
**The reading.** `WoodScarcity.get_scarcity(city)`, 0 to 1, in a new `scripts/domain/wood_scarcity.gd`, memoised per day like `get_reachable_wood`.
- **What can warm the hearths:** the community's wood plus each family's own wood up to its own hearth's need. This is the fuel holders card's sum (`get_fuel_holders_card`); move it to the domain so both read one function.
- **Coming wood:** the community's part of the wood work's output over the horizon (`get_working_output` × the compact's wood rate). Families' own cutting warms only their own hearths, so it's already in the first figure as they hold it.
- **The need:** `TownFuel.get_need_over(city, FUEL_RISK_DAYS)` (90 days).
- **Scarcity** = clamp(1 − (warm + coming) / need, 0, 1). It is 0 when nothing burns and in pooled towns with plenty. Under pooled, "warm" is the whole store, since all of it can warm.
- It is a pure function of the day's state, with no noise and no saved field.

**Wood's worth.** worth = base × (1 + `WOOD_SCARCITY_WORTH` × scarcity), with `WOOD_SCARCITY_WORTH` = 2.0 in `economy_balance.gd`. So it reaches 3 × base at no wood for the coming season. Historically, firewood prices in hard winters roughly doubled or trebled; the historian can ground this before the measure.
- No flat modifier anywhere: the worth only changes what families weigh and what the market pays.

**Readers (the smallest set that moves the town ahead of the cold):**
1. **Taking up and keeping work.** `get_waiting_risk(wood)` under the meta returns 0.75 × scarcity / 0.5, capped at 0.75, so half-short is full risk, instead of the whole-store 0/0.75. The same value reaches:
   - the woodcutter trade's waiting term;
   - side work's "town is short of wood" (`is_short_of`), so families gather before their own hearth is cold;
   - occupation review: a family may leave a trade the town no longer needs as much as wood.
   The decisions keep their scored terms, reasons and seeded noise (`FamilyInitiative.get_noise`). Only the input is honest. Reason text: "firewood is scarce in town (worth %.1f food)".
2. **Market price.** Under the meta, wood's price is worth × clamp(sqrt(demand/supply), MIN, MAX). The cap then scales with worth (owner question 2). With no trade, `get_price` returns the worth, not the last price. That price is what `community_buys_wood` (W2) pays and what `get_obtainable` counts.
3. **Nothing else for V1.** These stay out:
   - the families' keeps: precautionary hoarding would strand more wood (owner question 1);
   - the compact's division (owner question 3);
   - the hearth itself.

**Why this and not more:** reader 1 makes the town respond ahead of the cold through choices families already make (gathering and woodcutting). Reader 2 makes the worth real where goods change hands. Hardship stays: scarcity doesn't add wood, it only redirects effort. A town can still misread a winter, because gathering takes woods near home (`WOODS_REACH`).

## What the player sees (on the fuel card; both variants)
- One line, shown when scarcity > 0: "Firewood is scarce: worth %.1f food a unit (usually %.1f). The hearths need about %d this season; %d can warm them and %d more is coming."
- One line on how the town is answering: "%d families gather wood this month; %d cut it as their trade (%+d since last season)."
- The Market day card's wood price line already shows the price. It adds "(scarce)" when the worth is above base.
- WIN1's cold-home reasons (no woods within reach, other side work, store short) stay as written, and this line sits beside them.
- **Why a line fails:** if worth is high but gathering families stay few, the cold-home reasons say why (no woods near, or other work pulled harder).

## Interaction with W2 and W4
- **W2 (community buys wood):**
  - Pro: a higher price draws more of families' spare wood into the store.
  - Con: the community spends food faster.
  - Risk: woodcutters paid more food may work less (`HouseholdEffort`, working to need; WOOD1's balanced_1).
  - The measure must read woodcutters' cut with W2 on, under both worths.
- **W4 (bank wood for winter):** this reading may make it less needed, because families gather and take up woodcutting in autumn instead of the workshops going without. It doesn't replace W4: W4 holds the community's own wood back from workshops, and scarcity doesn't.
- **W1:** no interaction.

## Measurement (WOOD2M; fixed before running)
- **Arms:** TM3's sites and starts, 6 years, boom and natural, FIX base, W3 at its owner state.
  - Off vs on (W-options off), 48 runs.
  - With W2 + W4 on: off vs on, boom only, 24 runs.
  - Paired sign tests.
- **Readings:**
  - scarcity and worth by month;
  - families gathering, and woodcutter families, in autumn;
  - first cold month (WIN1's signal day);
  - cold family-days;
  - market wood traded and price;
  - community food at winter's end;
  - woodcutters' cut a season;
  - winter tools made;
  - people at years 2, 4 and 6.
- **Targets:**
  - The first cold month comes later, or not at all, in at least 7 of 12 boom towns.
  - Cold family-days are lower, at p < 0.1.
  - People at year 6 are no worse than −5% (sum and median).
- **W2/W4 question:** does on vs off shrink the gain W2 + W4 give? Compare (on+W − on) with (off+W − off).
- **The risk to read:** in market-dead towns, wood traded should stay about 0 under the meta. If so, report that the price reader does nothing there and that reader 1 does all the work.

## Slices (sonnet engineer)
1. **WOOD2a, domain:**
   - `wood_scarcity.gd` (the reading, worth, memo); the holders sum moved out of `overview_page.gd` into it;
   - `family_initiative.gd` `get_waiting_risk` wood branch, under the meta;
   - `town_market.gd` price and `get_price` for wood, under the meta;
   - constants in `economy_balance.gd`.
   - Tests in `tests/wood_scarcity_validation.gd`:
     - meta off: TOOLR's and FUEL1's reference towns match field for field;
     - scarcity is 0 with a full store and rises as the coming need passes what can warm;
     - woodcutters' private stock doesn't lower scarcity;
     - the same seed gives identical runs.
2. **WOOD2b, UI:** the fuel card lines and the "(scarce)" market tag. No `main.gd` change: no new action.
3. **WOOD2c, harness and measure:** the readings above in `growth_pressure_check.gd`, then the runs (results in `docs/sprint/results/WOOD2_measure.md`).

**Scale:** one O(households) pass a day, memoised, and nothing per family is saved.

## Owner questions (yes/no, with recommendation)
1. **Should families keep more of their own wood when it is scarce** (precautionary hoarding)? *Recommended: no for V1.* It is plausible, but it strands more wood exactly when hearths need it. Measure V1 first, then consider it as a culture-driven stance (`TownRelease`).
2. **May the scarce price rise above today's 2× cap**, up to worth × 2, so up to 6× base? *Recommended: yes.* A cap that doesn't move with scarcity flattens the very jump asked for, and it only bites where buyers can pay.
3. **Should scarcity change the compact's division** (wood's worth in a toolmaker's output)? *Recommended: no.* It shifts who owns tools rather than how much wood is found, and it touches every chain.
