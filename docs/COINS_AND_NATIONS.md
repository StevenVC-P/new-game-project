# Coins And Nations

Owner, 2026-12-23. Built in two steps: coins inside a nation's town, then trade between towns of one nation. Where this differs from `docs/ECONOMY_MODEL.md` and `docs/GAME_VISION.md`, it is the first, simpler version of them, not a reversal: no debasement, no trust in the issuer, no mint for the player yet.

## The owner's rules

- A nation could mint any number of coins of any metals. For now each has **one coin of one metal**.
- A coin's value is **driven by supply and demand, like any product**.
- A town **uses the coin of the nation that holds its region**.
- For this testing the player may found inside a nation's borders. The town belongs to that nation. The player sets **the town's policies, never the nation's**.
- Families exchange goods for coin **beside barter**, and look for the best deal they can find.

## How it works

- **Which coin.** Copper pennies, bronze marks, tin bits, iron groats or steel crowns, by the world and the kingdom, so neighbours differ. (The game has no gold or silver.) Twenty coins are struck from one unit of metal.
- **A town no nation holds** uses what coins it can get, or strikes its own (see A town of no nation). Until 2026-12-29 it had none and only bartered.
- **Where coins are.** `coin` is a good in the one store: each family's purse is its share, the rest is the community's. Founders and newcomers bring purses, new families take a quarter of their parents', families that leave take theirs away, and the community starts with a small chest. No coin is made in the town.
- **What a coin is worth.** Its metal's worth × √(coins families want ÷ coins families hold), with no cap or floor, against food's own price (two months of the town's eating ÷ the food there is). So coin grows dear as a town outgrows its coins, and buys little in a hungry one. The community's chest doesn't count until it is spent.
- **How many coins a family wants.** A usual purse by its size and values (Coin-Minded and Hard Money more, Old Ways less), and half of what it means to buy this month.
- **The best deal.** On the market day a buyer visits up to eight stalls with what it wants, weighs coin, spare food and any spare good that seller wants, and takes the cheapest. It buys nothing costing over 1.25 times its worth (twice, for food when hungry). Hagglers ask more, Fair Dealers less. An empty purse makes coin precious to a family and a full one makes it cheap, so rich families spend and coin comes round again.
- **What they buy.** What they did before (winter wood, building materials, tools), food up to a month in hand, and with the product lines on, their workshop's inputs and gear and things for the home.
- **Any day,** a hungry family with coin buys food from a neighbour who can spare it.

Families trade only under a compact, as before: in a pooled town they own nothing to sell.

## Where the player sees it

The world map and the founding window name the nation and its coin. A nation's town has a **Trade** page: what a coin is worth, how many families hold and want, the community's chest, and everything under Trade below. The Community page's market card says how deals were paid.

## A town of no nation

Owner, 2026-12-29: a town without a nation has to forge its own coin as part of its industry, or choose the coins it wants to use; families choose the coins they trade in, if they can get them; and coin most likely comes in with traders when there is no other way.

- **It starts with no coin.** Founders and newcomers bring none. Traders pay for what families can spare, in their own coin or the town's usual one, and so it begins to pass. Barter goes on beside it, as everywhere. Such a town now sees traders from the six nearest free or like-coined towns and the nearest town of each of three nations, with offers and carts, as a nation's town does.
- **One coin is the usual one:** prices are told in it, and the community takes and pays it. The others pass beside it at their own rates, and families want each more than a crown's families would (a quarter of a purse, not a tenth).
- **Who chooses.** Left alone, families do: once a month the coin they hold most of, by worth, becomes the usual one if it is half as much again as the old. On the Trade page the player may settle on a coin instead. A change waits until no trader is in town.
- **What a nation's coin brings.** Its fortunes, not its laws: when that crown strikes light or strikes much, so it is here. Its own towns still ask its duty and keep its bans.
- **Striking its own.** It needs a family with a toolmaker's shop at work, and copper, bronze, tin, iron or steel in the community's store. The smith keeps a tenth, the rest goes to the chest. Weight and amount are the player's to set. It starts with the little trust any new coin has (Your own mint), and elsewhere it goes for its metal and no more. Striking takes none of the smith's working days yet.
- **Changing coins takes no one's money.** The old coin goes on beside the new. Only the town's own, once given up, is changed for its metal.
- **Between the player's towns** a coin keeps its maker's name: settlers and a governor's part of the dues are carried as that coin, or for its metal where no one knows it. Before this, a governor's coin arrived in a free town with no name, and the game failed on it.
- **Not theirs:** no summons, no crown's loans, no crown's harvests. No merchants' loans either yet.

Older saves: such a town takes up money at the next month's turn, and any nameless coin in it is taken for the nearest nation's.

Code: `scripts/domain/free_coin.gd` (`FreeCoin`, a part of the whole world: `free_coin`), numbers under Money in a town of no nation in `economy_balance.gd`, saved in `City.nation` with `"free"`. `NationCoin.is_on` says a town uses money, `NationCoin.has_crown` that it answers to a nation. Test: `tests/free_coin_validation.gd`.

**The measure's marks, set before any result (2026-12-29):** the same games with and without it (`campaign.gd --no=free_coin`), on worlds where the first town is founded on free land, ten years. It stays on if (1) people in the middle pair are not more than 5% fewer, and no more towns die; (2) hungry family-days in the middle pair are not more than one point in a hundred higher; (3) in at least three games of four, families of the first town hold coin at the end and paid with it at the last market day; (4) no script errors.

- **First set (39e3494; worlds 285 to 288, trade and conquest, 8 pairs): failed on (4).** One game had 135 errors: a change of usual coin left the coins other towns hold under their old names, so one coin was counted as another. Fixed in 3d8468b, with a test that changes coins for three years of trade.
- **Second set (3d8468b; the same eight games again, and worlds 290 to 293, 16 pairs): all four marks, so it stays on.** People in the middle pair +14.8% (13 more, 3 fewer; from -12% to +89%, leaving out world 292 on the conquest road, where the town died without it and had 9 people with it). Hungry family-days in the middle pair -0.56 points; the worst was +3.65 (world 293, trade). Coin was in use at the end in 15 games of 16. No errors.
- **What this doesn't show.** The gain is larger than coin alone should bring: such towns now also get their neighbours' offers, carts and traders on foot, and the two weren't measured apart. The scripted player never settled on a coin or struck the town's own, so those have only been tested in short plays.
- **Seen, not changed:** coin gathers in the community's chest (world 276, year six: 2,958 there, 484 with families), as carts are paid to the community and it spends little. It is out of use until the player buys with it.

![The Trade page of a town of no nation: a neighbour's coin](media/coins/free_town_neighbours_coin.jpg)

![The same town striking its own](media/coins/free_town_own_coin.jpg)

## Trade between a nation's towns

The owner's rules: only within one nation; by independent traders and by offers the player makes or receives; the player trades only what the community holds; and the player can tax or levy families' goods into the community's hands.

- **The other towns.** A town deals with its nation's six nearest. They aren't played out family by family: each is a stock of every good against what a town its size wants, so prices there follow supply and demand too. By its nature each has plenty of some goods and is short of others. Selling one town the same good again and again pays less each time; its stocks recover by a quarter a month.
- **Independent traders** come from those towns in summer and autumn, every 20 to 45 days by road or river, and about every 60 on foot where there is neither. They bring what is cheap at home and dear here, and buy the reverse. Families deal with them for coin, each on its own terms; half of the trader's business and purse is left for the community, which trades by the lot, for coin or goods.
- **Offers that come in** (up to three standing, each for 45 days) also show under Needs attention. The player accepts or declines.
- **The player's own offer:** a town, a good and amount to give, a good and amount to ask, coin among them. The page says at once whether they would take it and the most they'd give. They always want to gain a tenth.
- **Carts take days** there and back, twice as many while the town has no road or river out. What was agreed comes back with the cart. Nothing is lost on the way yet.
- **Raising goods.** The share of production on the Community page is the standing tax. The Trade page adds a **market toll** (0, 5, 10 or 20% of coin families are paid), **buying** from families with the community's coin (nobody minds), and a **levy** (a quarter of what families can spare of one good, unpaid, once a season, at a cost in trust that is heaviest with families who keep to their own). None touches what a family keeps for itself.

## The nation's policies

Owner, 2026-12-24: nations set policies on currency and trade. The nation sets them itself; the player sees them, gets notice, and works around them.

| Policy | Choices | What it does to the town |
|---|---|---|
| Coin's weight | full, light | a light coin holds three quarters of the metal and is worth that much less |
| Coin struck | little, steady, much | how many coins the other towns hold, so what they pay in coin |
| Payment | coin or goods, coin only | coin only: offers between towns must have coin on one side |
| Duty | 0, 5, 10, 20, 30% | taken from every deal with another town or its traders |
| Traders | free, licensed | licensed traders come a little over half as often |
| Crown good | none, or one good | that good can't be traded between towns |
| Sought good | none, or one good | towns pay 40% more for it |
| Foreign coin | free, changed, barred | see Foreign money |

- **Foreign coin:** trading nations leave it free, hard-money and grasping ones make it be changed, guarded ones bar it. War tightens the law a step; failed harvests and good years ease it one.
- **Every nation has a character**, fixed by the world. A *trading nation* strikes much coin and asks 5%. A *hard-money nation* strikes little, asks 5% and takes only coin. A *grasping crown* has light coin, a 20% duty, and keeps carved goods to itself. A *guarded nation* asks 10% and licenses traders.
- **Once a year the nation looks at how things stand.** War: a higher duty, light and plentiful coin (a hard-money nation keeps its coin whole), and it buys up tools. Failed harvests: a lower duty, goods accepted, and it buys up food. Good years: a lower duty and free traders. Peace: back to its character. These years are rolled for the nation; nothing the town does changes them, and war has no other effect yet.
- **Thirty days' notice.** A change is announced under Needs attention and on the Trade page before it takes force. Then offers the new law forbids are withdrawn; carts on the road finish what was agreed.
- **Before founding,** the site panel names the nation's character and duty, so choosing a nation is a choice.

Trade among a town's own families is untouched, apart from what the coin is worth.

## A nation of your own

With battles on, a people of 150, in all the player's towns together, can found its own nation (eight families in one town until 2026-12-27), choose its coin's metal and set the laws above. Under another crown the player still sets none of them. Details: `docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md`, Section 17.

### Your own mint

Built 2026-12-27 (M6). Under a crown, none of this runs. In your own nation, coin is struck at the seat once a month from metal **the community holds**, and goes to its chest. The coin's metal decides what the town must dig or buy; without it the mint stands idle.

- **How much and how heavy are the laws above.** Light coin makes a third more coins from the same metal.
- **Trust** runs from 0 to 1 and starts at 0.6: a new nation's coin has no name yet. At home a light coin passes for a whole one as far as it is trusted; abroad it goes by its metal. So striking light pays at once and is paid for over the next few years.
- **What moves it:** light coin about, much more coin than families want, and war wear it down. Whole coin and time build it, at half the speed or less. A town where many are hard-money, hagglers or coin-minded finds out sooner.
- **Belief decides who minds.** At the same trust, hard-money, old-ways and self-governing families go back to goods for goods first; lawful, hierarchical and deferential ones go on taking it.
- **Calling it in:** once the law is back at full weight, the community can make the light coins whole for the metal they lack, and wins some trust back at once.
- One trust and one mint for the whole nation. The chronicle keeps the first coin, the coin losing its name, and becoming one people ask for.

Code: `scripts/domain/nation_mint.gd` (`NationMint`), numbers under Its mint in `economy_balance.gd`, saved in `City.nation["coinage"]`. Test: `tests/nation_mint_validation.gd`.

## Borrowing

Built 2026-12-24 (`TownCredit`), because a town in trouble had nothing to reach for. A nation's town can borrow food, wood or tools: from its crown, by its standing, or from merchants, who lend less and want more. The cart takes 8 days and the debt is due in a year, in coin, spare food or other goods.

- Paid on time, standing with the crown rises. Late, the debt grows and standing falls; then its men take what the community has; at last the debt is written off and no one lends for three years.
- A family in three can send someone for 60 days to work part of a debt off.
- A town that changes crowns, or founds its own nation, leaves the crown's debt behind, but not the merchants'.
- Proud and self-reliant families dislike owing.

## Your own towns

Built 2026-12-24 (`SisterTowns`), for the owner's hope that what one town can't make another can. On the Trade page the player sets how a town deals with each of their others: nothing, sharing, or selling for coin (one nation only), and whether everything goes or only food, wood and tools.

- A cart leaves each month with what the community has beyond its own needs of what the other town lacks, and is days on the road.
- Generous families are glad to share and others mind, more so when nothing comes back.
- The older menu on the regional map, which moves goods at once, is still there.

## Foreign money

Owner, 2026-12-24: foreign currency exchange, and demand for different kinds of currency.

- **Neighbours.** A nation's town knows its three nearest other nations: each one's coin, policies, and nearest town. A foreign coin goes by its nation's name ("Kesh marks").
- **Rates are never set.** A coin's worth starts from its metal and moves with what families want of it against what they hold; every other town has its own rate, moved by what is bought and sold there. Coins within a cart's reach count for a little, so a rare coin is dear but not priceless.
- **What makes a coin wanted:** full weight, little struck, a nation doing well (less in war or bad harvests), and having dealt with that nation in the past year. When a family's own nation lightens its coin, it saves in heavier foreign ones; hard-money families do so most.
- **How it comes in.** Traders from abroad (about a third or more of visits) carry their own coin beside some of ours, families sell to them for whichever suits them better, and pay with either. Carts can go to the towns abroad, under both nations' duties and laws.
- **Changing money.** Families change it with each other on the market day. The community changes it with any town by cart (coin for coin on the offer card, no duty), with a trader from abroad, or at its own **changing table**: closed, or open at a margin of 5, 10 or 20%, using up to half its coin each market day.
- **The nation's law.** *Free*: any coin may be spent. *Changed*: it must be changed for the nation's coin first, and the crown keeps 10% of each exchange. *Barred*: none may come in, and what a town holds can only be spent abroad. Neighbours have the same laws about ours.

The Trade page shows each coin's rate here, who holds and wants it, the towns where it fetches most and least, and news when a neighbour's money changes. The market toll takes no part of foreign coin.

## Code

Foreign money: `scripts/domain/foreign_coin.gd` (`ForeignCoin`), numbers under Other nations' coins in `economy_balance.gd`, saved in `City.nation`. Test: `tests/foreign_coin_validation.gd`. A town saved before this knows no neighbours and plays on without them.


Policies: `scripts/domain/nation_policy.gd` (`NationPolicy`), numbers under Nation in `economy_balance.gd`, saved in `City.nation`. Test: `tests/nation_policy_validation.gd`.


`scripts/domain/nation_coin.gd` (`NationCoin`: the coin, joining, purses), `scripts/domain/coin_market.gd` (`CoinMarket`: worth, wants, deals), saved in `City.nation`; numbers under Coin in `economy_balance.gd`. `TownMarket.hold` hands over to `CoinMarket.hold` in a nation's town. Test: `tests/coin_validation.gd`.

Trade: `scripts/domain/nation_trade.gd` (`NationTrade`: towns, prices, offers, carts, traders; `TownTrade` keeps the visits and calls it), `scripts/domain/community_levers.gd` (`CommunityLevers`: toll, buying, levy), `scripts/ui/town_sidebar/trade_cards.gd` (the page). All of it is saved in `City.nation`. Test: `tests/nation_trade_validation.gd`; screenshots: `tests/visual/nation_trade_capture.gd`.

## First runs (2026-12-24)

Six five-year towns left to themselves on nation land, the same town with coin and without (a smoke run, not a matched measure):

| World, product lines | People with coin | Without |
|---|---|---|
| 1, on | 35 | 36 |
| 2, on | 25 | 25 |
| 3, on | 61 | 61 |
| 4, on | 61 | 22 |
| 1, off | 70 | 43 |
| 2, off | 73 | 55 |

Without coin those towns traded little or nothing: families had no spare food to pay with. A first version let coin pile up with two farming families while the rest had none; the pull of an empty purse fixed it. Coin still grows dear as a town grows (to 3 to 5 times its metal in worlds 2 and 4), because none comes in without trade.

**Traders** (the same day, before half their business was kept for the community): twelve worlds, five years, no product lines, nobody leading. 697 people in all without traders and 697 with them. Single towns swing widely either way by chance (70 against 32 in one, 0 against 28 in another), so no one town proves anything. A rule that families keep back half a year of the town's own needs from traders was tried and dropped: it helped nothing.

**Policies** (the same day): eight worlds, five years, no product lines, nobody leading, every offer accepted by a stand-in. 365 people in all under their nations' policies, 366 with no policies. Single towns differ either way; one that was starving in both runs died out under policies. Four nations were guarded, one grasping and three trading; no hard-money nation came up, so that one is only covered by the test.

**Foreign money** (the same day): the same eight worlds, played by the same stand-in with the table open at 5%. 401 people in all with neighbours, 365 without; single towns swing more than that by chance, so this shows no harm, not a benefit. Foreign coin stayed a small part of trade. Rates between towns were narrowed after these runs, because one coin could be worth six times as much in one town as in another.

## Not built yet

- Banks. Another nation's policies don't answer to its towns: no petitions, no trust in a crown's coin, no smuggling.
- Danger on the road; carts and drivers taken from the town's work.
- The player's own second town as a partner (only one settlement can be founded today).
- Numbers are first guesses; nobody has played this yet.
