# Market Model

How a town's market day sets prices, and what families bring to it and want from it. Owner direction: prices come from supply and demand, and each family works out its demand from its own current and future needs (2026-12-03, restated 2026-12-12). No price caps or floors in bartering. The player never sets a price; the player's levers change supply and demand (what is built, what the store releases, the compact's rate, what the community buys or sells), and prices carry the consequences.

Under a compact, once a month (`TownMarket.hold`), families barter what they hold beyond their own needs. Food is the medium of payment: a good's price is in food. Goods stay in the one store; only whose they are changes.

## Today's market (the default)

- **Price:** a good's worth (`TownCompact.get_value`) × √(demand ÷ supply), held between 0.5× and 2× its worth (`MARKET_PRICE_MIN`, `_MAX`). Wood alone goes uncapped under `wood_reckoning`.
- **What families keep:** fixed rules, the same for every family: 60 days of food, 90 days of winter fuel, twice a holding's upkeep in tools, and what their own sites and workshop wait for.
- **What sets supply:** nothing reads prices. Families choose their work from shortages, hardship and their own needs (`FamilyInitiative`), not from what their goods fetch.

## The family market (`family_market`, off by default)

Built in milestones on `feature/family-market`. Each milestone is measured against the default before it is offered as the default.

**M1: families reckon, prices float.** Each family plans over the horizon its values set (1, 3, 6 or 12 months: thrifty and cautious longer, lavish and daring shorter; `FamilyWood.get_horizon_months`, the wood reckoning's horizon used for every good). It keeps back:
- *food:* its eating over the horizon. Harvests come in a season at a time, so what its fields will bring is not counted against it.
- *wood:* its hearth over the horizon, season by season, less its own cutting (`FamilyWood.get_keep`).
- *tools:* its holding's upkeep over the horizon when it keeps the holding up, less what its own toolmaking brings.
- its sites' and workshop's needs, as today.

It offers what it holds beyond its keep, and wants what its keep is short of, as far as its food beyond its own keep pays. Every good's price is worth × √(demand ÷ supply) with no cap or floor; only a division by a price is guarded. A trade whose payment rounds to no food doesn't happen.

**M2: supply follows price** (next). A family weighing its work counts what that work's goods fetch at market against their worth, so a dear good draws hands to it and a cheap one lets them go.

**M3: the player reads the market** (after M2). The Overview says which goods are dear or cheap and why, in families' terms ("wood is dear: 9 homes plan short for winter").

## Not in scope yet

- Clothing and household goods at market as homes' needs (the home ladder hands them out from the community store).
- Coin, debasement and trust in an issuer (`docs/ECONOMY_MODEL.md`, later phases).
- Trade between towns.
