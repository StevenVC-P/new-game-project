# Market Model

How a town's market day sets prices, and what families bring to it and want from it. Owner direction: prices come from supply and demand (under the family market, the demand buyers can pay for), and each family works out its demand from its own current and future needs (2026-12-03, restated 2026-12-12). No price caps or floors in bartering. The player never sets a price; the player's levers change supply and demand (what is built, what the store releases, the compact's rate, what the community buys or sells), and prices carry the consequences.

Under a compact, once a month (`TownMarket.hold`), families barter what they hold beyond their own needs. Food is the medium of payment: a good's price is in food. Goods stay in the one store; only whose they are changes.

## The earlier market (a bare `City`)

- **Price:** a good's worth (`TownCompact.get_value`) × √(demand ÷ supply), held between 0.5× and 2× its worth (`MARKET_PRICE_MIN`, `_MAX`). Wood alone goes uncapped under `wood_reckoning`.
- **What families keep:** fixed rules, the same for every family: 60 days of food, 90 days of winter fuel, twice a holding's upkeep in tools, and what their own sites and workshop wait for.
- **What sets supply:** nothing reads prices. Families choose their work from shortages, hardship and their own needs (`FamilyInitiative`), not from what their goods fetch.

## The family market

**On in every town founded in the game since 2026-12-26** (`City.live_market`, saved; `FamilyMarket.turn_on`, from `WholeWorld`): all the parts below but `community_inputs_paid`, which charges a workshop twice under the shared compact. A bare `City` and a game saved before then keep the earlier market. Each part is still a city meta for comparison runs, and `old_market` keeps a whole-world town on the earlier market, so the two can be measured on the same sites. It opens only under a compact that leaves families shares (`TownMarket.is_on`).

Built in milestones on `feature/family-market`. Each milestone is measured against the default before it is offered as the default.

**M1: families reckon, prices float.** Each family plans over the horizon its values set (1, 3, 6 or 12 months: thrifty and cautious longer, lavish and daring shorter; `FamilyWood.get_horizon_months`, the wood reckoning's horizon used for every good). It keeps back:
- *food:* its eating over the horizon. Harvests come in a season at a time, so what its fields will bring is not counted against it.
- *wood:* its hearth over the horizon, season by season, less its own cutting (`FamilyWood.get_keep`).
- *tools:* its holding's upkeep over the horizon when it keeps the holding up, less what its own toolmaking brings.
- its sites' and workshop's needs, as today.

It offers what it holds beyond its keep, and wants what its keep is short of, as far as its food beyond its own keep pays. Every good's price is worth × √(paying demand ÷ supply) with no cap or floor; only a division by a price is guarded. A trade whose payment rounds to no food doesn't happen.
- *Paying demand* (C1c, 2026-12-13, director's call within C1). A want a buyer's food can't pay for is a want, not demand. At a price p, each buyer's demand is what it would buy, limited by what its food beyond its keep pays at p (the trade's own limit); wood paid for in work counts whole. Paying demand falls as the price rises, so the price is where p = worth × √(paying demand at p ÷ supply), found by bisection (`FamilyMarket.get_paying_price`). When buyers can pay the price every want makes, that is the price, as before. Before this, one spare tool against forty wants no one could pay priced tools at 6.3 times their worth, and families left their work for toolmaking on that price (`docs/market/MARKET_MEASURE.md`, C1b).
- *The price moves only on demand that can pay* (C1d, director's call, 2026-12-13).
  - Supply offered with no paying demand, including no wants at all: the last price stands (the good's worth before any market day priced it). Nothing traded, so nothing is learnt.
  - Paying wants with nothing offered: the price rises by the same rule, against a nominal supply of one.
  - Wants no one can pay for move nothing either way.
- *Why C1d replaced C1c's ending.* Under C1c, supply with no paying demand fell to 0.01 food, and wants with no supply kept the last price. Together they trapped three of the four crash towns: the community's founding tools, offered when no one could pay, fell to 0.01. The toolmaker left, the tools ran out, and 0.01 stood for five years with nothing offered (`docs/market/MARKET_MEASURE.md`, C1c).
- *What stayed stale* (mended 2027-01-01, below): a good offered or wanted only by those who can't pay kept its last price. Under a compact few families hold food of their own, so this can last for years. In marginal_s0, tools stood at 26.46 (5.3 times worth) for five years with no trade while 882 spare tools piled up, and M2 drew 8 families into toolmaking (`docs/market/MARKET_MEASURE.md`, C1d). This is open.

**M2: supply follows price** (meta `market_work`, needs `family_market`). Once the market has priced a good, a family weighing a trade (`FamilyInitiative.get_work_desire`, and so the occupation review) counts what its goods fetch: `MARKET_PRICE_WEIGHT` (2.0) for each doubling over their worth, as much against for each halving. The "others already make it" head counts give way to the price, since they guessed the same thing from how many make it, and they are why toolmakers never rose (TOOLW). Before any market day has priced a good, families judge by who else does the work. Food work keeps its own terms: food is what goods are paid in.

**M3: the player reads the market** (under `family_market`). A card on the Overview, "What the market day said", names each good the last market day found dear (1.5 times its worth or more), cheap (two-thirds or less), or wanted with none offered, with how many families wanted and offered how much ("Tools fetch 2.3 times their worth: 7 families wanted 41, 2 offered 9."). The market day notes these as it reckons (`FamilyMarket.note_good`), so reading the page works nothing out and changes nothing; the notes aren't saved, so a loaded game shows the card from its next market day.

**C1: work's worth** (meta `market_worth`, needs `family_market`; `docs/CITIES_DIRECTION.md`). No family uses up inputs that fetch more at market than its goods are worth (`FamilyMarket.inputs_outworth`, read in `City.apply_input_output_production`). Inputs are valued at their last market price. The output is valued at its market price or its worth, whichever is higher: a glut of the output is M2's to answer, and a good no one offers keeps its last price. It is what kept carvers and sculptors from using up the farms' tools while tools were dear (`docs/market/MARKET_MEASURE.md`, C1).

**C1b: the community's store comes to market** (meta `community_market`, needs `family_market`; `FamilyMarket`, C1b section). Under the shared compact the community holds most of a town's goods (one town: 916 of 1026 tools), and workshops drew them free, so a price set from families' goods alone could say "tools cheap" while the community's tools ran out, or "glut" to the only toolmaker (`docs/market/MARKET_MEASURE.md`, the crash towns).
- *On market day* the community is one more participant, first in id order. It offers each good it holds beyond its keep and wants what its keep is short of, paying and paid in its food beyond the common table's reserve (`TownCommons.get_reserve`). Its offers and wants count in supply and demand like any family's, so the price reads the whole town. Its keep: the player's protected reserve of the good (`get_protected_reserve`, which the release raises) and the materials building sites wait for. It holds back what every open site waits for, but buys only for its own sites, so a family's site isn't wanted twice. Wood it sells keeps the month it supplies (`TownMarket.get_community_wood_target`: the hearths' reserve, a month of the hearths it warms, a month of its toolmakers' wood); with only the hearths' reserve it sold the winter's wood in summer (`docs/market/MARKET_MEASURE.md`, C1b). It buys wood only up to the hearths' reserve: buying the month ahead is W2's, a player setting, and under W2 it buys up to W2's target. Its goods are the families' market goods and the workshops' inputs; not food (the medium), clothing or pottery (the home ladder hands those out).
- *A workshop that draws the community's goods* (after its family's own), under its own meta `community_inputs_paid` (needs `community_market`; off in every arm), buys them at the last market price, paid from its family's food beyond its keep, and draws only what that food pays for. Food moves in whole units: a draw worth less than a unit (two wood at 0.3) is owed and paid as the owing adds up (`Household.inputs_food_owed`, as eating from a share pays), so a cheap input is neither given for nothing nor blocked. What it owes counts against what it can pay at market. The units it bought count as its own inputs, so `TownCompact.deliver_output` returns their worth to it. Pooled towns, workplaces no family works, and towns without the meta draw as before. Kept apart (2026-12-13, director's call under the approved roadmap) because it double-charges under the shared compact, which already takes most of a workshop's output in return for supplying its inputs, and because it locks out a workshop that has made nothing yet: its family holds no food of its own to buy its first inputs with (marginal_s0: the toolmaker made no tool in six years). The worth rule already stops a workshop burning inputs dearer than its goods once the price sees the whole town.
- *The player's levers stay supply and demand:* the reserves and the release set the community's keep. The tool reserve W1 stays a player setting (owner, 2026-12-03); nothing here turns it on.
- *The community's wood options still run after the market* (W2 buys, WIN1b sells and barters), on what the market left: each reads the community's wood as it stands then, and families' wood bought on the day is not wanted again. Under W2 the market keeps at least W2's buying target, so it never sells wood W2 would buy back.
- *The card* names the community among those who offered or wanted ("Tools fetch under their worth: the community and 2 families offered 309, 5 families wanted 41.").
- *Its goods are the town's own* (`FamilyMarket.get_community_goods(city)`): what that town's stores show (`TownLedger.get_shown_goods`, iron under `c3_iron`) and the workshops' inputs, read for each town (save audit, 2026-12-13: a list cached for the first town asked served every town).

**C1e: the community keeps a season ahead** (meta `community_buys`, needs `community_market`; off by default). The community's wood keep for selling is the larger of this month's target and the coming season's (`FamilyMarket.get_community_wood_sell_keep`; `TownMarket.get_community_wood_target(city, season)`), so it doesn't offer in summer the wood its hearths burn in autumn. Without it, balanced_s0's community offered 51 wood in summer (the summer target is 0). Wood fell to 0.3, every family farmed, and the community ran out of wood in autumn (`docs/market/MARKET_MEASURE.md`, premise test). What the community buys is unchanged. C1b already makes it a buyer in C1d's paying-demand price: of its hearths' reserve, its own sites, and the protected reserve, paid from its food beyond the table's reserve. Buying wood a season ahead stays W2's, a player setting (owner, 2026-12-03).

**C1f and C1g: families act on prices** (meta `market_review`, needs `market_work`; off by default; director's calls, 2026-12-14 and 15).
- *A dear good calls families in.* At twice its worth or more, families look at their work again, unless one is already setting up to make it. At most one family changes work a month, as before.
- *A cheap good sends no one away.* A price falls when buyers are poor as much as when there is plenty. Under C1f cheap wood sent a town's last woodcutters off while its store ran out. It still weighs on a family that looks for another reason.
- *Food work holds while food is insecure.* Food has no market price, so a dear good doesn't call a family from it then.
- *A price no one has paid for a season tells nothing.*
- *Buying wood ahead is the player's.* With W2 on, the community bids for winter wood a season early. The town never does so by itself.

Measured on 15 fresh towns: no harm, no firm gain (`docs/market/MARKET_MEASURE.md`, C1g).

**An odd price is forgotten** (part `price_fades`, `FamilyMarket.fade_prices`, 2027-01-01). A price nothing stood behind on a market day goes a quarter (`PRICE_FADES`) of the way back to the good's usual worth, whether it stood too high or too low, with coin or without. Before this the last price stood until both a seller and a buyer came. In world 305, planned by its families, one load of wood in a cold month made wood 9.02, six times its worth; then every home had its own, no one wanted any, and the price stood for five years. C1's worth rule kept three toolmakers from touching up to 2,786 wood the whole time, and the town had no tools.

The check, its marks written before it ran: worlds 544 to 555, none used before, six years each, planned by their families, with the rule and without (`--no=price_fades`).
1. Town-years that end with no tools at all are no more with it than without, and fewer if there are four or more without.
2. Hungry family-days are at most one point in a hundred more.
3. People at the end, all twelve together, are at least 95% of what they are without.

What came of it: **2 and 3 hold, 1 is missed by one.**
1. No tools at all at 2 year-ends with the rule (of 217) and 1 without (of 190). All three are the same town, Westlakeford in world 553, founded in year 5 by three families of a town the player leads. It had no tools on either side; with the rule it dwindled to one family, without it it found four tools in its second year.
2. Hungry family-days 1.28% against 1.03%.
3. People 2,584 against 2,572.

Running out altogether is rare, so twelve worlds can't show whether the rule makes it rarer. It stays on because it mends the town it was traced in and costs nothing that could be measured: Mosswick in world 305, which ended its first year without a tool, ends it with 141 and its sixth with 291. The first six worlds were run before the rule also covered towns that barter. To be measured again with FW8's long runs.

## Not in scope yet

- Clothing and household goods at market as homes' needs (the home ladder hands them out from the community store).
- Debasement and trust in an issuer (`docs/ECONOMY_MODEL.md`, later phases). Coin itself is built for towns on a nation's land: `docs/COINS_AND_NATIONS.md`, with trade between one nation's towns.
- Trade between towns of different nations, or for a town of no nation beyond its visiting trader.
