# A family's own wood: make, buy or draw (brief WOOD2, 2026-12-03, rewritten on the owner's redirect)
Status: design only, behind the city meta `wood_reckoning` (default off). Owner, 2026-12-03: "families should be looking at their own supply and needs. then, determine how best they meet their own needs, culture plays a role into it, as does the value of what they can produce compared to what they need to buy/trade for/from others." Related: WIN1 (`WIN1_winter_options.md`), WOOD1 (in `TOOLR_tool_reserve.md`), BOOM1.

## The defect this starts from
`FamilyInitiative.get_waiting_risk(wood)` (family_initiative.gd ~911) is a flat 0 or 0.75. It reads the whole store, `city.resources["wood"]`, woodcutters' own shares included, against `TownFuel.get_need_over(90)`.
- It feeds taking up a trade (`get_work_desire` ~823), side work's "the town is short of wood" (`GuidingWisdom.is_short_of`), occupation review and social standing.
- So a town with cold hearths and 700 wood in woodcutters' hands reads "no risk", and nobody moves. It is the calling trap again: a number that hides who holds the goods.
- Today a family's wood choices see only two things:
  - its own cold, after the fact (`get_cold_hardship`, `COLD_SURVIVAL_WEIGHT` 4.0);
  - a flat cost for side work, `SECONDARY_COST` 1.5, "it would take time from its own work", the same for a skilled farmer as for an idle hand.

## The family's reckoning (monthly, at the side-work choice, `HouseholdEconomy`)
**1. Its gap.**
- Need: its hearth to the end of the coming cold season, from `TownFuel.get_household_need` by season, as `get_reserve_ahead` sums it per family.
- Has: its own wood (`TownLedger.get_share` − `share_fuel_owed`), plus its own cutting meanwhile if its holding is a woodcutter (`get_building_output` × days × (1 − the compact's wood rate)).
- Gap = need − has. A family with no gap reckons no further, and its surplus is what it offers at market, as now (`get_offers`).

**2. Three ways to close it, each priced in food** (the market's currency):
- **Make: gather as side work.**
  - Cost: what that share of its day would have made in its own work, at its kept share and that good's market price: `get_building_output(holding)` × share × (1 − rate) × `TownMarket.get_price(its good)`.
  - Yield: share × the gathering rate × `get_woods_land`. Zero where no woods are within `WOODS_REACH` (it can't).
  - Cost per wood = the first over the second. A family with no holding has a cost of 0: idle time is free. This **replaces** the flat `SECONDARY_COST` for wood only.
- **Buy at market.**
  - Cost per wood: `get_price(wood)`.
  - Possible only up to its food budget (`get_food_budget`) and what others offer (`get_obtainable`). Otherwise it is scored out, with the reason "it has no food to spare to buy wood". This is WOOD1's dead market, made visible per family.
- **Draw from the community's store.**
  - Cost: 0 in food, but uncertain. Expected cover = its share of what the commons can give: community wood beyond the hearths' reserve and the release's hold, over the families who will draw.
  - What isn't covered stays in the gap.

**3. Choice.** Each way is a scored term with its reason, cheaper scoring higher. Culture adds terms (below), and seeded noise comes from `FamilyInitiative.get_noise`. The best way is the family's **plan**, and the rest of its gap goes to the next way.
- **Make:** the gather term in `get_secondary_desire` gets "gathering is cheaper than buying", weighted by the gap.
- **Buy:** its market want for wood becomes the planned units, not today's `get_keep` − share.
- **Draw:** nothing changes; today's draw rules in `TownFuel.burn` and `TownRelease` apply.
- **Taking up woodcutting** (`get_work_desire`) gets the family's own term: "it is short %d wood and could cut its own". It also gets the honest town reading that replaces the defect: the sum of families' gaps no plan closes, against the need. This replaces `get_waiting_risk(wood)`'s whole-store branch under the meta, so every reader of it is fixed.

## Culture (existing values and character, as scored terms)
Values are `HouseholdCharacter.get_strength(household, id)`; axes are `HouseholdCharacter.get_axis`.
- `self_reliant` +, `hands_on` +: make. Reason: "it would rather cut its own".
- `common_stores` +: draw. `private_holdings` −: draw. Reason: "the community's stores are for everyone" / "it keeps to its own".
- `TownRelease.get_stance`: a hoarder draws first (+); a proud family takes a draw penalty, and is humbled when it draws anyway (as now).
- `insular`: buying costs more, because it brings less to market (`get_market_share`). `hagglers`: buying costs less (`get_haggle_weight`). `coin_minded` +: buy.
- `thrifty`: the need is padded by a margin (`get_wood_margin`), so it plans earlier.
- `RISK` axis: a cautious family discounts the draw's expected cover, as `get_cold_hardship`'s temperament does.

Every weight is a constant in `economy_balance.gd`, in the range of the existing side-work weights (0.5-1.5). No flat modifier on output.

## Owner 2026-12-03: planning horizon (WOOD2c, built)
Owner: "families should be capable of planning needs for 1 month, 3 month, 6 months, or a year depending on values. If families stockpile above their planned needs, they should be able to trade, sell, or share."
- **Horizon:** `FamilyWood.get_horizon_months` is 1, 3, 6 or 12 from the net strength of long values (thrifty, cautious, fatalistic, rooted) less short ones (lavish, daring, hopeful, wanderlust); none held plans 3. Table and one-line whys: `EconomyBalance.WOOD_HORIZON_*`.
- **Need, has and keep** all use the horizon: the hearth's need season by season over the horizon's days (the year wraps), less own cutting over the same days. It replaces "to winter's end" and `WOOD_THRIFTY_PAD` (removed: a thrifty family's long horizon is the margin). The community's monthly buy scales a drawer's gap by that family's own horizon.
- **Surplus:** beyond `TownMarket.get_keep` it is offered at market as before. Monthly (`FamilyWood.share_surplus`) a "sharing" family gives 10% of the surplus a point of strength to short kin then neighbours (up to their gap); a "common_stores" family gives the same share to the community's store; "acquisitive" only sells. Recorded in both plan reasons.

## Price: emergent, no town-wide worth
- Families who plan to buy all want at once in autumn, and the existing `TownMarket.hold` price, base × sqrt(demand/supply), rises from that demand.
- The price is set whenever there are offers and wants, even when no one can pay. So families read a real price even in a dead market, and gathering becomes cheaper than buying exactly when wood is short.
- The earlier draft's town "worth" multiplier is **dropped**: the family path carries it.
- **Owner, 2026-12-03 (overrides the cap line this replaces): no price caps or floors in bartering.** Slices 1-2 apply it to wood only, under the meta: `TownMarket.hold` writes wood's price as base x sqrt(demand / supply) with no `MARKET_PRICE_MIN`/`MAX`. With no supply or no demand nothing trades and the last price (the base before there was one) stands, so there is never a division by zero or an infinite price; `WOOD_PRICE_EPSILON` only guards a buyer's division. **The owner's rule is for all bartering; extending it to the other goods is a later slice.** The measure reports months wood's price sits above twice its base, in place of "months at the cap".
- The town-wide reading survives only as the honest "families' unclosed gaps" sum (above). W2's community buying uses it as its want, in place of today's hearth sum.

## What the player sees (Families page and fuel card)
- **Families page**, each family's detail, one line from its saved plan, for example:
  - "Short 40 wood for winter; gathering, since its farm's time is worth less than wood costs at market (2 food a unit)."
  - "Short 40; would buy, but has no food to spare; counts on the community's store."
  - "Has its winter's wood."
- **Fuel card**, one line: "For winter: %d families have their wood, %d gather, %d buy, %d count on the store (short %d in all)." Shown with WIN1's cold-home reasons and the holders line.
- **Market day card:** the wood price line already exists. It adds "(%d families want wood)".

## Saves and determinism
- New `Household` fields (household.gd, **high-risk**; plain values, saved automatically, cleared monthly): `wood_plan: String` ("", "have", "make", "buy", "draw"), `wood_gap: int`, `wood_plan_reason: String`.
- Monthly at a fixed step with seeded noise, so a loaded game plans as the original would have.
- The meta is off by default, and off means no field is written.

## Interaction with W2 and W4
- **W2** buys from what families offer. Families short of wood now offer less and want more, so W2 buys less at a higher price. Its want becomes the unclosed gaps, so it buys for the families who will draw.
- **W4** holds the community's own wood from workshops. Families gathering ahead lower the draw on the store, so W4 likely binds less. It doesn't replace W4.

## Measurement (WOOD2M; fixed before running)
- **Arms:** TM3's sites and starts, 6 years, boom and natural, FIX base, W3 at the owner's state.
  - Off vs on, 48 runs.
  - With W2 + W4 on: off vs on, boom, 24 runs.
  - Paired sign tests.
- **Readings:** plans by kind each autumn month, families gathering, woodcutter families before the first winter; first cold month, cold family-days; wood price, months at the cap, wood traded; woodcutters' cut, winter tools made; food at winter's end; people at years 2, 4 and 6.
- **Targets:** the first cold month comes later, or never, in at least 7 of 12 boom towns; cold family-days lower at p < 0.1; people at year 6 no worse than −5%.
- **Culture check:** self-reliant families make more often, and common-stores families draw more often.
- **Risks to read:** gathering pulls time from food work (watch food at winter's end). In dead markets "buy" stays scored out: report the share of buy plans that couldn't pay.

## Slices (sonnet engineer)
1. **WOOD2a, the reckoning.**
   - New `scripts/domain/family_wood.gd` (`FamilyWood`): gap, the three costs, culture terms, plan, reason, and the unclosed-gaps sum.
   - Household fields.
   - Constants in `economy_balance.gd`.
   - Tests in `tests/family_wood_validation.gd`: with the meta off, TOOLR's and FUEL1's reference towns match field for field; gap and costs on built families; a skilled farmer buys while an idle family gathers; no woods near means no make; no food means no buy; same seed, same plans.
2. **WOOD2b, wiring** (**cross-system, review required**; opus reviewer): `household_economy.gd` `get_secondary_desire` wood branch; `family_initiative.gd` `get_waiting_risk` wood branch and `get_work_desire`'s own-gap term; `town_market.gd` `get_want` for wood and `get_community_wood_want`. These are decision scoring read by many systems, so they change only under the meta.
3. **WOOD2c, UI:** the Families page line, the fuel card line and the market tag. No `main.gd` change.
4. **WOOD2d, harness and measure:** results to `docs/sprint/results/WOOD2_measure.md`.

**Scale:** one O(households) pass a month, per family by nature. In a later grouped town, a group reckons as one family with summed need and its members' mix of values.

## The same shape for other goods (later; not designed here)
Food, tools and clothing already have side work (garden, mending, spinning and weaving), a market price and a community store. Each can take the same reckoning:
- a family's own coming need against its own stock and own output;
- make (side work or a trade, costed by what its own work would have made), buy (price against food budget), or draw (the commons' expected cover);
- culture terms from the same values.
Food is the hardest, because food is also the currency: its "buy" is trading its own goods for food. Wood goes first because its need is seasonal, its make path is simple, and its gap is measured in one good.

## Owner questions (yes/no, with recommendation)
1. **Should a family's make cost be the value of its own work at market price** (opportunity cost), replacing the flat side-work cost for wood? *Recommended: yes.* It is what the redirect asks for, and it makes a skilled family's time dear and an idle family's cheap.
2. **Keep the 2× price cap for V1**, and revisit only if the measure shows wood sitting at the cap? *Recommended: yes.*
3. **Should families keep a larger margin of their own wood when the town is short** (precautionary keeping)? *Recommended: no for V1.* Only through `thrifty`'s margin above. More keeping strands wood when the hearths need it.
